// TODO: Update package name to match your final applicationId.
package com.example.sermons_almawi

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : AudioServiceActivity() {
    private val notifChannelName = "sermons_almawi/notifications"
    private val filesChannelName = "sermons_almawi/files"
    private val requestCodeNotifications = 1001
    private val requestCodeStorage = 1002
    private val ioExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, notifChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    requestCodeNotifications
                                )
                            }
                        }
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, filesChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val sourcePath = call.argument<String>("path")
                        val fileName = call.argument<String>("fileName")
                        val mime = call.argument<String>("mime") ?: "audio/mp4"

                        if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank()) {
                            result.success("error")
                            return@setMethodCallHandler
                        }

                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.WRITE_EXTERNAL_STORAGE
                            ) == PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                                    requestCodeStorage
                                )
                                result.success("permission_needed")
                                return@setMethodCallHandler
                            }
                        }

                        ioExecutor.execute {
                            val ok = copyToPublicDownloads(sourcePath, fileName, mime)
                            runOnUiThread {
                                result.success(if (ok) "ok" else "error")
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun copyToPublicDownloads(
        sourcePath: String,
        fileName: String,
        mime: String
    ): Boolean {
        val srcFile = File(sourcePath)
        if (!srcFile.exists() || srcFile.length() == 0L) return false

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                    put(MediaStore.Downloads.MIME_TYPE, mime)
                    put(
                        MediaStore.Downloads.RELATIVE_PATH,
                        "${Environment.DIRECTORY_DOWNLOADS}/خطب الماوي"
                    )
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }

                val resolver = contentResolver
                val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: return false

                try {
                    resolver.openOutputStream(uri)?.use { outStream ->
                        FileInputStream(srcFile).use { inStream ->
                            inStream.copyTo(outStream)
                        }
                    } ?: run {
                        resolver.delete(uri, null, null)
                        return false
                    }

                    val done = ContentValues().apply {
                        put(MediaStore.Downloads.IS_PENDING, 0)
                    }
                    resolver.update(uri, done, null, null)
                    true
                } catch (_: Exception) {
                    resolver.delete(uri, null, null)
                    false
                }
            } else {
                @Suppress("DEPRECATION")
                val downloadsDir = Environment.getExternalStoragePublicDirectory(
                    Environment.DIRECTORY_DOWNLOADS
                )
                val targetDir = File(downloadsDir, "خطب الماوي")
                if (!targetDir.exists() && !targetDir.mkdirs()) {
                    return false
                }
                val destFile = File(targetDir, fileName)
                FileInputStream(srcFile).use { inStream ->
                    FileOutputStream(destFile).use { outStream ->
                        inStream.copyTo(outStream)
                    }
                }
                MediaScannerConnection.scanFile(
                    applicationContext,
                    arrayOf(destFile.absolutePath),
                    arrayOf(mime),
                    null
                )
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    override fun onDestroy() {
        ioExecutor.shutdown()
        super.onDestroy()
    }
}
