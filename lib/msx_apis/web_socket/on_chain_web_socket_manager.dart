import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_model/msx_latest_trade_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:uuid/uuid.dart';

import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';

/// onChain public 事件
enum OnChainPublicEvent {
  /// 成交记录 (symbol)
  latest('latest'),

  /// k线 (symbol, interval)
  kline('kline'),

  /// 有限深度 (symbol, levels)
  depth('depth'),

  /// 增量深度 (symbol)
  depthUpdate('depth_update'),

  /// ticker (symbol)
  ticker('ticker'),

  /// 所有 market
  market('market');

  const OnChainPublicEvent(this.value);

  final String value;

  static OnChainPublicEvent? fromString(dynamic value) =>
      OnChainPublicEvent.values.firstOrNullWhere((element) => element.value == value);
}

class OnChainPublicTopic implements Topic {
  OnChainPublicTopic(this.event, {this.args});

  /// 订阅的事件
  final OnChainPublicEvent event;

  /// 订阅参数
  final List? args;

  static OnChainPublicTopic? fromString(String value) {
    List<String> values = value.split('@');
    if (values.firstOrNull != null) {
      final event = OnChainPublicEvent.fromString(values.first);
      if (event != null) {
        if (values.length > 1 && values.lastOrNull != null) {
          final args = values.last.split(',');
          return OnChainPublicTopic(event, args: args);
        } else {
          return OnChainPublicTopic(event);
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

// class OnChainPublicListener implements Listener {
//   /// 成交记录
//   void didReceiveLatestTradeData(OnChainPublicWsManager manager, MSXLatestTradeModel data, String address) {}
//
//   /// k线
//   void didReceiveKlineData(OnChainPublicWsManager manager, MSXSpotKline data,
//       String address, String interval, int timezone) {}
//
//   /// 有限深度
//   void didReceiveDepthData(OnChainPublicWsManager manager, MSXSpotDepth data, String address, int levels) {}
//
//   /// 增量深度
//   void didReceiveDepthUpdateData(OnChainPublicWsManager manager, MSXSpotDepth data, String address) {}
//
//   /// ticker
//   void didReceiveTickerData(
//       OnChainPublicWsManager manager, MSXOnChainTickerModel data, String address) {}
//
//   /// 所有 ticker
//   void didReceiveTickersData(
//       OnChainPublicWsManager manager, List<MSXOnChainTickerModel> list) {}
//
//   /// 行情数据回调
//   void didReceiveMarketData(
//       OnChainPublicWsManager manager, MSXOnChainTickerModel data) {}
//
//   @override
//   void didReceiveResponseData(WebSocketManager manager, int code, String message, String? id) {}
//
//   @override
//   void networkDidChanged(WebSocketManager manager, bool isConnected) {
//     MSXOnChainTracker.trackUserWebSocketEvent(topic: 'OnChain WS连接状态：$isConnected');
//   }
// }

// class OnChainPublicWsManager extends WebSocketManager implements MSXStreamHostEventObserver {
//   static final OnChainPublicWsManager _manager = OnChainPublicWsManager._internal();
//
//   factory OnChainPublicWsManager() {
//     return _manager;
//   }
//
//   OnChainPublicWsManager._internal() {
//     MSXHostAppRepository().addObserver(this);
//
//     var id = Uuid().v4();
//     wsService = JCWebSocket(() {
//       return '${MSXLineSwitchManager().onChainWssUrl}/cedefi/public/api/ex/market/ws?id=${id}';
//     }, this);
//   }
//
//   @override
//   void parseData(Map<String, dynamic> json) {
//     if (json.containsKey('event')) {
//       final topic = OnChainPublicTopic.fromString(json['event']);
//
//       if (topic != null) {
//         switch (topic.event) {
//           case OnChainPublicEvent.latest:
//             _parseLatestTradeData(json['data'], topic.args?.first);
//             break;
//           case OnChainPublicEvent.kline:
//             _parseKlineData(json['data'], topic.args?.first, topic.args?[1], int.tryParse(topic.args?[2]) ?? 0);
//             break;
//           case OnChainPublicEvent.depth:
//             _parseDepthData(json['data'], topic.args?.first, topic.args?.last);
//             break;
//           case OnChainPublicEvent.depthUpdate:
//             _parseDepthUpdateData(json['data'], topic.args?.first);
//             break;
//           case OnChainPublicEvent.ticker:
//             _parseTickerData(json['data'], topic.args?.first);
//             break;
//           case OnChainPublicEvent.market:
//             _parseMarketData(json['data']);
//             break;
//         }
//       }
//     } else if (json.containsKey('code')) {
//       for (var element in listeners) {
//         element.didReceiveResponseData(this, json['code'], json['msg'], json['id']);
//       }
//     }
//   }
//
//   void _parseLatestTradeData(Map<String, dynamic> data, String symbol) {
//     final model = MSXLatestTradeModel.fromJson(data);
//     for (var element in listeners) {
//       if (element is OnChainPublicListener) {
//         element.didReceiveLatestTradeData(this, model, symbol);
//       }
//     }
//   }
//
//   void _parseKlineData(
//       Map<String, dynamic> data, String symbol, String interval, int timezone) {
//     final model = MSXSpotKline.fromWsJson(data);
//     for (var element in listeners) {
//       if (element is OnChainPublicListener) {
//         element.didReceiveKlineData(this, model, symbol, interval, timezone);
//       }
//     }
//   }
//
//   void _parseDepthData(Map<String, dynamic> data, String symbol, String levels) {
//     final model = MSXSpotDepth.fromWsJson(data);
//     for (var element in listeners) {
//       if (element is OnChainPublicListener) {
//         element.didReceiveDepthData(this, model, symbol, levels.toInt());
//       }
//     }
//   }
//
//   void _parseDepthUpdateData(Map<String, dynamic> data, String symbol) {
//     final model = MSXSpotDepth.fromWsJson(data);
//     for (var element in listeners) {
//       if (element is OnChainPublicListener) {
//         element.didReceiveDepthUpdateData(this, model, symbol);
//       }
//     }
//   }
//
//   void _parseTickerData(Map<String, dynamic> data, String symbol) {
//     final model = MSXOnChainTickerModel.fromJson(data);
//     for (var element in listeners) {
//       if (element is OnChainPublicListener) {
//         element.didReceiveTickerData(this, model, symbol);
//       }
//     }
//   }
//
//   void _parseMarketData(Map<String, dynamic> data) {
//     final model = MSXOnChainTickerModel.fromJson(data);
//     for (var element in listeners) {
//       if (element is OnChainPublicListener) {
//         element.didReceiveMarketData(this, model);
//       }
//     }
//   }
//
//   @override
//   void streamHostChanged(String? host) {
//     wsService.rebindServer();
//   }
// }

/// 现货 private 事件
enum OnChainPrivateEvent {
  /// 余额变动
  balance('balance'),

  /// 委托变动
  trigger('trigger'),

  /// 订单变动
  order('order'),

  /// 订单成交
  trade('trade');

  const OnChainPrivateEvent(this.value);

  final String value;

  static OnChainPrivateEvent? fromString(dynamic value) =>
      OnChainPrivateEvent.values.firstOrNullWhere((element) => element.value == value);
}

class OnChainPrivateTopic implements Topic {
  OnChainPrivateTopic(this.event);

  /// 订阅的事件
  final OnChainPrivateEvent event;

  @override
  String get key => event.value;

  static OnChainPrivateTopic? fromString(String value) {
    final event = OnChainPrivateEvent.fromString(value);
    if (event != null) {
      return OnChainPrivateTopic(event);
    } else {
      return null;
    }
  }
}

// class OnChainPrivateListener implements Listener {
//   /// 余额变动
//   void didReceiveBalanceChange(OnChainPrivateWsManager manager, MSXSpotBalance balance) {}
//
//   /// 委托变动
//   void didReceiveTriggerChange(OnChainPrivateWsManager manager, String symbol, String triggerId, String state) {}
//
//   /// 订单变动
//   void didReceiveOrderChange(OnChainPrivateWsManager manager, MSXSpotOrderInfo order) {}
//
//   /// 跟单订单变动
//   void didReceiveCopyTradeOrderChange(
//       OnChainPrivateWsManager manager, MSXCopyTradeStatus direction, MSXSpotCopyTradeOrder order) {}
//
//   /// 订单成交
//   void didReceiveTradeChange(OnChainPrivateWsManager manager, String symbol, String tradeId, String orderId) {}
//
//   @override
//   void didReceiveResponseData(WebSocketManager manager, int code, String message, String? id) {}
//
//   @override
//   void networkDidChanged(WebSocketManager manager, bool isConnected) {}
// }

// class OnChainPrivateWsManager extends WebSocketManager implements MSXStreamHostEventObserver {
//   static final OnChainPrivateWsManager _manager = OnChainPrivateWsManager._internal();
//
//   factory OnChainPrivateWsManager() {
//     return _manager;
//   }
//
//   OnChainPrivateWsManager._internal() {
//     MSXHostAppRepository().addObserver(this);
//     // wsService = JCWebSocket(() {
//     //   return '${LineSwitchManager().spotWssUrl}/private';
//     // }, this);
//     var id = Uuid().v4();
//     wsService = JCWebSocket(() {
//       //TODO onchain还没有启用private ws
//       return '${MSXLineSwitchManager().onChainWssUrl}/cedefi/private/api/ex/ws?id=${id}';
//     }, this);
//   }
//
//   @override
//   void parseData(Map<String, dynamic> json) {
//     if (json.containsKey('event')) {
//       final topic = OnChainPrivateTopic.fromString(json['event']);
//       if (topic != null) {
//         switch (topic.event) {
//           case OnChainPrivateEvent.balance:
//             final balance = MSXSpotBalance.fromJson(json['data']);
//             for (var element in listeners) {
//               if (element is OnChainPrivateListener) {
//                 element.didReceiveBalanceChange(this, balance);
//               }
//             }
//             break;
//           case OnChainPrivateEvent.trigger:
//             final data = json['data'];
//             for (var element in listeners) {
//               if (element is OnChainPrivateListener) {
//                 element.didReceiveTriggerChange(this, data['s'], data['i'], data['st']);
//               }
//             }
//             break;
//           case OnChainPrivateEvent.order:
//             final data = json['data'];
//             for (var element in listeners) {
//               if (element is OnChainPrivateListener) {
//                 element.didReceiveOrderChange(this, MSXSpotOrderInfo.fromWsJson(data));
//               }
//             }
//             break;
//           case OnChainPrivateEvent.trade:
//             final data = json['data'];
//             for (var element in listeners) {
//               if (element is OnChainPrivateListener) {
//                 element.didReceiveTradeChange(this, data['s'], data['i'], data['oi']);
//               }
//             }
//             break;
//         }
//       }
//     } else if (json.containsKey('code')) {
//       for (var element in listeners) {
//         element.didReceiveResponseData(this, json['code'], json['msg'], json['id']);
//       }
//     }
//   }
//
//   @override
//   void streamHostChanged(String? host) {
//     wsService.rebindServer();
//   }
// }
