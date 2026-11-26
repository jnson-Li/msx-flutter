package com.app.cv.bridge

import android.os.Process
import android.os.SystemClock
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

object MsxDevToolMetricsChannel {
    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "msx/dev_tool_metrics").setMethodCallHandler { call, result ->
            if (call.method == "sampleCpu") {
                result.success(
                    mapOf(
                        "cpuMicros" to Process.getElapsedCpuTime() * 1_000,
                        "wallMicros" to SystemClock.elapsedRealtimeNanos() / 1_000,
                        "cores" to Runtime.getRuntime().availableProcessors(),
                    )
                )
            } else {
                result.notImplemented()
            }
        }
    }
}
