import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:msx/msx_apis/web_socket/owned_web_socket_client.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';

/// 指数行情地址。只保留线路源站，再拼公开 kline 路径。
String msxQuotaIndexWsUrlForHost(String host) {
  final trimmed = host.trim();
  if (trimmed.isEmpty) {
    return '';
  }
  final withScheme = trimmed.contains('://') ? trimmed : 'wss://$trimmed';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || uri.host.isEmpty) {
    return '';
  }
  final scheme = uri.scheme == 'http' || uri.scheme == 'ws' ? 'ws' : 'wss';
  final port = uri.hasPort ? ':${uri.port}' : '';
  return '$scheme://${uri.host}$port$msxQuotaIndexWsPath';
}

String msxQuotaIndexWsUrl() {
  return msxQuotaIndexWsUrlForHost(MSXLineSwitchManager().currentLine.appHost);
}

Map<String, Object> msxQuotaIndexSubscribeBody() {
  return {
    'action': 'subscribe',
    'streams': msxQuotaIndexStreams,
  };
}

Map<String, Object> msxQuotaIndexUnsubscribeBody() {
  return {
    'action': 'unsubscribe',
    'streams': msxQuotaIndexStreams,
  };
}

/// 文本帧。测试可以替换连接，不碰真实网络。
abstract class MSXQuotaIndexTransport {
  Stream<String> get incoming;

  void send(String data);

  Future<void> close();
}

/// 三大指数的 index_ticker。协议是 action/streams，不能复用现货的 method/params。
/// 服务端行情推送不会续活，所以每 30 秒发 JSON ping，断线后重新订阅。
class MSXQuotaIndexWsSession implements MSXQuotaIndexSocket {
  MSXQuotaIndexWsSession({
    String Function()? url,
    Future<MSXQuotaIndexTransport> Function(String url)? connect,
    this.pingEvery = const Duration(seconds: 30),
    this.reconnectAfter = const Duration(seconds: 2),
    this.onError,
  })  : _url = url ?? msxQuotaIndexWsUrl,
        _connect = connect ?? _connectOwnedSocket;

  final String Function() _url;
  final Future<MSXQuotaIndexTransport> Function(String url) _connect;
  final Duration pingEvery;
  final Duration reconnectAfter;
  final MSXQuotaIndexErrorReporter? onError;

  final StreamController<MSXQuotaIndexTick> _ticks =
      StreamController<MSXQuotaIndexTick>.broadcast();

  StreamSubscription<String>? _messages;
  Timer? _ping;
  Timer? _reconnect;
  MSXQuotaIndexTransport? _transport;
  void Function()? _gateClose;
  bool _stopped = false;
  bool _started = false;
  bool _reconnectPending = false;
  int _generation = 0;

  @override
  Stream<MSXQuotaIndexTick> get ticks => _ticks.stream;

  @override
  Future<void> start() async {
    if (_stopped || _started) {
      return;
    }
    _started = true;
    _ensureGate();
    await _connectNow();
  }

  @override
  Future<void> stop() async {
    if (_stopped) {
      return;
    }
    // 先标记停止，避免关闭过程里的 onDone 再排一次重连。
    _stopped = true;
    _generation++;
    _reconnect?.cancel();
    _reconnect = null;
    _reconnectPending = false;
    _ping?.cancel();
    _ping = null;
    final transport = _transport;
    final messages = _messages;
    _transport = null;
    _messages = null;
    if (transport != null) {
      try {
        transport.send(jsonEncode(msxQuotaIndexUnsubscribeBody()));
      } catch (error, stackTrace) {
        _report('三大指数行情退订失败 type=${error.runtimeType}', stackTrace);
      }
    }
    if (messages != null) {
      await messages.cancel().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          _report('三大指数行情订阅关闭失败 type=${error.runtimeType}', stackTrace);
        },
      );
    }
    if (transport != null) {
      await transport.close().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          _report('三大指数行情连接关闭失败 type=${error.runtimeType}', stackTrace);
        },
      );
    }
    if (!_ticks.isClosed) {
      await _ticks.close();
    }
    final gate = _gateClose;
    if (gate != null) {
      MSXEnvironmentSwitchGate.unregister(gate);
      _gateClose = null;
    }
  }

  void _ensureGate() {
    if (_gateClose != null) {
      return;
    }
    _gateClose = _closeForEnvironment;
    MSXEnvironmentSwitchGate.register(_gateClose!);
  }

  /// 环境切换后进程不再恢复连接，这里只关掉当前这一路。
  void _closeForEnvironment() {
    _stopped = true;
    _generation++;
    _reconnect?.cancel();
    _ping?.cancel();
    final messages = _messages;
    final transport = _transport;
    _messages = null;
    _transport = null;
    if (messages != null) {
      unawaited(messages.cancel().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          _report('三大指数行情订阅关闭失败 type=${error.runtimeType}', stackTrace);
        },
      ));
    }
    if (transport != null) {
      unawaited(transport.close().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          _report('三大指数行情连接关闭失败 type=${error.runtimeType}', stackTrace);
        },
      ));
    }
  }

  Future<void> _connectNow() async {
    if (_stopped || MSXEnvironmentSwitchGate.blocked) {
      return;
    }
    final generation = _generation;
    final url = _url().trim();
    if (url.isEmpty) {
      _scheduleReconnect();
      return;
    }
    try {
      final transport = await _connect(url);
      if (_stopped ||
          generation != _generation ||
          MSXEnvironmentSwitchGate.blocked) {
        await transport.close();
        return;
      }
      _transport = transport;
      _messages = transport.incoming.listen(
        _onMessage,
        onError: (Object error, StackTrace stackTrace) {
          _report('三大指数行情读取失败 type=${error.runtimeType}', stackTrace);
          _scheduleReconnect();
        },
        onDone: _scheduleReconnect,
      );
      _sendJson(msxQuotaIndexSubscribeBody());
      _startPing();
    } catch (error, stackTrace) {
      if (_stopped || generation != _generation) {
        return;
      }
      _report('三大指数行情连接失败 type=${error.runtimeType}', stackTrace);
      _scheduleReconnect();
    }
  }

  void _onMessage(String raw) {
    if (_stopped || _ticks.isClosed) {
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return;
      }
      final tick = MSXQuotaIndexTick.tryParseMessage(
        Map<String, dynamic>.from(decoded),
      );
      if (tick != null) {
        _ticks.add(tick);
      }
    } catch (error, stackTrace) {
      _report('三大指数行情消息无法解析 type=${error.runtimeType}', stackTrace);
    }
  }

  void _startPing() {
    _ping?.cancel();
    // 行情推送不算心跳。读超时按 JSON ping 计算，所以固定 30 秒发一次。
    _ping = Timer.periodic(pingEvery, (_) {
      if (_stopped) {
        return;
      }
      _sendJson(const {'action': 'ping'});
    });
  }

  void _sendJson(Object body) {
    final transport = _transport;
    if (transport == null || _stopped) {
      return;
    }
    transport.send(jsonEncode(body));
  }

  void _scheduleReconnect() {
    if (_stopped || _reconnectPending) {
      return;
    }
    _reconnectPending = true;
    final generation = _generation;
    _ping?.cancel();
    _ping = null;
    final messages = _messages;
    final transport = _transport;
    _messages = null;
    _transport = null;
    if (messages != null) {
      unawaited(messages.cancel().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          _report('三大指数行情订阅关闭失败 type=${error.runtimeType}', stackTrace);
        },
      ));
    }
    if (transport != null) {
      unawaited(transport.close().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          _report('三大指数行情连接关闭失败 type=${error.runtimeType}', stackTrace);
        },
      ));
    }
    _reconnect = Timer(reconnectAfter, () {
      _reconnectPending = false;
      if (_stopped || generation != _generation) {
        return;
      }
      unawaited(_connectNow());
    });
  }

  void _report(String message, StackTrace stackTrace) {
    onError?.call(message, stackTrace);
  }
}

Future<MSXQuotaIndexTransport> _connectOwnedSocket(String url) async {
  final socket = await connectWithOwnedHttpClient(url);
  return _MSXQuotaWebSocketTransport(socket);
}

class _MSXQuotaWebSocketTransport implements MSXQuotaIndexTransport {
  _MSXQuotaWebSocketTransport(this._socket);

  final WebSocket _socket;

  @override
  Stream<String> get incoming => _socket.map(_messageText);

  @override
  void send(String data) {
    _socket.add(data);
  }

  @override
  Future<void> close() => _socket.close();
}

String _messageText(dynamic event) {
  if (event is String) {
    return event;
  }
  if (event is List<int>) {
    return utf8.decode(event);
  }
  return '$event';
}
