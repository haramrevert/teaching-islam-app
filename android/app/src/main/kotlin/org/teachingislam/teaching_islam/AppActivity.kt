package org.teachingislam.teaching_islam

import android.content.ComponentName
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** The app's one screen. Home screens open it through the icon entries in AndroidManifest.xml. */
class AppActivity : FlutterActivity() {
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
    }

    /** The icon entries of AndroidManifest.xml, also those switched off. */
    private fun iconEntries(): List<ActivityInfo> {
        val flags = PackageManager.GET_ACTIVITIES or PackageManager.MATCH_DISABLED_COMPONENTS
        return packageManager.getPackageInfo(packageName, flags).activities.orEmpty()
            .filter { it.targetActivity == AppActivity::class.java.name }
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
