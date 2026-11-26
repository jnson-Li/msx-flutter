import Darwin
import Flutter
import Foundation

enum MSXDevToolMetricsChannel {
    static func register(_ messenger: FlutterBinaryMessenger) {
        let channel = FlutterMethodChannel(name: "msx/dev_tool_metrics", binaryMessenger: messenger)
        channel.setMethodCallHandler { call, result in
            guard call.method == "sampleCpu" else {
                result(FlutterMethodNotImplemented)
                return
            }
            var usage = rusage()
            guard getrusage(RUSAGE_SELF, &usage) == 0 else {
                result(FlutterError(code: "cpu_sample_unavailable", message: nil, details: nil))
                return
            }
            result([
                "cpuMicros": microseconds(usage.ru_utime) + microseconds(usage.ru_stime),
                "wallMicros": Int64(DispatchTime.now().uptimeNanoseconds / 1_000),
                "cores": ProcessInfo.processInfo.activeProcessorCount,
            ])
        }
    }

    private static func microseconds(_ time: timeval) -> Int64 {
        Int64(time.tv_sec) * 1_000_000 + Int64(time.tv_usec)
    }
}
