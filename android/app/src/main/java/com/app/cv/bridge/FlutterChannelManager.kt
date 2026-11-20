package com.app.cv.bridge

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

//自定义的桥
object FlutterChannelManager {
    private const val CHANNEL_NAME = "uri_router_bridge"

    private data class EngineChannelState(
        val channel: MethodChannel,
        var ready: Boolean = false,
        var routerTask: FlutterCallTask? = null
    )

    private val engines = mutableMapOf<FlutterEngine, EngineChannelState>()
    private var activeEngine: FlutterEngine? = null
    var routerTask: FlutterCallTask? = null

    fun init(flutterEngine: FlutterEngine) {
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        val state = EngineChannelState(channel = channel)
        engines[flutterEngine] = state
        activeEngine = flutterEngine
        // Dart 确认已安装路由监听后再消费冷启动通知，避免消息发送给尚未启动的引擎。
        channel.setMethodCallHandler { call, result ->
            if (call.method == "ready") {
                state.ready = true
                result.success(null)
                delayHandlerChannelRouter(flutterEngine)
            } else {
                result.notImplemented()
            }
        }
    }

    fun setActiveEngine(flutterEngine: FlutterEngine?) {
        if (flutterEngine != null && engines.containsKey(flutterEngine)) {
            activeEngine = flutterEngine
        }
    }

    fun clearEngine(flutterEngine: FlutterEngine?) {
        if (flutterEngine == null) return
        engines.remove(flutterEngine)
        if (activeEngine == flutterEngine) {
            activeEngine = engines.keys.lastOrNull()
        }
    }

    fun callFlutterMethod(
        methodName: String,
        args: Map<String, Any>? = null,
        flutterEngine: FlutterEngine? = activeEngine,
        callback: (result: Any?, errorCode: String?, errorMsg: String?) -> Unit
    ) {
        val state = flutterEngine?.let { engines[it] }
        if (state == null || !state.ready) {
            callback(null, "CHANNEL_NOT_INIT", "MethodChannel 未初始化")
            //缓存稍后调用
            val task = FlutterCallTask(methodName, args, callback)
            if (state != null) {
                state.routerTask = task
            } else {
                routerTask = task
            }
            return
        }
        state.channel.invokeMethod(methodName, args, object : MethodChannel.Result {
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

    fun delayHandlerChannelRouter(flutterEngine: FlutterEngine? = activeEngine) {
        val targetEngine = flutterEngine ?: activeEngine ?: return
        val state = engines[targetEngine] ?: return
        if (!state.ready) return
        val task = state.routerTask ?: routerTask ?: return
        state.routerTask = null
        routerTask = null
        callFlutterMethod(task.methodName, task.args, targetEngine, task.callback)
    }

}

data class FlutterCallTask(
    val methodName: String,
    val args: Map<String, Any>? = null,
    val callback: (result: Any?, errorCode: String?, errorMsg: String?) -> Unit
)