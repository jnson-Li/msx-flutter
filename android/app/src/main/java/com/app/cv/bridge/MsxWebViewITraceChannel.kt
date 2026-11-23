package com.app.cv.bridge

import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

object MsxWebViewITraceChannel {
    fun register(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "msx/webview_itrace")
            .setMethodCallHandler { call, result ->
                if (call.method != "install") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val identifier = call.argument<Number>("webViewIdentifier")?.toLong()
                val origins = call.argument<List<String>>("origins")?.toSet()
                val script = call.argument<String>("script")
                val webView = identifier?.let {
                    WebViewFlutterAndroidExternalApi.getWebView(engine, it)
                }
                if (webView == null || origins.isNullOrEmpty() || script == null ||
                    !WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)
                ) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                try {
                    WebViewCompat.addDocumentStartJavaScript(webView, script, origins)
                    result.success(true)
                } catch (_: IllegalArgumentException) {
                    result.error("invalid_document_start_script", null, null)
                }
            }
    }
}
