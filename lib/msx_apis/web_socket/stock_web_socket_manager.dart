import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';

/// 现货 public 事件
enum StockPublicEvent {
  /// 成交记录 (symbol)
  trade('trade'),

  /// k线 (symbol, interval, timezone)
  kline('kline'),

  /// 有限深度 (symbol, levels)
  depth('depth'),

  /// ticker (symbol, timezone)
  ticker('ticker'),

  /// 所有 ticker (timezone)
  tickers('tickers');

  const StockPublicEvent(this.value);

  final String value;

  static StockPublicEvent? fromString(dynamic value) => StockPublicEvent.values
      .firstOrNullWhere((element) => element.value == value);
}

class StockPublicTopic implements Topic {
  const StockPublicTopic(this.event, {this.args});

  /// 订阅的事件
  final StockPublicEvent event;

  /// 订阅参数
  final List? args;

  static StockPublicTopic? fromString(String value) {
    List<String> values = value.split('@');
    if (values.firstOrNull != null) {
      final event = StockPublicEvent.fromString(values.first);
      if (event != null) {
        if (values.length > 1 && values.lastOrNull != null) {
          final args = values.last.split(',');
          return StockPublicTopic(event, args: args);
        } else {
          return StockPublicTopic(event);
        }
      } else {
        return null;
      }
    } else {
      return null;
    }
  }

  @override
  String get key => _getKey();

  String _getKey() {
    if (args != null && args!.isNotEmpty) {
      final params = args?.map((e) => e.toString()).join(',');
      if (params != null) {
        return '${event.value}@$params';
      } else {
        return event.value;
      }
    } else {
      return event.value;
    }
  }
}

class StockPublicListener implements Listener {
  /// 成交记录
  void didReceiveTradeData(
      StockPublicWsManager manager, MSXSpotTrade data, String symbol) {}

  /// k线
  void didReceiveKlineData(StockPublicWsManager manager, MSXSpotKline data,
      String symbol, String interval, int timezone) {}

  /// 有限深度
  void onReceiveDepthData(StockPublicWsManager manager, MSXSpotDepth data,
      String symbol, int limit) {}

  /// ticker
  void didReceiveTickerData(
      StockPublicWsManager manager, MSXStocksTicker24h data, String symbol) {}

  /// 所有 ticker
  void didReceiveTickersData(
      StockPublicWsManager manager, List<MSXStocksTicker24h> list) {}

  @override
  void didReceiveResponseData(
      WebSocketManager manager, int code, String message, String? id) {}

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {}
}

class StockPublicWsManager extends WebSocketManager
    implements MSXStreamHostEventObserver {
  static final _manager = StockPublicWsManager._internal(
    hideStock: () => Global.channelConfigModel?.appConfig?.hideStock,
    createSocket: (listener) => JCWebSocket(
      () => '${MSXLineSwitchManager().stocksWssUrl}/equity/public',
      listener,
    ),
    observeHost: (observer) => MSXHostAppRepository().addObserver(observer),
  );

  factory StockPublicWsManager() {
    return _manager;
  }

  StockPublicWsManager._internal({
    required bool? Function() hideStock,
    required JCWebSocket Function(WebSocketListener) createSocket,
    required void Function(MSXStreamHostEventObserver) observeHost,
  })  : _hideStock = hideStock,
        _createSocket = createSocket,
        _observeHost = observeHost;

  @visibleForTesting
  factory StockPublicWsManager.forTesting({
    required bool? Function() hideStock,
    required JCWebSocket Function(WebSocketListener) createSocket,
    required void Function(MSXStreamHostEventObserver) observeHost,
  }) = StockPublicWsManager._internal;

  final bool? Function() _hideStock;
  final JCWebSocket Function(WebSocketListener) _createSocket;
  final void Function(MSXStreamHostEventObserver) _observeHost;
  JCWebSocket? _socket;

  bool get skipWs => _hideStock() != false;

  /// 返回频道是否已被管理器接收登记。握手与重连由 Socket 自行处理。
  @override
  bool addChannel(Topic topic, {String? listenKey, String? id}) {
    if (skipWs) return false;
    super.addChannel(topic, listenKey: listenKey, id: id);
    return true;
  }

  @override
  void addChannelParam(
    Map<String, dynamic> params,
    String channelKey, {
    bool isCache = true,
  }) {
    if (skipWs) return;
    if (_socket == null) {
      wsService = _socket = _createSocket(this);
      _observeHost(this);
    }
    super.addChannelParam(params, channelKey, isCache: isCache);
  }

  @override
  void removeChannelParam(Map<String, dynamic> params, String channelKey) {
    if (skipWs || _socket == null || !channelList.containsKey(channelKey)) return;
    super.removeChannelParam(params, channelKey);
  }

  @override
  void parseData(Map<String, dynamic> json) {
    if (json.containsKey('event')) {
      final topic = StockPublicTopic.fromString(json['event']);
      if (topic != null) {
        switch (topic.event) {
          case StockPublicEvent.trade:
            _parseTradeData(json['data'], topic.args?.first);
            break;
          case StockPublicEvent.kline:
            _parseKlineData(
              json['data'],
              topic.args?.first,
              topic.args?[1],
            );
            break;
          case StockPublicEvent.depth:
            _parseDepthData(json['data'], topic.args?.first, topic.args?.last);
            break;
          case StockPublicEvent.ticker:
            _parseTickerData(json['data'], topic.args?.first);
            break;
          case StockPublicEvent.tickers:
            _parseTickersData(json['data']);
            break;
        }
      }
    } else if (json.containsKey('code')) {
      for (var element in listeners) {
        element.didReceiveResponseData(
            this, json['code'], json['msg'], json['id']);
      }
    }
  }

  void _parseTradeData(Map<String, dynamic> data, String symbol) {
    final model = MSXSpotTrade.fromWsJson(data);
    for (var element in listeners) {
      if (element is StockPublicListener) {
        element.didReceiveTradeData(this, model, symbol);
      }
    }
  }

  void _parseKlineData(
    Map<String, dynamic> data,
    String symbol,
    String interval,
  ) {
    final model = MSXSpotKline.fromWsJson(data);
    for (var element in listeners) {
      if (element is StockPublicListener) {
        element.didReceiveKlineData(this, model, symbol, interval, 0);
      }
    }
  }

  void _parseDepthData(
      Map<String, dynamic> data, String symbol, String levels) {
    final model = MSXSpotDepth.fromWsJson(data);
    for (var element in listeners) {
      if (element is StockPublicListener) {
        element.onReceiveDepthData(this, model, symbol, levels.toInt());
      }
    }
  }

  void _parseTickerData(Map<String, dynamic> data, String symbol) {
    final model = MSXStocksTicker24h.fromJson(data);
    for (var element in listeners) {
      if (element is StockPublicListener) {
        element.didReceiveTickerData(this, model, symbol);
      }
    }
  }

  void _parseTickersData(List<dynamic> datas) {
    final list = datas.map((e) => MSXStocksTicker24h.fromJson(e)).toList();
    for (var element in listeners) {
      if (element is StockPublicListener) {
        element.didReceiveTickersData(this, list);
      }
    }
  }

  @override
  void streamHostChanged(String? host) {
    final socket = _socket;
    if (skipWs || socket == null) return;
    if (socket.isConnected()) {
      socket.rebindServer();
    } else {
      unawaited(socket.bindServer());
    }
  }
}

/// 现货 private 事件
enum StockPrivateEvent {
  /// 余额变动
  balance('balance'),

  /// 委托变动
  trigger('trigger'),

  /// 订单变动
  order('order'),

  /// 订单成交
  trade('trade');

  const StockPrivateEvent(this.value);

  final String value;

  static StockPrivateEvent? fromString(dynamic value) =>
      StockPrivateEvent.values
          .firstOrNullWhere((element) => element.value == value);
}

class StockPrivateTopic implements Topic {
  StockPrivateTopic(this.event);

  /// 订阅的事件
  final StockPrivateEvent event;

  @override
  String get key => event.value;

  static StockPrivateTopic? fromString(String value) {
    final event = StockPrivateEvent.fromString(value);
    if (event != null) {
      return StockPrivateTopic(event);
    } else {
      return null;
    }
  }
}

// todo: zoe
class StockPrivateListener implements Listener {
  /// 余额变动
  void didReceiveBalanceChange(
      StockPrivateWsManager manager, MSXSpotBalance balance) {}

  /// 委托变动
  void didReceiveTriggerChange(StockPrivateWsManager manager, String symbol,
      String triggerId, String state) {}

  /// 订单变动
  void didReceiveOrderChange(
      StockPrivateWsManager manager, MSXSpotOrderInfo order) {}

  /// 订单成交
  void didReceiveTradeChange(StockPrivateWsManager manager, String symbol,
      String tradeId, String orderId) {}

  @override
  void didReceiveResponseData(
      WebSocketManager manager, int code, String message, String? id) {}

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {}
}

class StockPrivateWsManager extends WebSocketManager
    implements MSXStreamHostEventObserver {
  static final StockPrivateWsManager _manager =
      StockPrivateWsManager._internal();

  factory StockPrivateWsManager() {
    return _manager;
  }

  StockPrivateWsManager._internal() {
    MSXHostAppRepository().addObserver(this);
    wsService = JCWebSocket(() {
      return '${MSXLineSwitchManager().stocksWssUrl}/equity/private';
    }, this);
  }

  @override
  void parseData(Map<String, dynamic> json) {
    if (json.containsKey('event')) {
      final topic = StockPrivateTopic.fromString(json['event']);
      if (topic != null) {
        switch (topic.event) {
          case StockPrivateEvent.balance:
            final balance = MSXSpotBalance.fromJson(json['data']);
            for (var element in listeners) {
              if (element is StockPrivateListener) {
                element.didReceiveBalanceChange(this, balance);
              }
            }
            break;
          case StockPrivateEvent.trigger:
            final data = json['data'];
            for (var element in listeners) {
              if (element is StockPrivateListener) {
                element.didReceiveTriggerChange(
                    this, data['s'], data['i'], data['st']);
              }
            }
            break;
          case StockPrivateEvent.order:
            final data = json['data'];
            for (var element in listeners) {
              if (element is StockPrivateListener) {
                element.didReceiveOrderChange(
                    this, MSXSpotOrderInfo.fromWsJson(data));
              }
            }
            break;
          case StockPrivateEvent.trade:
            final data = json['data'];
            for (var element in listeners) {
              if (element is StockPrivateListener) {
                element.didReceiveTradeChange(
                    this, data['s'], data['i'], data['oi']);
              }
            }
            break;
        }
      }
    } else if (json.containsKey('code')) {
      for (var element in listeners) {
        element.didReceiveResponseData(
            this, json['code'], json['msg'], json['id']);
      }
    }
  }

  @override
  void streamHostChanged(String? host) {
    wsService.rebindServer();
  }
}
