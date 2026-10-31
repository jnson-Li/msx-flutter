import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

class ManaLoggerCollector implements LogOutput {
  // 单例实现
  static final ManaLoggerCollector _instance = ManaLoggerCollector._internal();

  factory ManaLoggerCollector() => _instance;

  ManaLoggerCollector._internal();

  // 日志最大容量
  static const int _maxLogs = 2500;
  final Queue<OutputEvent> _buffer = Queue<OutputEvent>();
  Timer? _publishTimer;

  @override
  Future<void> init() => Future.value();

  @override
  Future<void> destroy() => Future.value();

  /// 用 ValueNotifier 实现观察者模式
  final ValueNotifier<List<OutputEvent>> logs = ValueNotifier(<OutputEvent>[]);

  static DebugPrintCallback? _originalDebugPrint;

  /// 重定向 Flutter 的 debugPrint 输出
  static redirectDebugPrint() {
    if (_originalDebugPrint != null) return;
    _originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      ManaLoggerCollector._instance.output(OutputEvent(
          LogEvent(
            Level.debug,
            message,
          ),
          []));

      if (_originalDebugPrint != null) {
        _originalDebugPrint!(message, wrapWidth: wrapWidth);
      }
    };
  }

  @override
  void output(OutputEvent event) {
    // 每条日志只维护有界队列；一次突发只安排一次发布，避免构建/错误报告时同步通知递归。
    // 单次 Timer 在发布后释放，空闲时不轮询；clear 会取消待发布批次。
    _buffer.addLast(event);
    if (_buffer.length > _maxLogs) _buffer.removeFirst();
    _publishTimer ??= Timer(const Duration(milliseconds: 100), () {
      _publishTimer = null;
      logs.value = List<OutputEvent>.unmodifiable(_buffer);
    });
  }

  void clear() {
    _publishTimer?.cancel();
    _publishTimer = null;
    _buffer.clear();
    logs.value = <OutputEvent>[];
  }
}
