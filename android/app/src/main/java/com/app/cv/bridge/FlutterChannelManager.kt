package com.app.cv.bridge

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

internal class EngineChannelRegistry<E : Any, C : Any> {
    private data class EngineChannelState<C : Any>(
        val channel: C,
        var ready: Boolean = false,
        var routerTask: FlutterCallTask? = null
    )

    private val lock = Any()
    private val engines = LinkedHashMap<E, EngineChannelState<C>>()
    private val pendingByUnregisteredEngine = mutableMapOf<E, FlutterCallTask>()
    private var unscopedPendingTask: FlutterCallTask? = null
    private var activeEngine: E? = null

    fun init(engine: E, channel: C) {
        synchronized(lock) {
            val pending = pendingByUnregisteredEngine.remove(engine)
            engines[engine] = EngineChannelState(channel = channel, routerTask = pending)
            activeEngine = engine
        }
    }

    fun setActiveEngine(engine: E?) {
        if (engine == null) return
        synchronized(lock) {
            if (engines.containsKey(engine)) {
                activeEngine = engine
            }
        }
    }

    fun clearEngine(engine: E?) {
        if (engine == null) return
        synchronized(lock) {
            engines.remove(engine)
            pendingByUnregisteredEngine.remove(engine)
            if (activeEngine == engine) {
                activeEngine = engines.keys.lastOrNull()
            }
        }
    }

    internal fun currentActiveEngine(): E? = synchronized(lock) { activeEngine }

    fun resolveOrQueue(targetEngine: E?, task: FlutterCallTask): C? {
        synchronized(lock) {
            val effectiveEngine = targetEngine ?: activeEngine
            if (effectiveEngine != null) {
                val state = engines[effectiveEngine]
                return when {
                    state != null && state.ready -> state.channel
                    state != null -> {
                        state.routerTask = task
                        null
                    }
                    else -> {
                        pendingByUnregisteredEngine[effectiveEngine] = task
                        null
                    }
                }
            }
            unscopedPendingTask = task
            return null
        }
    }

    fun markReadyAndTakePending(engine: E): Pair<C, FlutterCallTask>? {
        synchronized(lock) {
            val state = engines[engine] ?: return null
            state.ready = true
            return takePendingTaskLocked(engine)
        }
    }

    fun takePendingTask(engine: E?): Pair<C, FlutterCallTask>? {
        synchronized(lock) {
            val target = engine ?: activeEngine ?: return null
            return takePendingTaskLocked(target)
        }
    }

    private fun takePendingTaskLocked(target: E): Pair<C, FlutterCallTask>? {
        val state = engines[target] ?: return null
        if (!state.ready) return null
        val task = state.routerTask ?: if (target == activeEngine) unscopedPendingTask else null
        if (task == null) return null
        if (state.routerTask === task) {
            state.routerTask = null
        } else {
            unscopedPendingTask = null
        }
        return state.channel to task
    }
}

//自定义的桥
object FlutterChannelManager {
    private const val CHANNEL_NAME = "uri_router_bridge"

    private val registry = EngineChannelRegistry<FlutterEngine, MethodChannel>()

    fun init(flutterEngine: FlutterEngine) {
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        registry.init(flutterEngine, channel)
        // Dart 确认已安装路由监听后再消费冷启动通知，避免消息发送给尚未启动的引擎。
        channel.setMethodCallHandler { call, result ->
            if (call.method == "ready") {
                result.success(null)
                val pending = registry.markReadyAndTakePending(flutterEngine)
                if (pending != null) {
                    invokeOnChannel(pending.first, pending.second)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    fun setActiveEngine(flutterEngine: FlutterEngine?) {
        registry.setActiveEngine(flutterEngine)
    }

    fun clearEngine(flutterEngine: FlutterEngine?) {
        registry.clearEngine(flutterEngine)
    }

    fun callFlutterMethod(
        methodName: String,
        args: Map<String, Any>? = null,
        flutterEngine: FlutterEngine? = null,
        callback: (result: Any?, errorCode: String?, errorMsg: String?) -> Unit
    ) {
        val task = FlutterCallTask(methodName, args, callback)
        val channel = registry.resolveOrQueue(flutterEngine, task)
        if (channel == null) {
            callback(null, "CHANNEL_NOT_INIT", "MethodChannel 未初始化")
            return
        }
        invokeOnChannel(channel, task)
    }

    fun delayHandlerChannelRouter(flutterEngine: FlutterEngine? = null) {
        val (channel, task) = registry.takePendingTask(flutterEngine) ?: return
        invokeOnChannel(channel, task)
    }

    private fun invokeOnChannel(channel: MethodChannel, task: FlutterCallTask) {
        channel.invokeMethod(task.methodName, task.args, object : MethodChannel.Result {
            override fun success(result: Any?) {
                task.callback(result, null, null)
            }

            override fun error(errorCode: String, errorMsg: String?, errorDetails: Any?) {
                task.callback(null, errorCode, errorMsg)
            }

            override fun notImplemented() {
                task.callback(null, "NOT_IMPLEMENTED", "Flutter 方法未实现")
            }
        })
    }
}

data class FlutterCallTask(
    val methodName: String,
    val args: Map<String, Any>? = null,
    val callback: (result: Any?, errorCode: String?, errorMsg: String?) -> Unit
)