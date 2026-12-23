package org.teachingislam.teaching_islam

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
                    else -> result.notImplemented()
                }
            }
    }
}
