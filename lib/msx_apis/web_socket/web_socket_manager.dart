import 'dart:convert' as convert;

import 'package:flutter/material.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_apis/web_socket/p2p_chat_socket_manager.dart';

abstract class Listener {
  /// 响应报文, [code] 为结果的状态值，`1=成功`、`0=失败`、`2=listenKey无效`；
  /// [message] 为错误信息；[id] 为请求的标识id
  void didReceiveResponseData(
      WebSocketManager manager, int code, String message, String? id) {}

  /// 连接状态变更
  void networkDidChanged(WebSocketManager manager, bool isConnected) {}
}

abstract class Topic {
  String get key;
}

abstract class WebSocketManager implements WebSocketListener {
  late JCWebSocket wsService;

  /// 订阅的频道
  Map<String, List<dynamic>> channelList = {};

  /// 监听者
  List<Listener> listeners = [];

  /// 添加监听者
  void addListener(Listener listener) {
    for (var element in listeners) {
      if (listener == element) {
        return;
      }
    }
    listeners.add(listener);
  }

  /// 移除监听者
  void removeListener(Listener listener) {
    for (var i = listeners.length - 1; i >= 0; i--) {
      var element = listeners[i];
      if (element == listener) {
        listeners.removeAt(i);
      }
    }
  }

  /// 订阅otc聊天登录和发送消息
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
    addChannelParam(methodData, method.value,isCache: false);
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

  void addChannelParam(Map<String, dynamic> params, String channelKey,{bool isCache = true}) {
    String data = convert.jsonEncode(params);
    if (isCache) {
      List? config = channelList[channelKey];
      final int prev = config != null ? (config.first as int) : 0;
      final int next = prev + 1;
      channelList[channelKey] = [next, data];
      if (next == 1) {
        wsService.request(data);
      } else {
      }
      return;
    }
    // 非缓存（一次性）场景：直接发送
    wsService.request(data);
  }

  /// 取消订阅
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

  void removeChannelParam(Map<String, dynamic> params, String channelKey) {
    String data = convert.jsonEncode(params);
    List? config = channelList[channelKey];
    if (config != null) {
      int next = (config.first as int) - 1;
      if (next > 0) {
        channelList[channelKey] = [next, data];
      } else {
        channelList.removeWhere((key, value) => key == channelKey);
        wsService.request(data);
      }
    } else {
      channelList.removeWhere((key, value) => key == channelKey);
      wsService.request(data);
    }
  }

  /// 解析数据
  void parseData(Map<String, dynamic> json) {}

  // MARK: - WebSocketListener

  @override
  String get key => runtimeType.toString();

  @override
  List<String> get method => [];

  @override
  bool distributePacket(JCWebSocket service, Map<String, dynamic> data) {
    parseData(data);
    return true;
  }

  @override
  void networkDidChanged(JCWebSocket service) {
    if (service.isConnected()) {
      for (var element in channelList.values) {
        service.request(element[1].toString());
      }
    }
    for (var listener in listeners) {
      listener.networkDidChanged(this, service.isConnected());
    }
  }
}
