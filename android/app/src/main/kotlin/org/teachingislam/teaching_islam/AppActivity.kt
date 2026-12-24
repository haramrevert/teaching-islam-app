package org.teachingislam.teaching_islam

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.ComponentName
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.content.res.Resources
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.inputmethod.InputMethodManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/** The app's one screen. Home screens open it through the icon entries in AndroidManifest.xml. */
class AppActivity : FlutterActivity() {
    private var feedback: FeedbackPlayer? = null
    private var voice: VoiceRecorder? = null
    // Saving and loading a progress file (lib/features/backup/): the learner picks the
    // place with Android's own file screens, so the app needs no storage permission.
    private var pendingFile: MethodChannel.Result? = null
    private var pendingText: String? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE_FILE && requestCode != OPEN_FILE) return
        val result = pendingFile ?: return
        pendingFile = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            if (requestCode == SAVE_FILE) {
                contentResolver.openOutputStream(uri, "wt")!!.use {
                    it.write((pendingText ?: "").toByteArray(Charsets.UTF_8))
                }
                result.success(true)
            } else {
                val text = contentResolver.openInputStream(uri)!!.use {
                    // A progress file is small; anything over 20 MB is not one.
                    val bytes = it.readBytes()
                    if (bytes.size > 20_000_000) null else String(bytes, Charsets.UTF_8)
                }
                result.success(text)
            }
        } catch (e: Exception) {
            result.error("file-failed", e.message, null)
        } finally {
            pendingText = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // What kind of screen this phone has (lib/features/reading/phone_screen.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.teachingislam/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "screen" -> result.success(
                        mapOf(
                            "manufacturer" to Build.MANUFACTURER,
                            "model" to Build.MODEL,
                            "alwaysOn" to hasAlwaysOnDisplay()
                        )
                    )
                    else -> result.notImplemented()
                }
            }
        // Sounds and vibrations (lib/features/feedback/).
        feedback = FeedbackPlayer(applicationContext).also {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.teachingislam/feedback")
                .setMethodCallHandler(it)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.teachingislam/files")
            .setMethodCallHandler { call, result ->
                if (pendingFile != null) {
                    result.error("busy", "Another file screen is open", null)
                    return@setMethodCallHandler
                }
                when (call.method) {
                    "saveText" -> {
                        pendingFile = result
                        pendingText = call.argument<String>("text")
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("application/json")
                            .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
                        startActivityForResult(intent, SAVE_FILE)
                    }
                    "openText" -> {
                        pendingFile = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("*/*")
                        startActivityForResult(intent, OPEN_FILE)
                    }
                    else -> result.notImplemented()
                }
            }
        // In-app updates (lib/features/update/): where to save the APK, whether this
        // app may install it, and handing it to the Android installer.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.teachingislam/updates")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateDir" -> {
                        val dir = File(cacheDir, "updates")
                        dir.mkdirs()
                        result.success(dir.absolutePath)
                    }
                    "sha256" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("no-path", "No file given", null)
                        } else {
                            // Reading a 50 MB file takes a moment: not on the UI thread.
                            Thread {
                                try {
                                    val digest = MessageDigest.getInstance("SHA-256")
                                    File(path).inputStream().use { input ->
                                        val buffer = ByteArray(1 shl 16)
                                        while (true) {
                                            val n = input.read(buffer)
                                            if (n < 0) break
                                            digest.update(buffer, 0, n)
                                        }
                                    }
                                    val hex = digest.digest().joinToString("") { "%02x".format(it) }
                                    runOnUiThread { result.success(hex) }
                                } catch (e: Exception) {
                                    runOnUiThread { result.error("hash-failed", e.message, null) }
                                }
                            }.start()
                        }
                    }
                    "canInstall" -> result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            packageManager.canRequestPackageInstalls()
                    )
                    "openInstallSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName")
                                )
                            )
                        }
                        result.success(null)
                    }
                    "install" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("no-path", "No file given", null)
                        } else {
                            try {
                                val uri = FileProvider.getUriForFile(
                                    this, "$packageName.updates", File(path)
                                )
                                val intent = Intent(Intent.ACTION_VIEW)
                                    .setDataAndType(uri, "application/vnd.android.package-archive")
                                    .addFlags(
                                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                            Intent.FLAG_ACTIVITY_NEW_TASK
                                    )
                                startActivity(intent)
                                result.success(null)
                            } catch (e: Exception) {
                                result.error("install-failed", e.message, null)
                            }
                        }
                    }
                    // For problem reports (lib/features/report/).
                    "androidVersion" -> result.success(Build.VERSION.RELEASE)
                    else -> result.notImplemented()
                }
            }
        // The phone's own keyboard (lib/features/typing/): whether Arabic is switched on,
        // and opening the list of keyboards in the phone's settings.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.teachingislam/keyboard")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasArabic" -> result.success(hasArabicKeyboard())
                    "openSettings" -> result.success(
                        try {
                            startActivity(Intent(Settings.ACTION_INPUT_METHOD_SETTINGS))
                            true
                        } catch (e: ActivityNotFoundException) {
                            false
                        }
                    )
                    else -> result.notImplemented()
                }
            }
        // The app icon (lib/features/icons/): which one is on, and switching to another.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.teachingislam/icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "current" -> result.success(iconEntries().firstOrNull(::isOn)?.shortName())
                    "set" -> {
                        val entries = iconEntries()
                        val chosen = entries.find { it.shortName() == call.argument<String>("entry") }
                        if (chosen == null) {
                            result.error("no-icon", "This version has no such icon", null)
                        } else {
                            try {
                                forgetOpeningIcon()
                                // The new one goes on before the others go off, so the app is
                                // never without an entry on the home screen.
                                switch(chosen, true)
                                entries.filter { it.name != chosen.name && isOn(it) }
                                    .forEach { switch(it, false) }
                                result.success(null)
                            } catch (e: Exception) {
                                result.error("not-switched", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        voice = VoiceRecorder(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        voice?.onPermissionAnswer(requestCode)
    }

    private fun hasArabicKeyboard(): Boolean {
        val keyboards = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        return keyboards.enabledInputMethodList.any { keyboard ->
            keyboards.getEnabledInputMethodSubtypeList(keyboard, true).any { language ->
                // Older keyboards fill only the locale ("ar_EG"), newer ones the tag ("ar-EG").
                @Suppress("DEPRECATION")
                val tag = language.languageTag.ifEmpty { language.locale }
                tag.split('-', '_').first() == "ar"
            }
        }
    }

    /** Android's built-in setting for an always-on display; false when a phone lacks it. */
    private fun hasAlwaysOnDisplay(): Boolean = try {
        val system = Resources.getSystem()
        val id = system.getIdentifier("config_dozeAlwaysOnDisplayAvailable", "bool", "android")
        id != 0 && system.getBoolean(id)
    } catch (e: Resources.NotFoundException) {
        false
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        feedback?.release()
        feedback = null
        voice?.close()
        voice = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** The icon entries of AndroidManifest.xml, also those switched off. */
    private fun iconEntries(): List<ActivityInfo> {
        val flags = PackageManager.GET_ACTIVITIES or PackageManager.MATCH_DISABLED_COMPONENTS
        return packageManager.getPackageInfo(packageName, flags).activities.orEmpty()
            .filter { it.targetActivity == AppActivity::class.java.name }
    }

    /**
     * Android remembers which icon entry the running app was opened with, and closes the app
     * about a second after that entry is switched off (RecentTasks.cleanupDisabledPackageTasksLocked).
     * Opening the screen that is already open, by its own name, replaces what Android remembers
     * and changes nothing the learner sees. It needs launchMode singleTop and
     * relinquishTaskIdentity in AndroidManifest.xml. Before Android 10 this
     * would open a second copy of the app instead, so there the app does close; the icon
     * page says so.
     */
    private fun forgetOpeningIcon() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        startActivity(
            Intent(Intent.ACTION_MAIN)
                .setClass(this, AppActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        )
    }

    private fun ActivityInfo.shortName() = name.substringAfterLast('.')

    private fun isOn(entry: ActivityInfo) =
        when (packageManager.getComponentEnabledSetting(ComponentName(packageName, entry.name))) {
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> entry.enabled
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            else -> false
        }

    private fun switch(entry: ActivityInfo, on: Boolean) =
        packageManager.setComponentEnabledSetting(
            ComponentName(packageName, entry.name),
            if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP
        )
    companion object {
        private const val SAVE_FILE = 4101
        private const val OPEN_FILE = 4102
    }
}
