import 'dart:async';
import 'dart:convert';

import 'package:msx/msx_quota/msx_quota_index_socket.dart';

/// 可控的文本帧连接。记录发送内容和关闭状态，并能按需让发送、取消订阅、关闭失败。
class FakeIndexTransport implements MSXQuotaIndexTransport {
  FakeIndexTransport() {
    // 取消订阅失败要以异步错误返回，同步抛出会绕过会话里的错误上报。
    _incoming = StreamController<String>(
      onCancel: () =>
          cancelError == null ? null : Future<void>.error(cancelError!),
    );
  }

  late final StreamController<String> _incoming;
  final List<String> sent = <String>[];
  bool closed = false;

  /// [close] 被调用的次数，用来确认同一条连接没有被重复关闭。
  int closeCalls = 0;

  /// 非空时 [send] 抛出该异常，用来模拟退订发送失败。
  Object? sendError;

  /// 非空时取消读流订阅抛出该异常。
  Object? cancelError;

  /// 非空时 [close] 在关闭后抛出该异常，用来模拟连接关闭失败。
  Object? closeError;

  @override
  Stream<String> get incoming => _incoming.stream;

  @override
  void send(String data) {
    final error = sendError;
    if (error != null) {
      throw error;
    }
    sent.add(data);
  }

  @override
  Future<void> close() async {
    closeCalls++;
    closed = true;
    if (!_incoming.isClosed) {
      // 没有监听者时 StreamController.close() 返回的 Future 不会完成，
      // 例如握手完成前就被关闭的连接，所以只在有监听者时等待。
      final done = _incoming.close();
      if (_incoming.hasListener) {
        await done;
      }
    }
    final error = closeError;
    if (error != null) {
      throw error;
    }
  }

  void addError(Object error) {
    if (!_incoming.isClosed) {
      _incoming.addError(error, StackTrace.empty);
    }
  }

  /// 已发送帧里 action 等于 [action] 的条数。
  int count(String action) {
    return sent
        .where((raw) => (jsonDecode(raw) as Map)['action'] == action)
        .length;
  }
}

/// 把会话、假连接和错误上报收在一起。默认每次连接都成功并新建一条假连接，
/// 需要失败或挂起时，往 [script] 里按顺序放工厂，每次连接消费一个。
class IndexSocketHarness {
  IndexSocketHarness({
    this.url = 'wss://example.test/ws',
    this.reconnectAfter = const Duration(seconds: 2),
  });

  String url;
  final Duration reconnectAfter;
  final List<FakeIndexTransport> transports = <FakeIndexTransport>[];
  final List<String> errors = <String>[];
  final List<Future<MSXQuotaIndexTransport> Function()> script = [];
  int connects = 0;

  late final MSXQuotaIndexWsSession session = MSXQuotaIndexWsSession(
    url: () => url,
    connect: (_) {
      connects++;
      if (script.isNotEmpty) {
        return script.removeAt(0)();
      }
      return Future.value(newTransport());
    },
    onError: (message, _) => errors.add(message),
    reconnectAfter: reconnectAfter,
  );

  FakeIndexTransport newTransport() {
    final transport = FakeIndexTransport();
    transports.add(transport);
    return transport;
  }
}
