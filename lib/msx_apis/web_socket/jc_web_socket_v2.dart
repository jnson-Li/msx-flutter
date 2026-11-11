import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_tracker/msx_ws_diagnostic_log.dart';
import 'package:web_socket_client/web_socket_client.dart';

import 'owned_web_socket_client.dart';

typedef StringCallback = String Function();

/// WebSocket 连接状态
enum WSConnectStatus {
  /// 初始状态
  init,

  /// 连接中
  connecting,

  /// 已连接
  connected,

  /// 连接失败
  connectFailed,

  /// 已断开（用户主动）
  disconnected,
}

/// 重连策略配置
class ReconnectConfig {
  /// 初始重连间隔（秒）
  final int initialInterval;

  /// 最大重连间隔（秒）
  final int maxInterval;

  /// 指数退避系数
  final double backoffMultiplier;

  const ReconnectConfig({
    this.initialInterval = 1,
    this.maxInterval = 60,
    this.backoffMultiplier = 2.0,
  }) : assert(initialInterval > 0),
       assert(maxInterval >= initialInterval),
       assert(backoffMultiplier > 1);

  /// 内部重连与组件重建共用同一实例，持续失败时不会重新从最短间隔开始。
  Backoff createBackoff() => _BoundedReconnectBackoff(this);
}

/// 持续失败时按倍数延长等待，并精确限制最大间隔，避免步数换算导致上限失真。
class _BoundedReconnectBackoff implements Backoff {
  _BoundedReconnectBackoff(this.config) {
    reset();
  }

  final ReconnectConfig config;
  late Duration _nextDelay;

  @override
  Duration next() {
    final delay = _nextDelay;
    final maximum = Duration(seconds: config.maxInterval).inMicroseconds;
    final next = (delay.inMicroseconds * config.backoffMultiplier).round();
    _nextDelay = Duration(microseconds: next.clamp(1, maximum).toInt());
    return delay;
  }

  @override
  void reset() {
    _nextDelay = Duration(seconds: config.initialInterval);
  }
}

/// 改进版 WebSocket 管理类
///
class JCWebSocketV2 {
  JCWebSocketV2(
    StringCallback wsHost,
    WebSocketListenerV2 listener, {
    this.reconnectConfig = const ReconnectConfig(),
    this.pingInterval = const Duration(seconds: 10),
    this.connectionTimeout = const Duration(seconds: 8),
    this.enableMessageQueue = true,
    this.maxQueueSize = 50,
    this.customClientFactory,
    this.socketFactory,
  }) {
    _wsHost = wsHost;
    _listener = listener;
    _init();
    MSXEnvironmentSwitchGate.register(dispose);
  }

  /// host 回调
  late final StringCallback _wsHost;

  /// listener
  late final WebSocketListenerV2 _listener;

  /// 重连配置
  final ReconnectConfig reconnectConfig;

  /// ping 间隔
  final Duration pingInterval;

  /// 连接超时时间
  final Duration connectionTimeout;

  /// 是否启用消息队列
  final bool enableMessageQueue;

  /// 消息队列最大大小
  final int maxQueueSize;

  /// 返回本组件独占的客户端，组件负责关闭；默认显式使用统一代理策略。
  final HttpClient Function()? customClientFactory;
  final WebSocket Function(Uri, Backoff, HttpClient?)? socketFactory;
  HttpClient? _customClient;

  /// WebSocket 实例
  WebSocket? _socket;

  /// 连接状态订阅
  StreamSubscription<ConnectionState>? _connectionSubscription;

  /// 消息订阅
  StreamSubscription<dynamic>? _messageSubscription;

  /// 连接状态
  WSConnectStatus _connectStatus = WSConnectStatus.init;

  /// 消息队列（离线时缓存）
  final Queue<String> _messageQueue = Queue<String>();

  /// 是否已释放
  bool _isDisposed = false;

  /// 应用是否在后台
  bool _isInBackground = false;

  /// ping 定时器
  Timer? _pingTimer;

  /// 自动重连组件耗尽重试并关闭状态流后，重新创建连接组件。
  Timer? _reconnectTimer;

  late final Backoff _reconnectBackoff = reconnectConfig.createBackoff();

  // 合并并发 connect；生命周期代次防止等待旧连接期间已断开/销毁后重新建连。
  Future<bool>? _connectFuture;
  int _connectionGeneration = 0;

  // 状态诊断按实例合并，异常和业务通知继续逐次记录，释放时输出剩余计数。
  late final _diagnosticLog = MSXWsDiagnosticLog(write: (data) {
    MSXUserBehaviorTracker().trackWebSocketInfo(extraData: data);
  });

  void _recordDiagnostic({required Map<String, dynamic> extraData}) {
    _diagnosticLog.record(extraData);
  }

  void _init() {}

  /// 释放资源
  void dispose() {
    MSXEnvironmentSwitchGate.unregister(dispose);
    if (_isDisposed) {
      return;
    }

    _diagnosticLog.close();
    _isDisposed = true;

    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    _closeSocket('正常关闭');

    if (_messageQueue.isNotEmpty) {
      _messageQueue.clear();
    }

    _connectionSubscription = null;
    _messageSubscription = null;
    _socket = null;
  }

  /// 获取当前连接状态
  WSConnectStatus get connectStatus => _connectStatus;

  /// 是否已连接
  bool isConnected() {
    return _connectStatus == WSConnectStatus.connected;
  }

  /// 应用生命周期变化（由外部调用）
  void onAppLifecycleChanged(bool isInBackground) {
    if (_isDisposed) return;

    _isInBackground = isInBackground;

    if (isInBackground) {
      _handleAppPaused();
    } else {
      _handleAppResumed();
    }
  }

  /// App 进入后台
  void _handleAppPaused() {
    _recordDiagnostic(
      extraData: {
        'action': 'app_paused',
        'status': _connectStatus.toString(),
        'queue_size': _messageQueue.length,
      },
    );
    _closeSocket('App 进入后台');

    _connectStatus = WSConnectStatus.disconnected;
    // 旧订阅已取消，主动通知业务层，不能再依赖旧组件稍后发出的 Disconnected。
    _listener.connectionDidChanged(this);
  }

  /// App 恢复前台
  void _handleAppResumed() {
    _recordDiagnostic(
      extraData: {
        'action': 'app_resumed',
        'status': _connectStatus.toString(),
        'queue_size': _messageQueue.length,
      },
    );
    connect();
  }

  /// 连接 WebSocket
  Future<bool> connect() {
    if (MSXEnvironmentSwitchGate.blocked) return Future.value(false);
    if (_isDisposed || _isInBackground) return Future.value(false);
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    if (_connectFuture != null) return _connectFuture!;
    late final Future<bool> operation;
    operation = _replaceConnection().whenComplete(() {
      // 后台/主动断开会作废旧任务，旧任务完成不得覆盖前台新任务的引用。
      if (identical(_connectFuture, operation)) _connectFuture = null;
    });
    return _connectFuture = operation;
  }

  Future<bool> _replaceConnection() async {
    final hadSocket = _socket != null;
    _closeSocket('重新连接');
    final generation = _connectionGeneration;
    if (hadSocket) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (generation != _connectionGeneration) return false;
    return _bindServer();
  }

  /// 先解绑实例归属，再停止旧组件的自动重连，最后释放其专用 HttpClient。
  /// 所有主动结束路径共用此入口，重复关闭不会影响随后创建的新客户端。
  /// 普通网络断线不调用这里：同一个自动重连组件仍然需要这个客户端。
  void _closeSocket(String reason) {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _connectionGeneration++;
    _connectFuture = null;
    final socket = _socket;
    final client = _customClient;
    final connectionSubscription = _connectionSubscription;
    final messageSubscription = _messageSubscription;
    _socket = null;
    _customClient = null;
    _connectionSubscription = null;
    _messageSubscription = null;
    _stopPingTimer();
    for (final subscription in [connectionSubscription, messageSubscription]) {
      if (subscription != null) {
        unawaited(subscription.cancel().catchError((Object error) {
          logger.w('[WS_V2] 取消订阅失败: ${error.runtimeType}');
        }));
      }
    }
    try {
      socket?.close(1000, reason);
    } catch (error) {
      logger.w('[WS_V2] 关闭连接失败: ${error.runtimeType}');
    } finally {
      client?.close(force: true);
    }
  }

  void _scheduleReconnect() {
    if (_isDisposed || _isInBackground || _reconnectTimer != null) return;

    _reconnectTimer = Timer(
      _reconnectBackoff.next(),
      () {
        _reconnectTimer = null;
        if (!_isDisposed && !_isInBackground && !isConnected()) {
          connect();
        }
      },
    );
  }

  /// 断开连接
  void disconnect() {
    if (_isDisposed) return;

    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _connectStatus = WSConnectStatus.disconnected;
    _closeSocket('用户主动断开');
    _listener.connectionDidChanged(this);
  }

  /// 重新连接
  void reconnect() {
    if (_isDisposed) return;

    disconnect();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (!_isDisposed && !_isInBackground) {
        connect();
      }
    });
  }

  /// 发送消息
  void sendMessage(String message) {
    if (_isDisposed) return;

    if (isConnected() && _socket != null) {
      try {
        _socket!.send(message);
      } catch (e) {
        _enqueueMessage(message);
      }
    } else {
      _enqueueMessage(message);
    }
  }

  /// 消息入队
  void _enqueueMessage(String message) {
    if (!enableMessageQueue) {
      return;
    }

    if (_messageQueue.length >= maxQueueSize) {
      _messageQueue.removeFirst();
    }

    _messageQueue.addLast(message);
  }

  /// 发送队列中的消息
  void _flushMessageQueue() {
    if (!enableMessageQueue || _messageQueue.isEmpty) return;

    int successCount = 0;
    while (_messageQueue.isNotEmpty && isConnected()) {
      final message = _messageQueue.removeFirst();
      try {
        _socket?.send(message);
        successCount++;
      } catch (e) {
        _messageQueue.addFirst(message);
        break;
      }
    }

    if (successCount > 0) {}
  }

  /// 连接到服务器
  Future<bool> _bindServer() async {
    if (_isDisposed || _isInBackground) return false;

    try {
      final host = _wsHost.call();
      final uri = Uri.parse(host);

      _recordDiagnostic(
        extraData: {
          'action': 'connect_to_server',
          'scheme': uri.scheme,
        },
      );

      // 两层重试共用退避进度；组件重建后仍保持长间隔，连接成功才重置。
      final backoff = _reconnectBackoff;

      // 自动重连组件会复用客户端。不能在本方法 finally 中释放；将所有权保留
      // 到组件结束。先记录归属再配置，确保配置或构造失败同样能清理已创建资源。
      final customClient = customClientFactory != null
          ? customClientFactory!()
          : createWebSocketHttpClient();
      _customClient = customClient;
      configureWebSocketHttpClient(customClient, connectionTimeout);
      final socket = socketFactory != null
          ? socketFactory!(uri, backoff, customClient)
          : WebSocket(
              uri,
              backoff: backoff,
              pingInterval: pingInterval,
              customClient: customClient,
            );
      _socket = socket;

      // 监听连接状态
      _connectionSubscription = _socket!.connection.listen(
        _onConnectionState,
        onDone: () {
          // 自动重连耗尽等终止场景也会关闭状态流；只清理仍属于该组件的客户端。
          if (identical(_socket, socket)) {
            final client = _customClient;
            _customClient = null;
            client?.close(force: true);
            if (_connectStatus != WSConnectStatus.disconnected) {
              _connectStatus = WSConnectStatus.connectFailed;
              _listener.connectionDidChanged(this);
              _scheduleReconnect();
            }
          }
        },
        onError: (error) {
          _recordDiagnostic(
            extraData: {
              'action': 'connection_state_stream_error',
              'error_type': error.runtimeType.toString(),
            },
          );
        },
      );

      // 监听消息
      _messageSubscription = _socket!.messages.listen(
        _onMessage,
        onError: (error) {
          _recordDiagnostic(
            extraData: {
              'action': 'message_stream_error',
              'error_type': error.runtimeType.toString(),
            },
          );
          _listener.onConnectionError(this, error);
        },
      );

      return true;
    } catch (e) {
      _closeSocket('连接初始化失败');
      _recordDiagnostic(
        extraData: {
          'action': 'connect_failed',
          'error_type': e.runtimeType.toString(),
        },
      );
      _connectStatus = WSConnectStatus.connectFailed;
      _listener.connectionDidChanged(this);
      _scheduleReconnect();
      return false;
    }
  }

  /// 处理连接状态变化
  void _onConnectionState(ConnectionState state) {
    if (_isDisposed) return;

    if (state is Connecting) {
      _connectStatus = WSConnectStatus.connecting;
      _recordDiagnostic(
        extraData: {
          'state': 'connecting',
          'queue_size': _messageQueue.length,
        },
      );
      _listener.connectionDidChanged(this);
    } else if (state is Connected) {
      _reconnectBackoff.reset();
      _connectStatus = WSConnectStatus.connected;
      _recordDiagnostic(
        extraData: {
          'state': 'connected',
          'queue_size': _messageQueue.length,
          'ping_interval': pingInterval.inSeconds,
        },
      );
      _startPingTimer();
      _listener.connectionDidChanged(this);
      if (_messageQueue.isNotEmpty) {
        _flushMessageQueue();
      }
    } else if (state is Reconnecting) {
      _connectStatus = WSConnectStatus.connectFailed;
      _recordDiagnostic(
        extraData: {
          'state': 'reconnecting',
          'reconnect_config':
              '${reconnectConfig.initialInterval}s~${reconnectConfig.maxInterval}s',
        },
      );
      _stopPingTimer();
      _listener.connectionDidChanged(this);
    } else if (state is Reconnected) {
      _reconnectBackoff.reset();
      _connectStatus = WSConnectStatus.connected;
      _startPingTimer();
      _listener.connectionDidChanged(this);
      if (_messageQueue.isNotEmpty) {
        _flushMessageQueue();
      }
    } else if (state is Disconnected) {
      final disconnectedState = state;
      final code = disconnectedState.code;
      final reasonLength = disconnectedState.reason?.length ?? 0;
      final error = disconnectedState.error;

      String errorMsg = '';
      String errorType = '';
      if (error != null) {
        errorMsg = ', 错误: ${error.runtimeType}';
        errorType = error.runtimeType.toString();
        if (error is SocketException) {
          errorMsg += ' (SocketException)';
        } else if (error is TimeoutException) {
          errorMsg += ' (连接超时)';
        } else if (error is HandshakeException) {
          errorMsg += ' (SSL/TLS证书问题)';
        }
      }

      String codeMsg = '';
      if (code == 1000) {
        codeMsg = ' (正常关闭)';
      } else if (code == 1001) {
        codeMsg = ' (端点离开)';
      } else if (code == 1006) {
        codeMsg = ' (异常关闭-可能网络中断)';
      }

      _recordDiagnostic(
        extraData: {
          'state': 'disconnected',
          'code': code,
          'reason_length': reasonLength,
          'error_type': errorType,
          'error_msg': errorMsg,
          'code_msg': codeMsg,
          'is_user_disconnected':
              _connectStatus == WSConnectStatus.disconnected,
        },
      );

      if (_connectStatus == WSConnectStatus.disconnected) {
        logger.i('[WS_V2] 用户主动断开，不会自动重连');
      } else {
        _connectStatus = WSConnectStatus.connectFailed;
      }

      _stopPingTimer();
      _listener.connectionDidChanged(this);
    } else if (state is Disconnecting) {
      logger.i('[WS_V2] [Disconnecting] 正在断开...');
    } else {
      logger.i('[WS_V2] [Unknown] 未知状态: ${state.runtimeType}');
    }
  }

  /// 处理接收到的消息
  void _onMessage(dynamic event) {
    if (MSXEnvironmentSwitchGate.blocked) return;
    if (_isDisposed) return;

    try {
      final message = event.toString();

      if (message == 'pong') {
        return;
      }

      final data = json.decode(message);

      if (data is Map<String, dynamic>) {
        _listener.distributePacket(this, data);
      } else {
        logger.i('[WS_V2] 收到非Map数据: ${data.runtimeType}');
      }
    } catch (e) {
      logger.e('[WS_V2] 消息解析失败: ${e.runtimeType}');
    }
  }

  /// 启动 ping 定时器
  void _startPingTimer() {
    _stopPingTimer();
    if (_isDisposed) return;

    _pingTimer = Timer.periodic(pingInterval, (timer) {
      if (_isDisposed || !isConnected()) {
        timer.cancel();
        return;
      }
      _sendPing();
    });
  }

  /// 停止 ping 定时器
  void _stopPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = null;
  }

  /// 发送 ping
  void _sendPing() {
    if (_isDisposed || !isConnected() || _socket == null) return;

    try {
      _socket!.send('ping');
    } catch (e) {
      logger.e('[WS_V2] Ping失败: ${e.runtimeType}');
    }
  }

  /// 获取消息队列大小
  int get messageQueueSize => _messageQueue.length;

  /// 清空消息队列
  void clearMessageQueue() {
    final size = _messageQueue.length;
    _messageQueue.clear();
    if (size > 0) {
      logger.i('[WS_V2] 清空队列 $size 条消息');
    }
  }
}

/// WebSocket 监听器接口
abstract class WebSocketListenerV2 {
  /// 组件的唯一标识名字，用于查找
  String get key;

  /// 组件支持的方法指令组，用于分发业务
  List<String> get method;

  /// 根据监听器类型，分发数据给监听者处理
  bool distributePacket(JCWebSocketV2 service, Map<String, dynamic> data);

  /// WebSocket 连接状态变更回调
  void connectionDidChanged(JCWebSocketV2 service);

  /// 连接错误回调
  void onConnectionError(JCWebSocketV2 service, dynamic error) {
    // 默认实现为空，子类可选择性覆盖
  }
}
