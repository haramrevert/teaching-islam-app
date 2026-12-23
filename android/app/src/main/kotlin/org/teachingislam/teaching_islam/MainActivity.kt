package org.teachingislam.teaching_islam

import android.content.Intent
import android.content.res.Resources
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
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
    }

    /** Android's built-in setting for an always-on display; false when a phone lacks it. */
    private fun hasAlwaysOnDisplay(): Boolean = try {
        val system = Resources.getSystem()
        val id = system.getIdentifier("config_dozeAlwaysOnDisplayAvailable", "bool", "android")
        id != 0 && system.getBoolean(id)
    } catch (e: Resources.NotFoundException) {
        false
    }
}
