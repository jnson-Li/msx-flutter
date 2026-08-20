import 'dart:convert' as convert;

import 'package:flutter/material.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket_v2.dart';
import 'package:msx/msx_common/msx_app_lifecycle_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_apis/web_socket/p2p_chat_socket_manager.dart';

/// V2 版本的 WebSocket 管理器基类
/// 
abstract class WebSocketManagerV2 implements WebSocketListenerV2 {
  late JCWebSocketV2 wsService;

  /// 订阅的频道
  /// key: 频道标识, value: [引用计数, 订阅数据]
  Map<String, List<dynamic>> channelList = {};

  /// 监听者列表
  List<ListenerV2> listeners = [];

  /// 是否已初始化生命周期监听
  bool _isLifecycleListenerInitialized = false;

  /// 初始化应用生命周期监听
  /// 子类应在创建 wsService 后调用此方法
  void initLifecycleListener() {
    if (_isLifecycleListenerInitialized) {
      return;
    }

    MSXAppLifecycleManager().addLifecycleStateListener(_onAppLifecycleStateChanged);
    _isLifecycleListenerInitialized = true;
  }

  /// 移除应用生命周期监听
  void removeLifecycleListener() {
    if (!_isLifecycleListenerInitialized) {
      return;
    }

    MSXAppLifecycleManager().removeLifecycleStateListener(_onAppLifecycleStateChanged);
    _isLifecycleListenerInitialized = false;
  }

  /// 处理应用生命周期状态变化
  void _onAppLifecycleStateChanged(AppLifecycleState state) {
    final isInBackground = state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    
    wsService.onAppLifecycleChanged(isInBackground);
  }

  /// 添加监听者
  void addListener(ListenerV2 listener) {
    // 防止重复添加
    for (var element in listeners) {
      if (listener == element) {
        return;
      }
    }
    listeners.add(listener);
  }

  /// 移除监听者
  void removeListener(ListenerV2 listener) {
    final beforeCount = listeners.length;
    for (var i = listeners.length - 1; i >= 0; i--) {
      var element = listeners[i];
      if (element == listener) {
        listeners.removeAt(i);
      }
    }
    if (listeners.length < beforeCount) {
    }
  }

  /// 订阅 OTC 聊天登录和发送消息
  void addOtcChat(
    P2pPrivateEvent method, {
    String? orderId,
    String? message,
    P2pMessageType? type,
  }) {
    Map<String, dynamic> methodData = {
      'method': method.value,
      'listenKey': MSXUserInfoManager().getUserInfo()?.token
    };
    if (orderId != null) {
      methodData['params'] =
          {"businessType":"OTC","extra":"{'orderId':'$orderId'}","message":"$message","type":"${type?.value}"};
    }
    addChannelParam(methodData, method.value, isCache: false);
  }

  /// 订阅频道
  void addChannel(Topic topic, {String? listenKey, String? id}) {
    Map<String, dynamic> methodData = {
      'method': 'subscribe',
      'params': [topic.key],
    };
    if (listenKey != null) {
      methodData['listenKey'] = listenKey;
    }
    if (id != null) {
      methodData['id'] = id;
    }
    addChannelParam(methodData, topic.key);
  }

  /// 批量订阅频道
  void addChannels(List<Topic> topics, {String? listenKey, String? id}) {
    final params = topics.map((e) => e.key).toList();
    Map<String, dynamic> methodData = {
      'method': 'subscribe',
      'params': params,
    };
    if (listenKey != null) {
      methodData['listenKey'] = listenKey;
    }
    if (id != null) {
      methodData['id'] = id;
    }
    addChannelParam(methodData, params.join(','));
  }

  /// 添加频道参数（带引用计数）
  void addChannelParam(Map<String, dynamic> params, String channelKey, {bool isCache = true}) {
    String data = convert.jsonEncode(params);
    
    if (isCache) {
      // 使用引用计数管理频道订阅
      List? config = channelList[channelKey];
      final int prev = config != null ? (config.first as int) : 0;
      final int next = prev + 1;
      channelList[channelKey] = [next, data];
      
      if (next == 1) {
        // 引用计数从 0 -> 1，发送订阅请求
        wsService.sendMessage(data);
      } else {
        // 引用计数增加，但不重复发送
      }
      return;
    }
    
    // 非缓存（一次性）场景：直接发送，不记录引用计数
    wsService.sendMessage(data);
  }

  /// 取消订阅频道
  void removeChannel(Topic topic, {String? listenKey, String? id}) {
    Map<String, dynamic> methodData = {
      'method': 'unsubscribe',
      'params': [topic.key],
    };
    if (listenKey != null) {
      methodData['listenKey'] = listenKey;
    }
    if (id != null) {
      methodData['id'] = id;
    }
    removeChannelParam(methodData, topic.key);
  }

  /// 批量取消订阅频道
  void removeChannels(List<Topic> topics, {String? listenKey, String? id}) {
    final params = topics.map((e) => e.key).toList();
    Map<String, dynamic> methodData = {
      'method': 'unsubscribe',
      'params': params,
    };
    if (listenKey != null) {
      methodData['listenKey'] = listenKey;
    }
    if (id != null) {
      methodData['id'] = id;
    }
    removeChannelParam(methodData, params.join(','));
  }

  /// 移除频道参数（带引用计数）
  void removeChannelParam(Map<String, dynamic> params, String channelKey) {
    String data = convert.jsonEncode(params);
    List? config = channelList[channelKey];
    
    if (config != null) {
      final int next = (config.first as int) - 1;
      if (next > 0) {
        // 引用计数减少，但仍有其他地方在使用，保持原订阅报文
        channelList[channelKey] = [next, config[1]];
      } else {
        // 引用计数归零，发送取消订阅请求
        channelList.removeWhere((key, value) => key == channelKey);
        wsService.sendMessage(data);
      }
    } else {
      // 没有缓存记录，直接发送取消订阅
      channelList.removeWhere((key, value) => key == channelKey);
      wsService.sendMessage(data);
    }
  }

  /// 解析数据（子类实现具体业务逻辑）
  void parseData(Map<String, dynamic> json) {}

  // MARK: - WebSocketListenerV2 实现

  @override
  String get key => runtimeType.toString();

  @override
  List<String> get method => [];

  @override
  bool distributePacket(JCWebSocketV2 service, Map<String, dynamic> data) {
    parseData(data);
    return true;
  }

  @override
  void connectionDidChanged(JCWebSocketV2 service) {
    final isConnected = service.isConnected();
    
    // 先通知所有监听者连接状态变化，让它们有机会重新添加监听器
    for (var listener in listeners) {
      listener.connectionDidChanged(this, isConnected);
    }
    
    // 然后重新订阅所有频道，确保监听器已经添加
    if (isConnected) {
      // 延迟一小段时间，确保监听器已经添加
      Future.delayed(const Duration(milliseconds: 100), () {
        if (service.isConnected()) {
          for (var element in channelList.values) {
            service.sendMessage(element[1].toString());
          }
        }
      });
    } else {
      logger.e('[WS_V2_MGR] 连接已断开');
    }
  }

  @override
  void onConnectionError(JCWebSocketV2 service, dynamic error) {
    // 默认实现：打印错误日志
    logger.e('[WS_V2_MGR] 连接错误: $error');
  }
}

/// V2 版本的监听者接口
abstract class ListenerV2 {
  /// 响应报文
  /// [code] 为结果的状态值：`1=成功`、`0=失败`、`2=listenKey无效`
  /// [message] 为错误信息
  /// [id] 为请求的标识id
  void didReceiveResponseData(
      WebSocketManagerV2 manager, int code, String message, String? id) {}

  /// WebSocket 连接状态变更回调
  void connectionDidChanged(WebSocketManagerV2 manager, bool isConnected) {}
}

/// Topic 接口（与 V1 兼容）
abstract class Topic {
  String get key;
}
