package com.app.cv.bridge

import android.webkit.WebStorage
import androidx.webkit.WebStorageCompat
import androidx.webkit.WebViewFeature
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

object MsxWebViewSessionChannel {
    fun register(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "msx/webview_session")
            .setMethodCallHandler { call, result ->
                if (call.method != "clearBusinessSiteData") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val sites = call.arguments as? List<*>
                if (sites.isNullOrEmpty() || sites.any { it !is String || it.isBlank() }) {
                    result.error("invalid_webview_sites", null, null)
                    return@setMethodCallHandler
                }
                clearBusinessSiteData(sites.filterIsInstance<String>().iterator(), result)
            }
    }

    private fun clearBusinessSiteData(sites: Iterator<String>, result: MethodChannel.Result) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.DELETE_BROWSING_DATA)) {
            // 旧版 WebView 由 Dart 使用既有的 Web Storage 清理接口。
            result.success(false)
            return
        }
        clearNextSite(sites, result)
    }

    private fun clearNextSite(sites: Iterator<String>, result: MethodChannel.Result) {
        if (!sites.hasNext()) {
            result.success(true)
            return
        }
        // 顺序等待原生回调，避免清理尚未完成时加载新账号。
        val site = sites.next()
        try {
            WebStorageCompat.deleteBrowsingDataForSite(WebStorage.getInstance(), site) {
                clearNextSite(sites, result)
            }
        } catch (error: RuntimeException) {
            result.error("webview_site_cleanup_failed", error.javaClass.simpleName, null)
        }
    }
}
