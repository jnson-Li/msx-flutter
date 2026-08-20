import 'dart:async';
import 'dart:ui';

class MSXTimeTool {
  /// 倒计时，返回一个 Stream，每秒输出 mm:ss
  static Stream<String> countdown({
    required int seconds,
    VoidCallback? onFinished,
  }) {
    late StreamController<String> controller;
    Timer? timer;
    int current = seconds;

    String format(int sec) {
      final m = (sec ~/ 60).toString().padLeft(2, '0');
      final s = (sec % 60).toString().padLeft(2, '0');
      return "$m:$s";
    }

    controller = StreamController<String>(
      onListen: () {
        controller.add(format(current));
        timer = Timer.periodic(const Duration(seconds: 1), (t) {
          current--;
          if (current <= 0) {
            controller.add("00:00");
            t.cancel();
            controller.close();
            onFinished?.call();
          } else {
            controller.add(format(current));
          }
        });
      },
      onCancel: () {
        timer?.cancel();
      },
    );

    return controller.stream;
  }
}
