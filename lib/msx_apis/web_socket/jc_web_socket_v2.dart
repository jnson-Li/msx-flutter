import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:web_socket_client/web_socket_client.dart';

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
  });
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
  }) {
    _wsHost = wsHost;
    _listener = listener;
    _init();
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

  /// 是否正在关闭旧连接
  bool _isClosingOldSocket = false;

  void _init() {
  }

  /// 释放资源
  void dispose() {
    if (_isDisposed) {
      return;
    }
    
    _isDisposed = true;

    _stopPingTimer();
    _connectionSubscription?.cancel();
    _messageSubscription?.cancel();
    
    try {
      if (_socket != null) {
        _socket?.close(1000, '正常关闭');
      }
    } catch (e) {}
    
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
    MSXUserBehaviorTracker().trackWebSocketInfo(
      extraData: {
        'action': 'app_paused',
        'status': _connectStatus.toString(),
        'queue_size': _messageQueue.length,
      },
    );
    _stopPingTimer();
    
    try {
      if (_socket != null) {
        _socket?.close(1000, 'App 进入后台');
      }
    } catch (e) {
    }
    
    _connectStatus = WSConnectStatus.disconnected;
  }

  /// App 恢复前台
  void _handleAppResumed() {
    MSXUserBehaviorTracker().trackWebSocketInfo(
      extraData: {
        'action': 'app_resumed',
        'status': _connectStatus.toString(),
        'queue_size': _messageQueue.length,
      },
    );
    connect();
  }

  /// 连接 WebSocket
  Future<bool> connect() async {
    if (_isDisposed) {
      return false;
    }

    if (_isInBackground) {
      return false;
    }

    // 等待旧连接关闭
    if (_isClosingOldSocket) {
      int waitCount = 0;
      while (_isClosingOldSocket && waitCount < 10) {
        await Future.delayed(const Duration(milliseconds: 100));
        waitCount++;
      }
      if (_isClosingOldSocket) {
        _isClosingOldSocket = false;
      }
    }

    // 关闭旧连接
    if (_socket != null) {
      _isClosingOldSocket = true;
      
      try {
        await _connectionSubscription?.cancel();
        await _messageSubscription?.cancel();
        _connectionSubscription = null;
        _messageSubscription = null;
        _socket?.close(1000, '重新连接');
        await Future.delayed(const Duration(milliseconds: 300));
      } catch (e) {
      } finally {
        _socket = null;
        _isClosingOldSocket = false;
      }
    }

    return _bindServer();
  }

  /// 断开连接
  void disconnect() {
    if (_isDisposed) return;

    _connectStatus = WSConnectStatus.disconnected;
    _stopPingTimer();
    
    try {
      if (_socket != null) {
        _socket?.close(1000, '用户主动断开');
      }
    } catch (e) {
    }
    
    _socket = null;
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
      final removed = _messageQueue.removeFirst();
    }

    _messageQueue.addLast(message);
  }

  /// 发送队列中的消息
  void _flushMessageQueue() {
    if (!enableMessageQueue || _messageQueue.isEmpty) return;

    final queueSize = _messageQueue.length;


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

    if (successCount > 0) {
    }
  }

  /// 连接到服务器
  Future<bool> _bindServer() async {
    if (_isDisposed || _isInBackground) return false;

    try {
      final host = _wsHost.call();
      final uri = Uri.parse(host);

    MSXUserBehaviorTracker().trackWebSocketInfo(
        extraData: {
          'action': 'connect_to_server',
          'host': host,
          'uri': uri.toString(),
        },
      );

      // 创建重连策略
      final backoff = BinaryExponentialBackoff(
        initial: Duration(seconds: reconnectConfig.initialInterval),
        maximumStep: _calculateMaxStep(),
      );

      // 创建代理（如需要）
      HttpClient? customClient;
      if (MSXDevToolConfig.proxyIp.isNotEmpty) {
        customClient = HttpClient();
        customClient.connectionTimeout = connectionTimeout;
        customClient.findProxy = (uri) {
          return "PROXY ${MSXDevToolConfig.proxyIp}:${MSXDevToolConfig.proxyPort};";
        };
        customClient.badCertificateCallback =
            (X509Certificate cert, String host, int port) => true;
      }

      // 创建WebSocket
      _socket = WebSocket(uri, backoff: backoff, customClient: customClient);

      // 监听连接状态
      _connectionSubscription = _socket!.connection.listen(
        _onConnectionState,
        onError: (error) {
          MSXUserBehaviorTracker().trackWebSocketInfo(
            extraData: {
              'action': 'connection_state_stream_error',
              'error': error.toString(),
              'error_type': error.runtimeType.toString(),
            },
          );
        },
      );

      // 监听消息
      _messageSubscription = _socket!.messages.listen(
        _onMessage,
        onError: (error) {
          MSXUserBehaviorTracker().trackWebSocketInfo(
            extraData: {
              'action': 'message_stream_error',
              'error': error.toString(),
              'error_type': error.runtimeType.toString(),
            },
          );
          _listener.onConnectionError(this, error);
        },
      );

      return true;
    } catch (e) {
      MSXUserBehaviorTracker().trackWebSocketInfo(
        extraData: {
          'action': 'connect_failed',
          'error': e.toString(),
          'error_type': e.runtimeType.toString(),
        },
      );
      _connectStatus = WSConnectStatus.connectFailed;
      _listener.connectionDidChanged(this);
      return false;
    }
  }

  /// 计算最大退避步数
  int _calculateMaxStep() {
    int step = 0;
    int current = reconnectConfig.initialInterval;
    while (current < reconnectConfig.maxInterval && step < 20) {
      step++;
      current = reconnectConfig.initialInterval * (1 << step); // 2^step
    }
    return step > 0 ? step - 1 : 0;
  }

  /// 处理连接状态变化
  void _onConnectionState(ConnectionState state) {
    if (_isDisposed) return;

    if (state is Connecting) {
      _connectStatus = WSConnectStatus.connecting;
      MSXUserBehaviorTracker().trackWebSocketInfo(
        extraData: {
          'state': 'connecting',
          'queue_size': _messageQueue.length,
        },
      );
      _listener.connectionDidChanged(this);
      
    } else if (state is Connected) {
      _connectStatus = WSConnectStatus.connected;
      MSXUserBehaviorTracker().trackWebSocketInfo(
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
      MSXUserBehaviorTracker().trackWebSocketInfo(
        extraData: {
          'state': 'reconnecting',
          'reconnect_config': '${reconnectConfig.initialInterval}s~${reconnectConfig.maxInterval}s',
        },
      );
      _stopPingTimer();
      _listener.connectionDidChanged(this);
      
    } else if (state is Reconnected) {
      _connectStatus = WSConnectStatus.connected;
      _startPingTimer();
      _listener.connectionDidChanged(this);
      if (_messageQueue.isNotEmpty) {
        _flushMessageQueue();
      }
      
    } else if (state is Disconnected) {
      final disconnectedState = state;
      final code = disconnectedState.code;
      final reason = disconnectedState.reason ?? "无";
      final error = disconnectedState.error;
      
      String errorMsg = '';
      String errorType = '';
      if (error != null) {
        errorMsg = ', 错误: ${error.runtimeType} - $error';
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
      
      
      MSXUserBehaviorTracker().trackWebSocketInfo(
        extraData: {
          'state': 'disconnected',
          'code': code,
          'reason': reason,
          'error_type': errorType,
          'error_msg': errorMsg,
          'code_msg': codeMsg,
          'is_user_disconnected': _connectStatus == WSConnectStatus.disconnected,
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
      final eventStr = event.toString();
      final preview = eventStr.length > 100 ? eventStr.substring(0, 100) : eventStr;
      logger.e('[WS_V2] 消息解析失败: ${e.runtimeType} - $e, 原始数据: $preview');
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
      logger.e('[WS_V2] Ping失败: ${e.runtimeType} - $e');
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
