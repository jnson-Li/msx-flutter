import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_balance_diagnostics.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_apis/web_socket/jc_web_socket_v2.dart';
import 'package:msx/msx_apis/web_socket/web_socket_manager_v2.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';

import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_leader_order_model.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_tracker/msx_ws_diagnostic_log.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';

/// 合约事件
enum FuturesEvent {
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

  /// 指数价格 (symbol)
  indexPrice('index_price'),

  /// 标记价格 (symbol)
  markPrice('mark_price'),

  /// 资金费率 (symbol)
  fundRate('fund_rate'),

  rwaMarketState('rwa_market_state');

  const FuturesEvent(this.value);

  final String value;

  static FuturesEvent? fromString(dynamic value) =>
      FuturesEvent.values.firstOrNullWhere((element) => element.value == value);
}

/// 合约用户事件
enum FuturesUserEvent {
  /// 余额变更
  userBalance('balance'),

  /// 跟单余额变更
  userFollowerBalance('follower_balance'),

  /// 仓位变更
  userPosition('position'),

  /// 用户成交
  userTrade('trade'),

  /// 用户订单
  userOrder('order'),
  // 当前带单
  userLeaderOrder('leader_order'),
  userLeaderOrderSummary('leader_order_summary'),
  // 当前跟单
  userFollowerOrder('follower_order'),
  userFollowerOrderSummary('follower_order_summary'),

  /// 当前跟单汇总
  userFollowerPosition('follower_position'),

  /// 计划委托
  userEntrust('entrust'),

  /// 止盈止损
  userProfit('profit'),

  /// 跟踪委托
  userTrackEntrust('track_entrust'),

  /// 用户信息
  userProfile('user_profile'),

  /// 用户消息
  userNotify('notify');

  const FuturesUserEvent(this.value);

  final String value;

  static FuturesUserEvent? fromString(dynamic value) =>
      FuturesUserEvent.values.firstOrNullWhere((element) => element.value == value);
}

class FuturesTopic implements Topic {
  FuturesTopic(this.event, {this.args});

  /// 订阅的事件
  final FuturesEvent event;

  /// 订阅参数
  final List? args;

  static FuturesTopic? fromString(String value) {
    List<String> values = value.split('@');
    if (values.firstOrNull != null) {
      final event = FuturesEvent.fromString(values.first);
      if (event != null) {
        if (values.length > 1 && values.lastOrNull != null) {
          final args = values.last.split(',');
          return FuturesTopic(event, args: args);
        } else {
          return FuturesTopic(event);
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

class FuturesListener implements ListenerV2 {
  /// RWA 私有订阅凭据失效，仅通知所属私有连接的监听者。
  void didInvalidateFuturesUserListenKey(FuturesWsManager manager) {}

  /// 休市状态变化由页面补拉交易时段快照，复用既有校验和计时规则。
  void didReceiveFuturesRwaMarketStateData(
      FuturesWsManager manager, Map<String, dynamic> data, String? symbol) {}
  /// 成交记录
  void didReceiveFuturesTradeData(FuturesWsManager manager, MSXFuturesTrade data, String symbol) {}

  /// k线
  void didReceiveFuturesKlineData(
      FuturesWsManager manager, MSXFuturesKline data, String symbol, String interval, int timezone) {}

  /// 有限深度
  void didReceiveFuturesDepthData(
      FuturesWsManager manager, MSXFuturesDepth data, String symbol, int levels) {}

  /// 增量深度
  void didReceiveFuturesDepthUpdateData(
      FuturesWsManager manager, MSXFuturesDepthUpdate data, String symbol) {}

  /// ticker
  void didReceiveFuturesTickerData(FuturesWsManager manager, MSXFuturesTicker data, String symbol) {}

  /// 所有 ticker。不带范围时只包含普通合约。
  void didReceiveFuturesTickersData(FuturesWsManager manager, List<MSXFuturesTicker> list) {}

  /// 带范围的全量 ticker，例如 `tickers@rwa` 的 scope 是 `rwa`。
  void didReceiveScopedFuturesTickersData(
      FuturesWsManager manager, List<MSXFuturesTicker> list, String scope) {}

  /// 指数价格
  void didReceiveFuturesIndexPriceData(
      FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {}

  /// 标记价格
  void didReceiveFuturesMarkPriceData(
      FuturesWsManager manager, MSXFuturesMarkIndexPrice data, String symbol) {}

  /// 资金费率
  void didReceiveFuturesFundRateData(
      FuturesWsManager manager, MSXFuturesFundRate data, String symbol) {}

  // MARK: - MSXUser

  /// 用户余额
  void didReceiveFuturesUserBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {}

  /// 用户仓位
  void didReceiveFuturesUserPositionData(FuturesWsManager manager, MSXFuturesPosition data) {}

  /// 用户成交
  void didReceiveFuturesUserTradeData(FuturesWsManager manager, MSXFuturesTradeOrder data) {}

  /// 用户订单
  void didReceiveFuturesUserOrderData(FuturesWsManager manager, MSXFuturesOrder data) {}

  /// 用户跟单子账户余额
  void didReceiveFuturesUserFollowBalanceData(FuturesWsManager manager, MSXFuturesBalance data) {}

  // 用户当前带单 (明细)
  void didReceiveFuturesUserLeaderOrderData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {}
  // 用户当前带单 (汇总)
  void didReceiveFuturesUserLeaderOrderSummaryData(
      FuturesWsManager manager, List<MSXFuturesLeaderOrderModel> list) {}
  // 用户当前跟单 (明细)
  void didReceiveFuturesUserFollowOrderData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {}
  // // 用户当前跟单 (汇总)
  void didReceiveFuturesUserFollowOrderSummaryData(
      FuturesWsManager manager, MSXFuturesLeaderOrderModel data) {}

  /// 跟单用户仓位(汇总)
  // void didReceiveFuturesUserFollowPositionData(
  //     FuturesWsManager manager, MSXFuturesPositionModel data) {}

  /// 用户消息
  void didReceiveFuturesUserNotifyData(FuturesWsManager manager, MSXFuturesNotify data) {}

  /// 用户计划委托
  void didReceiveFuturesUserEntrustData(FuturesWsManager manager, MSXFuturesOrder data) {}

  /// 用户止盈止损
  void didReceiveFuturesUserProfitData(FuturesWsManager manager, MSXFuturesProfitOrder data) {}

  /// 触发价格
  void didReceiveFuturesUserTrackEntrustData(FuturesWsManager manager, MSXFuturesOrderModel data) {}

  /// 杠杆模式
  void didReceiveFuturesUserProfileData(FuturesWsManager manager, MSXJCLeverageMode data) {}

  @override
  void didReceiveResponseData(WebSocketManagerV2 manager, int code, String message, String? id) {}

  @override
  void connectionDidChanged(WebSocketManagerV2 manager, bool isConnected) {}
}

class FuturesWsManager extends WebSocketManagerV2
    implements WebSocketListenerV2, MSXFstreamHostEventObserver {
  static final FuturesWsManager manager = FuturesWsManager(type: MSXKlineMarketType.uType);

  static final FuturesWsManager simManager = FuturesWsManager(type: MSXKlineMarketType.simUType);

  static final FuturesWsManager userManager =
      FuturesWsManager(type: MSXKlineMarketType.uType, isUser: true);

  static final FuturesWsManager simUserManager =
      FuturesWsManager(type: MSXKlineMarketType.simUType, isUser: true);

  /// 应用生命周期单例，RWA 私有数据与普通合约监听者、频道缓存完全分离。
  static final FuturesWsManager rwaUserManager =
      FuturesWsManager(type: MSXKlineMarketType.rwaFutures, isUser: true);

  // 本地连接关联号仅用于本进程诊断，不冒充服务端 connectionId。
  late final String _privateDiagnosticId =
      MSXFuturesRefreshDiagnostics.nextTraceId('private-ws');
  int _privateConnectionEpoch = 0;
  bool _privateConnected = false;

  bool get isRwaUser => isUser && type == MSXKlineMarketType.rwaFutures;
  final Map<String, int> _rwaUserKeys = {};
  String? _rwaSession;
  static const _rwaUserEvents = [
    'order', 'trade', 'balance', 'position', 'notify', 'entrust',
    'profit', 'track_entrust', 'user_profile',
  ];

  // 状态诊断按实例合并，异常和业务通知继续逐次记录，释放时输出剩余计数。
  late final _diagnosticLog = MSXWsDiagnosticLog(write: (data) {
    MSXUserBehaviorTracker().trackWebSocketInfo(extraData: data);
  });

  void _recordDiagnostic({required Map<String, dynamic> extraData}) {
    _diagnosticLog.record(extraData);
  }

  FuturesWsManager({required this.type, this.isUser = false}) {
    _recordDiagnostic(
      extraData: {
        'manager': 'FuturesWsManager',
        'action': 'initialize',
        'type': type.name,
        'is_user': isUser,
      },
    );
    
    MSXHostAppRepository().addObserver(this);
    
    wsService = JCWebSocketV2(
      () {
        String rootHost;
        switch (type) {
          case MSXKlineMarketType.uType:
          case MSXKlineMarketType.deUType:
          case MSXKlineMarketType.forceType:
          case MSXKlineMarketType.cType:
          case MSXKlineMarketType.deCType:
          case MSXKlineMarketType.rwaFutures:
            rootHost = MSXLineSwitchManager().futureWsUrl;
            break;
          case MSXKlineMarketType.simUType:
          case MSXKlineMarketType.simCType:
            rootHost = '${MSXLineSwitchManager().futureWsUrl}/fws-mock';
            break;
          case MSXKlineMarketType.spot:
          case MSXKlineMarketType.margin:
            rootHost = '${MSXLineSwitchManager().spotWssUrl}/fws-mock';
            break;
          case MSXKlineMarketType.onChainType:
            rootHost = '${MSXLineSwitchManager().onChainWssUrl}/fws-mock';
            break;
          case MSXKlineMarketType.stock:
            rootHost = '${MSXLineSwitchManager().stocksWssUrl}/fws-mock';
            break;
        }
        
        final path = isUser ? '/user' : '/market';
        final fullUrl = '$rootHost$path${isRwaUser ? '?type=USER' : ''}';
        return fullUrl;
      },
      this,
      reconnectConfig: const ReconnectConfig(
        initialInterval: 1,
        maxInterval: 60,
        backoffMultiplier: 2.0,
      ),
      pingInterval: const Duration(seconds: 10),
      connectionTimeout: const Duration(seconds: 8),
      enableMessageQueue: true,
      maxQueueSize: 100,
    );
    
    // 初始化应用生命周期监听
    initLifecycleListener();
    
    wsService.connect();
  }

  final MSXKlineMarketType type;
  final bool isUser;

  /// 获取域名
  String get rootHost {
    String tempHost = '';
    switch (type) {
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.rwaFutures:
        tempHost = MSXLineSwitchManager().futureWsUrl;
        break;
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        tempHost = '${MSXLineSwitchManager().futureWsUrl}/fws-mock';
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        tempHost = '${MSXLineSwitchManager().spotWssUrl}/fws-mock';
        break;

      case MSXKlineMarketType.onChainType:
        tempHost = '${MSXLineSwitchManager().onChainWssUrl}/fws-mock';
        break;
      case MSXKlineMarketType.stock:
        tempHost = '${MSXLineSwitchManager().stocksWssUrl}/fws-mock';
        break;
    }
    return tempHost;
  }

  ///订阅用户频道
  void bindRwaUserSession(String session) {
    if (!isRwaUser || _rwaSession == session) return;
    // 切会话时重建独立连接，旧连接的无后缀消息也不能进入新会话。
    _rwaSession = session;
    _rwaUserKeys.clear();
    channelList.clear();
    wsService.clearMessageQueue();
    wsService.reconnect();
  }

  /// 订阅用户频道；RWA 使用服务端 key 后缀，普通合约保留既有协议。
  void addUserChannel(String listenKey, {String? id}) {
    if (MSXFuturesRefreshDiagnostics.enabled) {
      final key = isRwaUser ? 'rwa_user_$listenKey' : 'sub_user';
      final references = channelList[key]?.first ?? 0;
      MSXFuturesRefreshDiagnostics.log('private.subscription.intent', {
        'connection': _privateDiagnosticId, 'epoch': _privateConnectionEpoch,
        'market': type.name, 'rwaPrivate': isRwaUser,
        // 诊断使用回调状态，不额外访问构造期间可能尚未赋值的 wsService。
        'connected': _privateConnected, 'balanceIncluded': true,
        'referencesBefore': references,
        'action': references == 0 ? 'enqueue-send' : 'reference-only',
      });
    }
    if (isRwaUser) {
      _rwaUserKeys.update(listenKey, (count) => count + 1, ifAbsent: () => 1);
      addChannelParam({
        'method': 'subscribe',
        'params': _rwaUserEvents.map((event) => '$event@$listenKey').toList(),
      }, 'rwa_user_$listenKey');
      return;
    }
    Map<String, dynamic> methodData = {
      'method': 'SUBSCRIBE',
      'params': [
        'order',
        'trade',
        'balance',
        'position',
        'entrust',
        'profit',
        'track_entrust',
        'notify',
        'user_profile',
      ],
      'listenKey': listenKey
    };
    if (id != null) {
      methodData['id'] = id;
    }
    addChannelParam(methodData, 'sub_user');
  }

  /// 取消订阅用户频道
  void removeUserChannel(String listenKey, {String? id}) {
    if (isRwaUser) {
      final count = _rwaUserKeys[listenKey];
      if (count == null) return;
      if (count <= 1) {
        _rwaUserKeys.remove(listenKey);
      } else {
        _rwaUserKeys[listenKey] = count - 1;
      }
      removeChannelParam({
        'method': 'unsubscribe',
        'params': _rwaUserEvents.map((event) => '$event@$listenKey').toList(),
      }, 'rwa_user_$listenKey');
      // 独立连接断开期间清除旧会话队列，重连只恢复 channelList 中仍有效的频道。
      if (!wsService.isConnected()) wsService.clearMessageQueue();
      return;
    }
    Map<String, dynamic> methodData = {
      'method': 'UNSUBSCRIBE',
      'params': [
        'order',
        'trade',
        'balance',
        'position',
        'entrust',
        'profit',
        'track_entrust',
        'notify',
        'user_profile',
      ],
      'listenKey': listenKey
    };
    if (id != null) {
      methodData['id'] = id;
    }
    removeChannelParam(methodData, 'sub_user');
  }

  @override
  void parseData(Map<String, dynamic> json) {
    if (isUser && MSXFuturesRefreshDiagnostics.enabled) {
      // 在 RWA key/结构校验之前观察，区分未收到与收到后被过滤。
      MSXFuturesRefreshDiagnostics.log('private.websocket.ingress', {
        'connection': _privateDiagnosticId, 'epoch': _privateConnectionEpoch,
        'market': type.name, 'rwaPrivate': isRwaUser,
        ...MSXFuturesBalanceDiagnostics.privateEnvelopeMetadata(
            json, rwa: isRwaUser, activeKeys: _rwaUserKeys.keys),
      });
    }
    if (isRwaUser) {
      if (json['code'] == 2 && _rwaUserKeys.isNotEmpty) {
        for (final listener in listeners.toList().whereType<FuturesListener>()) {
          listener.didInvalidateFuturesUserListenKey(this);
        }
        return;
      }
      final rawEvent = json['event'];
      if (rawEvent is! String || _rwaUserKeys.isEmpty) return;
      final separator = rawEvent.indexOf('@');
      final event = separator < 0 ? rawEvent : rawEvent.substring(0, separator);
      if (separator >= 0 && !_rwaUserKeys.containsKey(rawEvent.substring(separator + 1))) return;
      if (event == 'news') {
        if (json['data'].toString().contains('invalid_listen_key')) {
          for (final listener in listeners.toList().whereType<FuturesListener>()) {
            listener.didInvalidateFuturesUserListenKey(this);
          }
        }
        return;
      }
      if (!_rwaUserEvents.contains(event) || json['data'] is! Map) return;
      // 只分发当前 RWA key 的事件；协议后缀含凭据，去除后才能进入跟踪和业务解析。
      final data = Map<String, dynamic>.from(json['data'] as Map);
      if (event == 'position') data.putIfAbsent('underlyingType', () => 'U_BASED');
      if (event == 'balance') {
        final underlying = data['underlyingType'];
        if (underlying is String) {
          data['underlyingType'] = underlying == 'U_BASED' ? 2 : int.tryParse(underlying);
        }
      }
      json = {...json, 'event': event, 'data': data};
    }
    if (json.containsKey('event')) {
      final useTopic = FuturesUserEvent.fromString(json['event']);
      if (useTopic != null) {
        switch (useTopic) {
          case FuturesUserEvent.userBalance:
            final balanceTrace = MSXFuturesRefreshDiagnostics.nextTraceId('balance-ws');
            MSXFuturesBalanceDiagnostics.log('balance.websocket.transport',
              fieldsMap: json['data'] is Map ? json['data'] as Map : {},
              context: {
                'wsTrace': balanceTrace,
                'connection': _privateDiagnosticId, 'epoch': _privateConnectionEpoch,
                'market': type.name,
                'rwaPrivate': isRwaUser,
                'dataType': json['data'].runtimeType.toString(),
                'listenerCount': listeners.whereType<FuturesListener>().length,
                ...MSXFuturesRefreshDiagnostics.positionEnvelopeMetadata(json),
              });
            MSXUserBehaviorTracker().trackUserWebScoketEvent(
                topic: useTopic.value,
                socketType: type.toFuturesTypeString(),
                rootHost: rootHost,
                extraData: isRwaUser
                    ? {'fieldCount': (json['data'] as Map).length}
                    : json['data']);
            _parseUserBalanceData(json['data'], traceId: balanceTrace);
            break;
          case FuturesUserEvent.userFollowerBalance:
            _parseUserFollowBalanceData(json['data']);
            break;
          case FuturesUserEvent.userPosition:
            final positionTraceId = MSXFuturesRefreshDiagnostics.nextTraceId('position-ws');
            // 无有效时间的持仓单独报 error，沿用相同关联号追踪后续兜底决策。
            MSXFuturesRefreshDiagnostics.reportInvalidPositionUpdatedTime(
              json['data'] is Map ? json['data'] : const {},
              socketType: type.toFuturesTypeString(),
              wsTrace: positionTraceId,
            );
            // 在模型转换和页面过滤之前记录入口，区分未收到、解析失败及页面未应用。
            if (MSXFuturesRefreshDiagnostics.enabled) {
              MSXFuturesRefreshDiagnostics.log('position.websocket.transport', {
                'wsTrace': positionTraceId,
                'socketType': type.toFuturesTypeString(),
                'listenerCount': listeners.whereType<FuturesListener>().length,
                ...MSXFuturesRefreshDiagnostics.positionEnvelopeMetadata(json),
                if (json['data'] is Map) ...{
                  ...MSXFuturesRefreshDiagnostics.positionIdentityMetadata(json['data']),
                  ...MSXFuturesRefreshDiagnostics.positionUpdatedTimeMetadata(json['data']),
                },
              });
            }
            MSXUserBehaviorTracker().trackUserWebScoketEvent(
                topic: useTopic.value,
                socketType: type.toFuturesTypeString(),
                rootHost: rootHost,
                extraData: isRwaUser
                    ? {'fieldCount': (json['data'] as Map).length}
                    : json['data']);
            _parseUserPositionData(json['data'], traceId: positionTraceId);
            break;
          case FuturesUserEvent.userTrade:
            _parseUserTradeData(json['data']);
            break;
          case FuturesUserEvent.userOrder:
            MSXUserBehaviorTracker().trackUserWebScoketEvent(
                topic: useTopic.value,
                socketType: type.toFuturesTypeString(),
                rootHost: rootHost,
                extraData: isRwaUser
                    ? {'fieldCount': (json['data'] as Map).length}
                    : json['data']);
            _parseUserOrderData(json['data']);
            break;
          case FuturesUserEvent.userLeaderOrder: // 带单明细
            _parseUserLeaderOrderData(json['data']);
            break;
          case FuturesUserEvent.userLeaderOrderSummary: // 带单汇总
            _parseUserLeaderOrderSummaryData(json['data']);
            break;
          case FuturesUserEvent.userFollowerOrder: //跟单明细
            _parseUserFollowOrderData(json['data']);
            break;

          case FuturesUserEvent.userFollowerPosition: //汇总
            _parseUserFollowOrderSummaryData(json['data']);
            break;

          case FuturesUserEvent.userNotify:
            _parseUserNotifyData(json['data']);
            break;
          case FuturesUserEvent.userEntrust:
            _parseUserEntrustData(json['data']);
            break;
          case FuturesUserEvent.userProfit:
            _parseUserProfitData(json['data']);
            break;
          case FuturesUserEvent.userTrackEntrust:
            _parseUserTrackEntrustData(json['data']);
            break;
          case FuturesUserEvent.userProfile:
            _parseUserProfileData(json['data']);
            break;
          case FuturesUserEvent.userFollowerOrderSummary:
            // TODO: Handle this case.
            break;
        }
      } else {
        final topic = FuturesTopic.fromString(json['event']);
        if (topic != null) {
          switch (topic.event) {
            case FuturesEvent.rwaMarketState:
              if (json['data'] is Map) {
                final data = Map<String, dynamic>.from(json['data'] as Map);
                for (final listener in listeners.toList().whereType<FuturesListener>()) {
                  listener.didReceiveFuturesRwaMarketStateData(this, data, topic.args?.firstOrNull);
                }
              }
              break;
            case FuturesEvent.trade:
              _parseTradeData(json['data'], topic.args?.first);
              break;
            case FuturesEvent.kline:
              _parseKlineData(json['data'], topic.args?.first, topic.args?[1],
                  topic.args != null && topic.args!.length > 2
                      ? int.tryParse(topic.args![2]) ?? 0 : 0);
              break;
            case FuturesEvent.depth:
              _parseDepthData(json['data'], topic.args?.first, topic.args?.last);
              break;
            case FuturesEvent.depthUpdate:
              _parseDepthUpdateData(json['data'], topic.args?.first);
              break;
            case FuturesEvent.ticker:
              _parseTickerData(json['data'], topic.args?.first);
              break;
            case FuturesEvent.tickers:
              // `tickers` 与 `tickers@rwa` 事件名不同，范围留在订阅参数里。
              _parseTickersData(
                json['data'],
                scope: msxFuturesTickersEventScope(topic.args),
              );
              break;
            case FuturesEvent.indexPrice:
              _parseIndexPriceData(json['data'], topic.args?.first);
              break;
            case FuturesEvent.markPrice:
              _parseMarkPriceData(json['data'], topic.args?.first);
              break;
            case FuturesEvent.fundRate:
              _parseFundRateData(json['data'], topic.args?.first);
              break;
            default:
          }
        }
      }
    } else if (json.containsKey('code')) {
      for (var element in listeners) {
        element.didReceiveResponseData(this, json['code'], json['msg'], json['id']);
      }
    }
  }

  // 成交推送兼容单条对象和批量数组，单条结构异常不应阻断其他有效成交。
  // 业务层按币对和成交时间合并，不能用数组位置或推送到达时间判断最新成交。
  void _parseTradeData(dynamic data, String symbol) {
    final rows = data is List ? data : [data];
    for (final row in rows) {
      if (row is! Map) continue;
      final model = MSXFuturesTrade.fromJson(Map<String, dynamic>.from(row));
      for (var element in listeners) {
        if (element is FuturesListener) {
          element.didReceiveFuturesTradeData(this, model, symbol);
        }
      }
    }
  }

  void _parseKlineData(Map<String, dynamic> data, String symbol, String interval, int timezone) {
    final model = MSXFuturesKline.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesKlineData(this, model, symbol, interval, timezone);
      }
    }
  }

  void _parseDepthData(Map<String, dynamic> data, String symbol, String levels) {
    final model = MSXFuturesDepth.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesDepthData(this, model, symbol, levels.toInt());
      }
    }
  }

  void _parseDepthUpdateData(Map<String, dynamic> data, String symbol) {
    final model = MSXFuturesDepthUpdate.fromWsJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesDepthUpdateData(this, model, symbol);
      }
    }
  }

  void _parseTickerData(Map<String, dynamic> data, String symbol) {
    final model = MSXFuturesTicker.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesTickerData(this, model, symbol);
      }
    }
  }

  void _parseTickersData(List<dynamic> datas, {String? scope}) {
    // 带范围的推送不套普通合约今开。其中的 RWA 条目在解析时改查 RWA 合约今开表。
    final applyOpenPrice = scope == null || scope.isEmpty;
    final list = datas
        .map((e) => MSXFuturesTicker.fromJson(
              e,
              applyOpenPrice: applyOpenPrice,
            ))
        .toList();
    for (var element in listeners) {
      if (element is! FuturesListener) {
        continue;
      }
      if (applyOpenPrice) {
        element.didReceiveFuturesTickersData(this, list);
      } else {
        element.didReceiveScopedFuturesTickersData(this, list, scope);
      }
    }
  }

  void _parseIndexPriceData(Map<String, dynamic> data, String symbol) {
    final model = MSXFuturesMarkIndexPrice.fromJson(data, type: MSXFuturesMarkIndexPriceType.indexPrice);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesIndexPriceData(this, model, symbol);
      }
    }
  }

  void _parseMarkPriceData(Map<String, dynamic> data, String symbol) {
    final model = MSXFuturesMarkIndexPrice.fromJson(data, type: MSXFuturesMarkIndexPriceType.markPrice);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesMarkPriceData(this, model, symbol);
      }
    }
  }

  void _parseFundRateData(Map<String, dynamic> data, String symbol) {
    final model = MSXFuturesFundRate.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesFundRateData(this, model, symbol);
      }
    }
  }

  // MARK: - MSXUser

  void _parseUserBalanceData(Map<String, dynamic> data, {String? traceId}) {
    try {
      final model = MSXFuturesBalance.fromJson(data)..diagnosticWsTraceId = traceId;
      for (var element in listeners) {
        if (element is FuturesListener) {
          element.didReceiveFuturesUserBalanceData(this, model);
        }
      }
    } catch (error) {
      // 只补充诊断，继续沿用原异常传播，不输出响应原文或错误中的秘密。
      MSXFuturesRefreshDiagnostics.log('balance.websocket.dispatch-error', {
        'wsTrace': traceId, 'market': type.name, 'errorType': error.runtimeType,
      });
      rethrow;
    }
  }

  /// 跟单子账户余额变动
  void _parseUserFollowBalanceData(Map<String, dynamic> data) {
    final model = MSXFuturesBalance.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserFollowBalanceData(this, model);
      }
    }
  }

  /// 持仓解析和分发沿用入口关联号，解析失败也可反查原始字段状态。
  void _parseUserPositionData(Map<String, dynamic> data, {String? traceId}) {
    try {
      final model = MSXFuturesPosition.fromJson(data)
        ..diagnosticWsTraceId = traceId;
      MSXFuturesRefreshDiagnostics.log('position.websocket.parsed', {
        'wsTrace': traceId,
        'socketType': type.toFuturesTypeString(),
        'symbol': model.symbol,
        'side': model.positionSide,
        'welfareAccount': model.welfareAccount,
        'size': model.positionSize,
      });
      for (var element in listeners) {
        if (element is FuturesListener) {
          element.didReceiveFuturesUserPositionData(this, model);
        }
      }
    } catch (e) {
      // 不输出可能包含原始字段值的解析异常；保留类型和阶段以便定位。
      MSXFuturesRefreshDiagnostics.log('position.websocket.dispatch-error', {
        'wsTrace': traceId,
        'socketType': type.toFuturesTypeString(),
        'errorType': e.runtimeType,
      });
      logger.e('Futures position parse/dispatch failed: ${e.runtimeType}');
    }
  }

  void _parseUserTradeData(Map<String, dynamic> data) {
    final model = MSXFuturesTradeOrder.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserTradeData(this, model);
      }
    }
  }

  void _parseUserOrderData(Map<String, dynamic> data) {
    final model = MSXFuturesOrder.fromWsJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserOrderData(this, model);
      }
    }
  }

  void _parseUserLeaderOrderData(Map<String, dynamic> data) {
    final model = MSXFuturesLeaderOrderModel.fromMap(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserLeaderOrderData(this, model);
      }
    }
  }

  void _parseUserLeaderOrderSummaryData(dynamic data) {
    final list = (data as List).map((e) => MSXFuturesLeaderOrderModel.fromMap(e)).toList();
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserLeaderOrderSummaryData(this, list);
      }
    }
  }

  /// 跟单明细
  void _parseUserFollowOrderData(Map<String, dynamic> data) {
    final model = MSXFuturesLeaderOrderModel.fromMap(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserFollowOrderData(this, model);
      }
    }
  }

  // void _parseUserFollowOrderSummaryData(dynamic data) {
  //   final list = (data as List).map((e) => MSXFuturesLeaderOrderModel.fromMap(e)).toList();
  //   for (var element in listeners) {
  //     if (element is FuturesListener) {
  //       element.didReceiveFuturesUserFollowOrderSummaryData(this, list);
  //     }
  //   }
  // }

  /// 跟单汇总
  void _parseUserFollowOrderSummaryData(Map<String, dynamic> data) {
    try {
      final model = MSXFuturesLeaderOrderModel.fromMap(data);
      for (var element in listeners) {
        if (element is FuturesListener) {
          element.didReceiveFuturesUserFollowOrderSummaryData(this, model);
        }
      }
    } catch (e) {
      logger.e(e);
    }
  }

  void _parseUserNotifyData(Map<String, dynamic> data) {
    final model = MSXFuturesNotify.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserNotifyData(this, model);
      }
    }
  }

  void _parseUserEntrustData(Map<String, dynamic> data) {
    final model = MSXFuturesOrder.fromJson(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserEntrustData(this, model);
      }
    }
  }

  void _parseUserProfitData(Map<String, dynamic> data) {
    try {
      final model = MSXFuturesProfitOrder.fromJson(data);
      for (var element in listeners) {
        if (element is FuturesListener) {
          element.didReceiveFuturesUserProfitData(this, model);
        }
      }
    } catch (e) {
      logger.e(e);
    }
  }

  void _parseUserTrackEntrustData(Map<String, dynamic> data) {
    final model = MSXFuturesOrderModel.fromMap(data);
    for (var element in listeners) {
      if (element is FuturesListener) {
        element.didReceiveFuturesUserTrackEntrustData(this, model);
      }
    }
  }

  void _parseUserProfileData(Map<String, dynamic> data) {
    try {
      final model = MSXJCLeverageMode.fromJson(data);
      kGlobalRef.read(leverModelProvider(type).notifier).updateWsData(model);
      for (var element in listeners) {
        if (element is FuturesListener) {
          element.didReceiveFuturesUserProfileData(this, model);
        }
      }
    } catch (e) {
      logger.e(e);
    }
  }
  // MARK: - WebSocketListenerV2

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
    _privateConnected = isConnected;
    if (isUser && MSXFuturesRefreshDiagnostics.enabled) {
      if (isConnected) _privateConnectionEpoch++;
      MSXFuturesRefreshDiagnostics.log('private.connection.changed', {
        'connection': _privateDiagnosticId, 'epoch': _privateConnectionEpoch,
        'market': type.name, 'connected': isConnected,
        'channelCount': channelList.length,
      });
    }
    
    _recordDiagnostic(
      extraData: {
        'manager': 'FuturesWsManager',
        'action': 'connection_changed',
        'type': type.name,
        'is_user': isUser,
        'is_connected': isConnected,
        'channels_count': channelList.length,
      },
    );
    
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
    }
  }

  @override
  void onConnectionError(JCWebSocketV2 service, dynamic error) {
    _recordDiagnostic(
      extraData: {
        'manager': 'FuturesWsManager',
        'action': 'connection_error',
        'type': type.name,
        'is_user': isUser,
        'error': error.toString(),
        'error_type': error.runtimeType.toString(),
      },
    );
  }

  void onMaxReconnectAttemptsReached(JCWebSocketV2 service) {
  }

  @override
  void fstreamHostChanged(String? host) {
    if (isRwaUser) {
      // 环境或线路切换可能使 key 失效，移除旧订阅再按当前 HTTP 环境重新取 key。
      for (final listener in listeners.toList().whereType<FuturesListener>()) {
        listener.didInvalidateFuturesUserListenKey(this);
      }
    }
    _recordDiagnostic(
      extraData: {
        'manager': 'FuturesWsManager',
        'action': 'host_changed',
        'type': type.name,
        'is_user': isUser,
        'new_host': host,
      },
    );
    wsService.reconnect();
  }
  
  /// 释放资源（如果需要销毁 Manager）
  void dispose() {
    _diagnosticLog.close();
    MSXHostAppRepository().removeObserver(this);
    wsService.dispose();
    listeners.clear();
    channelList.clear();
    _rwaUserKeys.clear();
    _rwaSession = null;
  }
}
