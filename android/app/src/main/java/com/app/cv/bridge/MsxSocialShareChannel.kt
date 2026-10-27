package com.app.cv.bridge

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// 将图片直接发给指定 Android 包名（X / Telegram），跳过系统分享面板。
object MsxSocialShareChannel {
    const val CHANNEL_NAME = "msx_social_share"

    fun register(flutterEngine: FlutterEngine, activity: Activity) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareImageToApp" -> {
                    val path = call.argument<String>("path")
                    val packages = call.argument<List<String>>("packages")
                    if (path.isNullOrEmpty() || packages.isNullOrEmpty()) {
                        result.error("invalid_arguments", "缺少 path 或 packages", null)
                        return@setMethodCallHandler
                    }
                    result.success(shareImageToPackages(activity, path, packages))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun shareImageToPackages(
        activity: Activity,
        path: String,
        packages: List<String>
    ): Boolean {
        val file = File(path)
        if (!file.exists()) {
            return false
        }
        val uri = FileProvider.getUriForFile(
            activity,
            "${activity.packageName}.fileProvider",
            file
        )
        val mimeType = mimeTypeOf(path)
        for (packageName in packages) {
            if (!isInstalled(activity, packageName)) {
                continue
            }
            try {
                activity.grantUriPermission(
                    packageName,
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
                activity.startActivity(buildSendIntent(uri, mimeType, packageName))
                return true
            } catch (error: Exception) {
                android.util.Log.w(
                    "MsxSocialShare",
                    "share to $packageName failed: ${error.javaClass.simpleName}"
                )
            }
        }
        return false
    }

    private fun buildSendIntent(uri: Uri, mimeType: String, packageName: String): Intent {
        return Intent(Intent.ACTION_SEND).apply {
            type = mimeType
            putExtra(Intent.EXTRA_STREAM, uri)
            clipData = ClipData.newRawUri("", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            setPackage(packageName)
        }
    }

    private fun isInstalled(activity: Activity, packageName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                activity.packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                activity.packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun mimeTypeOf(path: String): String {
        val lower = path.lowercase()
        return when {
            lower.endsWith(".jpg") || lower.endsWith(".jpeg") -> "image/jpeg"
            lower.endsWith(".gif") -> "image/gif"
            lower.endsWith(".webp") -> "image/webp"
            else -> "image/png"
        }
    }
}
