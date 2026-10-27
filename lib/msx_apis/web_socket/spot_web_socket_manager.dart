import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_k_line/msx_model/msx_margin_model.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_model/msx_event_trade_model.dart';

/// 现货 public 事件
enum SpotPublicEvent {
  /// 成交记录 (symbol)
  trade('trade'),

  /// k线 (symbol, interval, timezone)
  kline('kline'),

  /// 有限深度 (symbol, levels)
  depth('depth'),

  /// 增量深度 (symbol)
  depthUpdate('depth_update'),

  /// ticker (symbol, timezone)
  ticker('ticker'),

  /// 所有 ticker (timezone)
  tickers('tickers'),

  /// 净值
  netAsset('netAsset');

  const SpotPublicEvent(this.value);

  final String value;

  static SpotPublicEvent? fromString(dynamic value) => SpotPublicEvent.values
      .firstOrNullWhere((element) => element.value == value);
}

class SpotPublicTopic implements Topic {
  SpotPublicTopic(this.event, {this.args});

  /// 订阅的事件
  final SpotPublicEvent event;

  /// 订阅参数
  final List? args;

  static SpotPublicTopic? fromString(String value) {
    List<String> values = value.split('@');
    if (values.firstOrNull != null) {
      final event = SpotPublicEvent.fromString(values.first);
      if (event != null) {
        if (values.length > 1 && values.lastOrNull != null) {
          final args = values.last.split(',');
          return SpotPublicTopic(event, args: args);
        } else {
          return SpotPublicTopic(event);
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

class SpotPublicListener implements Listener {
  /// 成交记录
  void didReceiveTradeData(
      SpotPublicWsManager manager, MSXSpotTrade data, String symbol) {}

  /// k线
  void didReceiveKlineData(SpotPublicWsManager manager, MSXSpotKline data,
      String symbol, String interval, int timezone) {}

  /// 有限深度
  void didReceiveDepthData(SpotPublicWsManager manager, MSXSpotDepth data,
      String symbol, int levels) {}

  /// 增量深度
  void didReceiveDepthUpdateData(
      SpotPublicWsManager manager, MSXSpotDepth data, String symbol) {}

  /// ticker
  void didReceiveTickerData(
      SpotPublicWsManager manager, MSXSpotTicker24h data, String symbol) {}

  /// 所有 ticker。不带范围时只包含币币。
  void didReceiveTickersData(
      SpotPublicWsManager manager, List<MSXSpotTicker24h> list) {}

  /// 带范围的全量 ticker，例如 `tickers@rwa` 的 scope 是 `rwa`。
  void didReceiveScopedTickersData(SpotPublicWsManager manager,
      List<MSXSpotTicker24h> list, String scope) {}

  /// 净值
  void didReceiveNetAssetData(
      SpotPublicWsManager manager, MSXEtfNetAsset data, String symbol) {}

  @override
  void didReceiveResponseData(
      WebSocketManager manager, int code, String message, String? id) {}

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {}
}

class SpotPublicWsManager extends WebSocketManager
    implements MSXStreamHostEventObserver {
  static final SpotPublicWsManager _manager = SpotPublicWsManager._internal();

  factory SpotPublicWsManager() {
    return _manager;
  }

  SpotPublicWsManager._internal() {
    MSXHostAppRepository().addObserver(this);
    wsService = JCWebSocket(() {
      return '${MSXLineSwitchManager().spotWssUrl}/public';
    }, this);
  }

  @override
  void parseData(Map<String, dynamic> json) {
    if (json.containsKey('event')) {
      final topic = SpotPublicTopic.fromString(json['event']);
      if (topic != null) {
        switch (topic.event) {
          case SpotPublicEvent.trade:
            _parseTradeData(json['data'], topic.args?.first);
            break;
          case SpotPublicEvent.kline:
            _parseKlineData(json['data'], topic.args?.first, topic.args?[1],
                int.tryParse(topic.args?[2]) ?? 0);
            break;
          case SpotPublicEvent.depth:
            _parseDepthData(json['data'], topic.args?.first, topic.args?.last);
            break;
          case SpotPublicEvent.depthUpdate:
            _parseDepthUpdateData(json['data'], topic.args?.first);
            break;
          case SpotPublicEvent.ticker:
            _parseTickerData(json['data'], topic.args?.first);
            break;
          case SpotPublicEvent.tickers:
            // `tickers` 与 `tickers@rwa` 事件名不同，范围留在订阅参数里。
            _parseTickersData(json['data'], scope: topic.args?.first?.toString());
            break;
          case SpotPublicEvent.netAsset:
            _parseNetAssetData(json['data'], topic.args?.first);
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
      if (element is SpotPublicListener) {
        element.didReceiveTradeData(this, model, symbol);
      }
    }
  }

  void _parseKlineData(
      Map<String, dynamic> data, String symbol, String interval, int timezone) {
    final model = MSXSpotKline.fromWsJson(data);
    for (var element in listeners) {
      if (element is SpotPublicListener) {
        element.didReceiveKlineData(this, model, symbol, interval, timezone);
      }
    }
  }

  void _parseDepthData(
      Map<String, dynamic> data, String symbol, String levels) {
    final model = MSXSpotDepth.fromWsJson(data);
    for (var element in listeners) {
      if (element is SpotPublicListener) {
        element.didReceiveDepthData(this, model, symbol, levels.toInt());
      }
    }
  }

  void _parseDepthUpdateData(Map<String, dynamic> data, String symbol) {
    final model = MSXSpotDepth.fromWsJson(data);
    for (var element in listeners) {
      if (element is SpotPublicListener) {
        element.didReceiveDepthUpdateData(this, model, symbol);
      }
    }
  }

  void _parseTickerData(Map<String, dynamic> data, String symbol) {
    final model = MSXSpotTicker24h.fromJson(data);
    for (var element in listeners) {
      if (element is SpotPublicListener) {
        element.didReceiveTickerData(this, model, symbol);
      }
    }
  }

  void _parseTickersData(List<dynamic> datas, {String? scope}) {
    final list = datas.map((e) => MSXSpotTicker24h.fromJson(e)).toList();
    final eventScope = scope?.trim();
    for (var element in listeners) {
      if (element is! SpotPublicListener) {
        continue;
      }
      // 币币监听只收不带范围的推送，RWA 监听只收自己订阅的范围。
      if (eventScope == null || eventScope.isEmpty) {
        element.didReceiveTickersData(this, list);
      } else {
        element.didReceiveScopedTickersData(this, list, eventScope);
      }
    }
  }

  void _parseNetAssetData(Map<String, dynamic> data, String symbol) {
    final model = MSXEtfNetAsset.fromJson(data);
    for (var element in listeners) {
      if (element is SpotPublicListener) {
        element.didReceiveNetAssetData(this, model, symbol);
      }
    }
  }

  @override
  void streamHostChanged(String? host) {
    wsService.rebindServer();
  }
}

/// 现货 private 事件
enum SpotPrivateEvent {
  /// 余额变动
  balance('balance'),

  /// 委托变动
  trigger('trigger'),

  /// 订单变动
  order('order'),

  /// 订单成交
  trade('trade'),

  /// 杠杆资产
  lever('lever_balance'),

  /// 带单变动
  leaderOrder('leader_order'),

  /// 跟单变动
  followerOrder('follower_order'),

  ///止盈止损，跟踪委托
  entrustOrder('entrust_order'),

  /// 事件合约
  fundEvent('fund_event_contract_out');

  const SpotPrivateEvent(this.value);

  final String value;

  static SpotPrivateEvent? fromString(dynamic value) => SpotPrivateEvent.values
      .firstOrNullWhere((element) => element.value == value);
}

class SpotPrivateTopic implements Topic {
  SpotPrivateTopic(this.event);

  /// 订阅的事件
  final SpotPrivateEvent event;

  @override
  String get key => event.value;

  static SpotPrivateTopic? fromString(String value) {
    final event = SpotPrivateEvent.fromString(value);
    if (event != null) {
      return SpotPrivateTopic(event);
    } else {
      return null;
    }
  }
}

class SpotPrivateListener implements Listener {
  /// 余额变动
  void didReceiveBalanceChange(
      SpotPrivateWsManager manager, MSXSpotBalance balance) {}

  /// 委托变动
  void didReceiveTriggerChange(SpotPrivateWsManager manager, String symbol,
      String triggerId, String state) {}

  /// 订单变动
  void didReceiveOrderChange(
      SpotPrivateWsManager manager, MSXSpotOrderInfo order) {}

  /// 跟单订单变动
  void didReceiveCopyTradeOrderChange(SpotPrivateWsManager manager,
      MSXCopyTradeStatus direction, MSXSpotCopyTradeOrder order) {}

  /// 订单成交
  void didReceiveTradeChange(SpotPrivateWsManager manager, String symbol,
      String tradeId, String orderId) {}

  void didReceiveEventOrderChange(
      SpotPrivateWsManager manager, MSXEventTradeOrderData order) {}

  @override
  void didReceiveResponseData(
      WebSocketManager manager, int code, String message, String? id) {}

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {}
}

class SpotPrivateWsManager extends WebSocketManager
    implements MSXStreamHostEventObserver {
  static final SpotPrivateWsManager _manager = SpotPrivateWsManager._internal();

  factory SpotPrivateWsManager() {
    return _manager;
  }

  SpotPrivateWsManager._internal() {
    MSXHostAppRepository().addObserver(this);
    wsService = JCWebSocket(() {
      return '${MSXLineSwitchManager().spotWssUrl}/private';
    }, this);
  }

  @override
  void parseData(Map<String, dynamic> json) {
    if (json.containsKey('event')) {
      final topic = SpotPrivateTopic.fromString(json['event']);
      if (topic != null) {
        switch (topic.event) {
          case SpotPrivateEvent.balance:
            final balance = MSXSpotBalance.fromJson(json['data']);
            for (var element in listeners) {
              if (element is SpotPrivateListener) {
                element.didReceiveBalanceChange(this, balance);
              }
            }
            break;
          case SpotPrivateEvent.trigger:
            final data = json['data'];
            for (var element in listeners) {
              if (element is SpotPrivateListener) {
                element.didReceiveTriggerChange(
                    this, data['s'], data['i'], data['st']);
              }
            }
            break;
          case SpotPrivateEvent.order:
          case SpotPrivateEvent.entrustOrder:
            final data = json['data'];
            for (var element in listeners) {
              if (element is SpotPrivateListener) {
                element.didReceiveOrderChange(
                    this, MSXSpotOrderInfo.fromWsJson(data));
              }
            }
            break;
          case SpotPrivateEvent.trade:
            final data = json['data'];
            for (var element in listeners) {
              if (element is SpotPrivateListener) {
                element.didReceiveTradeChange(
                    this, data['s'], data['i'], data['oi']);
              }
            }
            break;
          case SpotPrivateEvent.leaderOrder:
            final data = json['data'];
            for (var element in listeners) {
              if (element is SpotPrivateListener) {
                element.didReceiveCopyTradeOrderChange(
                    this,
                    MSXCopyTradeStatus.leader,
                    MSXSpotCopyTradeOrder.fromJson(data));
              }
            }
            break;
          case SpotPrivateEvent.followerOrder:
            final data = json['data'];
            for (var element in listeners) {
              if (element is SpotPrivateListener) {
                element.didReceiveCopyTradeOrderChange(
                    this,
                    MSXCopyTradeStatus.follower,
                    MSXSpotCopyTradeOrder.fromJson(data));
              }
            }
            break;
          case SpotPrivateEvent.fundEvent:
            final data = json['data'];
            for (var element in listeners) {
              if (element is SpotPrivateListener) {
                element.didReceiveEventOrderChange(
                    this, MSXEventTradeOrderData.fromWsJson(data));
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

class SpotMarginListener implements Listener {
  /// 风险率
  void didReceiveLiquidationRate(
      SpotMarginWsManager manager, MSXMarginBalance balance) {}

  @override
  void didReceiveResponseData(
      WebSocketManager manager, int code, String message, String? id) {}

  @override
  void networkDidChanged(WebSocketManager manager, bool isConnected) {}
}

class SpotMarginWsManager extends WebSocketManager
    implements MSXStreamHostEventObserver {
  static final SpotMarginWsManager _manager = SpotMarginWsManager._internal();

  factory SpotMarginWsManager() {
    return _manager;
  }

  SpotMarginWsManager._internal() {
    MSXHostAppRepository().addObserver(this);
    wsService = JCWebSocket(() {
      return '${MSXLineSwitchManager().spotWssUrl}/private';
    }, this);
  }

  /// 爆仓率
  void addMarginChannel(String userKey, String marketName) {
    final method = {
      "method": "subscribe",
      "params": ["lever"],
      "listenKey": userKey
    };

    addChannelParam(method, 'lever');
  }

  void removeMarginChannel(String userKey, String marketName) {
    final method = {
      'method': 'unsubscribe',
      "params": ["lever"],
      "listenKey": userKey
    };
    removeChannelParam(method, 'lever');
  }

  @override
  void parseData(Map<String, dynamic> json) {
    final data = json['data'];
    final topic = SpotPrivateTopic.fromString(json['event']);
    if (data != null && topic != null && topic.event.value == "lever_balance") {
      final balance = MSXMarginBalance.fromJson(data);
      for (var element in listeners) {
        if (element is SpotMarginListener) {
          element.didReceiveLiquidationRate(this, balance);
        }
      }
    }
  }

  @override
  void streamHostChanged(String? host) {
    wsService.rebindServer();
  }
}
