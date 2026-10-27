import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'owned_web_socket_client.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';

typedef StringCallback = String Function();

enum _WSConnectStatus {
  init,
  connecting,
  connected,
  connectFailed,
}

class JCWebSocket with WidgetsBindingObserver {
  JCWebSocket(StringCallback wsHost, WebSocketListener listener) {
    MSXEnvironmentSwitchGate.register(_pauseForEnvironmentSwitch);
    _wsHost = wsHost;
    _listener = listener;
    _bindServer();
    _startRepeatConnectTimer();
    // 添加应用生命周期监听
    WidgetsBinding.instance.addObserver(this);
  }

  bool _hasChannel = false;

  // 只停止当前已经建立的连接；握手中的连接由 _bindServer 返回后再检查并关闭。
  void _pauseForEnvironmentSwitch() {
    _stopRepeatConnectTimer();
    _stopPingTimer();
    if (_hasChannel) {
      unawaited(_channel.close().then<void>((_) {}, onError: (Object error) {
        logger.w('Environment WebSocket close failed: ${error.runtimeType}');
      }));
    }
  }

  /// host
  late StringCallback _wsHost;

  /// listener
  late WebSocketListener _listener;

  /// channel
  late WebSocket _channel;

  /// 是否已连接
  // bool _isConnected = false;
  _WSConnectStatus _wsConnectStatus = _WSConnectStatus.init;

  /// 重连 timer
  Timer? _repeatConnectTimer;

  /// 重连间隔
  final int _repeatConnectInterval = 2;

  /// ping timer
  Timer? _pingTimer;

  /// ping 间隔
  final int _pingInterval = 10;

  /// socket连接状态
  String wSConnectStatus() {
    switch (_wsConnectStatus) {
      case _WSConnectStatus.init:
        return '初始化';
      case _WSConnectStatus.connecting:
        return '连接中';
      case _WSConnectStatus.connected:
        return '已连接';
      case _WSConnectStatus.connectFailed:
        return '连接失败';
      default:
        return '其他';
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // 应用从后台恢复到前台
        _startRepeatConnectTimer();
        break;
      case AppLifecycleState.detached:
        break;
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
        break;
      case AppLifecycleState.paused:
        break;
    }
  }

  /// 消息关闭
  onDone() {
    if (MSXEnvironmentSwitchGate.blocked) return;
    // logger.d('[WS_OPT] onDone closeCode=${_channel.closeCode}');
    _wsConnectStatus = _WSConnectStatus.connectFailed;
    _channel.close().then((value) {
      _startRepeatConnectTimer();
      _stopPingTimer();
      _listener.networkDidChanged(this);
      // logger.d('[WS_OPT] onDone -> trigger reconnect');
    }).onError((error, stackTrace) {
      // logger.d(
      //     '[WS_OPT] onDone error: WebSocket closed with reason: ${_channel.closeCode}');
    });
  }

  /// 消息错误
  onError(err) {
    // logger.d('[WS_OPT] onError - $err');
    _wsConnectStatus = _WSConnectStatus.connectFailed;
    _channel.close().then((value) {
      _startRepeatConnectTimer();
      _stopPingTimer();
      _listener.networkDidChanged(this);
      // logger.d('[WS_OPT] onError -> trigger reconnect');
    });
  }

  /// 接收推送
  onData(event) {
    if (MSXEnvironmentSwitchGate.blocked) return;
    _wsConnectStatus = _WSConnectStatus.connected;
    if (event != "pong") {
      try {
        final data = json.decode(event);

        if (data is Map<String, dynamic>) {
          _listener.distributePacket(this, data);
        }
      } catch (e) {
        // logger.e('[WS_OPT] onData decode error: ${e.runtimeType}');
        MSXUserBehaviorTracker().trackUserWebScoketEvent(
            topic: 'error', extraData: {'error_type': e.runtimeType.toString()});
      }
    }
  }

  /// 重连
  void rebindServer() {
    if (MSXEnvironmentSwitchGate.blocked) return;
    _wsConnectStatus = _WSConnectStatus.connectFailed;
    // logger.d('[WS_OPT] rebindServer called');
    _channel.close().then((value) {
      // logger.d("rebindServer _bindServer");
      _bindServer();
    });
  }

  /// 断开连接
  void leaveServer() {
    if (MSXEnvironmentSwitchGate.blocked) return;
    _wsConnectStatus = _WSConnectStatus.connectFailed;
    // logger.d('[WS_OPT] leaveServer called');
    _listener.networkDidChanged(this);
    _channel.close();
  }

  /// 是否建立连接
  bool isConnected() {
    if (MSXEnvironmentSwitchGate.blocked) return false;
    return _wsConnectStatus == _WSConnectStatus.connected;
  }

  /// 发送请求
  void request(String data) {
    if (MSXEnvironmentSwitchGate.blocked) return;
    if (isConnected()) {
      _channel.add(data);
      // logger.d('[WS_OPT] request sent on open connection');
      return;
    }
    if (_wsConnectStatus == _WSConnectStatus.connecting) {
      // logger.d(
      //     '[WS_OPT] request skipped: still connecting, will flush after connected');
      return;
    }
    // logger.d('[WS_OPT] request while disconnected -> trigger _bindServer');
    _bindServer();
  }

  /// 连接 websocket
  Future<bool?> bindServer() async {
    return _bindServer();
  }

  /// 连接 websocket
  Future<bool?> _bindServer() async {
    if (MSXEnvironmentSwitchGate.blocked) return false;
    // logger.d("_bindServer $_wsConnectStatus");
    if (isConnected()) {
      return Future.value(true);
    }
    if (_wsConnectStatus == _WSConnectStatus.connecting) {
      // logger.d('[WS_OPT] skip _bindServer: already connecting');
      return Future.value(null);
    }
    // logger.d('[WS_OPT] _bindServer enter, status=$_wsConnectStatus');
    try {
      var host = _wsHost.call();
      // logger.d('[WS_OPT] connect attempt -> $host');
      _wsConnectStatus = _WSConnectStatus.connecting;
      // 每次握手拥有独立 HttpClient，成功/失败均由 helper 在 finally 中释放。
      // 成功升级后的 Socket 归 WebSocket 管理，继续沿用原有订阅、心跳和重连流程。
      _channel = await connectWithOwnedHttpClient(host);
      _hasChannel = true;
      if (MSXEnvironmentSwitchGate.blocked) {
        await _channel.close();
        return false;
      }
      _channel.listen(onData, onError: onError, onDone: onDone);
      if (_channel.closeCode == null && _channel.closeReason == null) {
        // logger.d('[WS_OPT] connect success -> $host');
        _stopRepeatConnectTimer();
        _startPingTimer();
        _wsConnectStatus = _WSConnectStatus.connected;
        _listener.networkDidChanged(this);
        return Future.value(true);
      } else {
        // logger.e('[WS_OPT] connect failed closeCode=${_channel.closeCode}');
        _wsConnectStatus = _WSConnectStatus.connectFailed;
        _listener.networkDidChanged(this);
        return Future.value(false);
      }
    } catch (e) {
      _wsConnectStatus = _WSConnectStatus.connectFailed;
      // logger.e('[WS_OPT] connect exception: $e');
      _listener.networkDidChanged(this);
      return Future.value(false);
    }
  }

  /// 开启重连定时器
  void _startRepeatConnectTimer() {
    if (MSXEnvironmentSwitchGate.blocked) return;
    // logger.d("---------request  _startRepeatConnectTimer");
    _repeatConnectTimer ??=
        Timer.periodic(Duration(seconds: _repeatConnectInterval), (timer) {
      if (_wsConnectStatus == _WSConnectStatus.connecting) {
        // logger.d('[WS_OPT] reconnect tick skipped: still connecting');
        return;
      }
      // logger.d('[WS_OPT] reconnect tick -> _bindServer, status=$_wsConnectStatus');
      _bindServer();
    });
  }

  /// 关闭重连定时器
  void _stopRepeatConnectTimer() {
    if (_repeatConnectTimer != null) {
      _repeatConnectTimer?.cancel();
      _repeatConnectTimer = null;
      // logger.d('[WS_OPT] stop reconnect timer');
    }
  }

  /// 开启 ping 定时器
  void _startPingTimer() {
    if (MSXEnvironmentSwitchGate.blocked) return;
    _pingTimer ??= Timer.periodic(Duration(seconds: _pingInterval), (timer) {
      sendPing();
    });
  }

  /// 关闭 ping 定时器
  void _stopPingTimer() {
    if (_pingTimer != null) {
      _pingTimer?.cancel();
      _pingTimer = null;
    }
  }

  /// ping
  void sendPing() {
    _channel.add('ping');
  }
}

abstract class WebSocketListener {
  /// 组件的唯一表示名字，用于查找
  String get key;

  /// 组件支持的方法指令组，用于分发业务
  List<String> get method;

  /// 根据监听器类型，分发数据给监听者处理
  bool distributePacket(JCWebSocket service, Map<String, dynamic> data);

  /// 网络状态变更回调
  void networkDidChanged(JCWebSocket service);
}
