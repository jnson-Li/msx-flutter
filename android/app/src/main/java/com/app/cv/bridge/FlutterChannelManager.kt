package com.app.cv.bridge

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

//自定义的桥
object FlutterChannelManager {
    private const val CHANNEL_NAME = "uri_router_bridge"
    private lateinit var channel: MethodChannel
    private var ready = false
    var routerTask: FlutterCallTask? = null

    fun init(flutterEngine: FlutterEngine) {
        ready = false
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        // Dart 确认已安装路由监听后再消费冷启动通知，避免消息发送给尚未启动的引擎。
        channel.setMethodCallHandler { call, result ->
            if (call.method == "ready") {
                ready = true
                result.success(null)
                delayHandlerChannelRouter()
            } else {
                result.notImplemented()
            }
        }
    }


    fun callFlutterMethod(
        methodName: String,
        args: Map<String, Any>? = null,
        callback: (result: Any?, errorCode: String?, errorMsg: String?) -> Unit
    ) {

        if (!::channel.isInitialized || !ready) {
            callback(null, "CHANNEL_NOT_INIT", "MethodChannel 未初始化")
            //缓存稍后调用
            routerTask = FlutterCallTask(methodName, args, callback)
            return
        }
        channel.invokeMethod(methodName, args, object : MethodChannel.Result {
            override fun success(result: Any?) {
                callback(result, null, null)
            }

            override fun error(errorCode: String, errorMsg: String?, errorDetails: Any?) {
                callback(null, errorCode, errorMsg)
            }

            override fun notImplemented() {
                callback(null, "NOT_IMPLEMENTED", "Flutter 方法未实现")
            }
        })
    }

    fun delayHandlerChannelRouter() {
        if (!ready) return
        val task = routerTask ?: return
        routerTask = null
        callFlutterMethod(task.methodName, task.args, task.callback)
    }

}

data class FlutterCallTask(
    val methodName: String,
    val args: Map<String, Any>? = null,
    val callback: (result: Any?, errorCode: String?, errorMsg: String?) -> Unit
)