import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_etf_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_etf_net_asset_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_user_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_user_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_trade_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_state.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_position_math.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_k_line/msx_trade_record_page.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_current_widget.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_params_state.dart';
import 'package:msx/msx_kline_configuration/msx_kline_indicator/msx_kline_indicator_prefs.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/renderer/index.dart';
import 'package:k_chart/utils/index.dart';
import 'package:worker_manager/worker_manager.dart';

abstract class MSXKlineDataListener {
  // 行情更新
  void tickerDataUpdate(MSXMarketCurrentHeaderWidgetModel? ticker);

  // 净值更新
  void netAssetUpdate(MSXEtfNetAsset netAsset);

  // k线更新
  void klineDataUpdate(List<KLineEntity>? klineData);

  // k线数据加载失败
  void loadKlineDataFailure();

  // 深度更新
  void depthDataUpdate(
      List<DepthEntity>? bidEntity, List<DepthEntity>? askEntity);

  // 格式化深度数据更新
  void formattedDepthDataUpdate(List<MSXDepthItemWidgetModel>? depthData);

  // 最新成交更新
  void tradeRecordsUpdate(List<MSXTradeRecordWidgetModel>? tradeRecords);

  // 当前委托订单更新
  void currentOrderUpdate(List<CurrentOrderEntity>? currentOrders);

  // 历史买卖订单
  void historyOrderUpdate(List<HistoryOrderEntity>? historyOrders);

  // 当前持仓更新
  void currentPositionsUpdate(List<PositionEntity>? currentPositions);
}

class MSXKlineDataRepository
    implements
        MSXNetAssetListener,
        MSXTickerListener,
        MSXKlineListener,
        MSXDepthListener,
        MSXTradeListener,
        MSXSpotUserListener,
        MSXFuturesUserListener {
  MSXKlineDataRepository({
    required this.delegate,
    required MSXKlineMarketType marketType,
    required String symbol,
  }) {
    _marketType = marketType;
    _symbol = symbol;

    _updateMarketConfig();
    _futuresRepository = MSXFuturesRepository(type: _marketType);

    _netAssetRepository = MSXEtfNetAssetRepository(delegate: this);
    switch (_marketType) {
      case MSXKlineMarketType.stock:
        _tickerRepository = MSXStockTickerRepository(delegate: this);
        _klineRepository = MSXStockKlineRepository(delegate: this);
        _depthRepository = MSXStockDepthRepository(
            getAmountPrecision: () {
              return 0;
            },
            needFormatted: true,
            delegate: this,
            getPricePrecision: () {
              return 2;
            });
        _tradeRepository = MSXStockTradeRepository(delegate: this);
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        _tickerRepository = MSXSpotTickerRepository(delegate: this);
        _klineRepository = MSXSpotKlineRepository(delegate: this);
        _depthRepository = MSXSpotDepthRepository(
          delegate: this,
          getAmountPrecision: () {
            return _spotMarketConfig?.quantityPrecision ?? 4;
          },
          needFormatted: true,
          getPricePrecision: () {
            return _spotMarketConfig?.pricePrecision ?? 4;
          },
        );
        _tradeRepository = MSXSpotTradeRepository(delegate: this);
        _spotUserRepository = MSXSpotUserRepository(delegate: this);
        break;
      default:
        _tickerRepository =
            MSXFuturesTickerRepository(type: _marketType, delegate: this);
        _klineRepository =
            MSXFuturesKlineRepository(type: _marketType, delegate: this);
        _depthRepository = MSXFuturesDepthRepository(
          type: _marketType,
          delegate: this,
          getAmountPrecision: () {
            return _futuresMarketConfig?.quantityPrecision ?? 4;
          },
          needFormatted: true,
          getPricePrecision: () {
            return _futuresMarketConfig?.pricePrecision ?? 4;
          },
        );
        _tradeRepository =
            MSXFuturesTradeRepository(type: _marketType, delegate: this);
        _futuresUserRepository =
            MSXFuturesUserRepository(type: _marketType, delegate: this);
        break;
    }
    _depthRepository.setLevelSize(30, 30);
  }

  MSXKlineDataListener delegate;

  /// 市场类型
  late MSXKlineMarketType _marketType;

  /// 市场名
  late String _symbol;

  /// 现货市场配置
  MSXSpotMarketConfig? _spotMarketConfig;

  /// 合约市场配置
  MSXFuturesSymbolModel? _futuresMarketConfig;

  /// 合约显示单位类型
  MSXUnitType _futuresUnitType = MSXUnitType.cont;

  // ETF净值
  late MSXEtfNetAssetRepository _netAssetRepository;

  // 行情
  late MSXTickerRepository _tickerRepository;

  // k线
  late MSXKlineRepository _klineRepository;

  // 深度
  late MSXDepthRepository _depthRepository;

  // 成交
  late MSXTradeRepository _tradeRepository;

  // 现货用户数据
  MSXSpotUserRepository? _spotUserRepository;

  // 合约用户数据
  MSXFuturesUserRepository? _futuresUserRepository;

  /// 行情
  MSXMarketCurrentHeaderWidgetModel? _ticker;

  /// K线数据
  List<KLineEntity>? _klineData;

  /// 深度数据
  List<MSXDepthItemWidgetModel>? _depthData;
  List<DepthEntity>? _bidEntity;
  List<DepthEntity>? _askEntity;

  /// 最新成交
  List<MSXTradeRecordWidgetModel>? _tradeRecords;

  // 现货请求
  final _spotRepository = MSXSpotRepository();

  // 合约请求
  late MSXFuturesRepository _futuresRepository;

  // 当前委托订单
  List<CurrentOrderEntity>? _currentOrders;

  // 历史买卖订单
  List<HistoryOrderEntity>? _historyOrders;

  // 限价｜市价
  List<MSXFuturesOrderModel>? _futuresOrder;

  // 止盈止损
  List<MSXFuturesOrderModel>? _futuresStopPL;

  // 计划委托
  List<MSXFuturesOrderModel>? _futuresEntrust;

  // 跟踪委托
  List<MSXFuturesOrderModel>? _futuresTrack;

  // 当前持仓以及浮盈
  List<PositionEntity>? _currentPositions;

  // 持仓源数据
  List<MSXFuturesPosition>? _sourcePositions;

  // 状态通知中心
  MSXFuturesSateNotifier get _stateNotifier {
    return kGlobalRef.read(futuresStateProvider(type: _marketType).notifier);
  }

  /// 改变市场
  void changeSymbol({required String symbol}) {
    _symbol = symbol;
    _updateMarketConfig();
    startWsFollow();
  }

  /// 开始订阅
  void startWsFollow() async {
    stopWsFollow();

    MSXKlineInterval interval;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
        if (MSXEtfMarketConfigRepository().getEtfMarketConfig(symbol: _symbol) !=
            null) {
          _netAssetRepository.startNetAssetFollow(symbol: _symbol);
        }
        interval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      case MSXKlineMarketType.margin:
        interval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      default:
        interval = await MSXKlineDataPrefs.getFuturesSelectedInterval();
        break;
    }
    _tickerRepository.startTickerFollow(symbol: _symbol);

    var isCallAuction = false;
    if (_marketType == MSXKlineMarketType.spot) {
      final symbolBean =
          MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
      isCallAuction = symbolBean?.isCallAuction ?? false;
    }

    _depthRepository.startDepthFollow(
        symbol: _symbol, limit: 50, isCallAuction: isCallAuction);

    _klineRepository.startKlineFollow(
        symbol: _symbol, interval: interval.key());
    _tradeRepository.startTradeFollow(symbol: _symbol, limit: 30);
    if (MSXUserInfoManager().isLogin()) {
      if (_marketType.isSpot) {
        _spotUserRepository?.startUserFollow();
      } else {
        _futuresUserRepository?.startUserFollow();
      }
      _loadUserData();
    }
  }

  /// 停止订阅
  void stopWsFollow() {
    _netAssetRepository.stopNetAssetFollow();
    _tickerRepository.stopTickerFollow();
    _depthRepository.stopDepthFollow();
    _klineRepository.stopKlineFollow();
    _tradeRepository.stopTradeFollow();
    _spotUserRepository?.stopUserFollow();
    _futuresUserRepository?.stopUserFollow();
  }

  /// 更新时间间隔
  void updateTimeInterval(MSXKlineInterval interval) {
    _klineRepository.stopKlineFollow();
    _klineRepository.startKlineFollow(
        symbol: _symbol, interval: interval.key());
  }

  /// 获取历史 k线 数据
  void getKlineHistory({required String interval, required int endTime}) {
    _klineRepository.getKlineHistory(
        symbol: _symbol,
        interval: interval,
        endTime: endTime,
        timezone: timeZoneSettingController.timezone);
  }

  /// 设置当前深度步进 0.1 0.01 1 10 100
  void changeDepthStep(String depthStp) {
    _depthRepository.changeDepthStep(depthStp);
  }

  /// 更新市场配置
  Future<dynamic> _updateMarketConfig() async {
    if (_marketType.isSpot) {
      _spotMarketConfig =
          MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
      // _ticker?.pricePrecision = _spotMarketConfig?.pricePrecision;
      _ticker = _ticker?.copyWith(
          pricePrecision: _spotMarketConfig?.pricePrecision,
          base: _spotMarketConfig?.baseCurrency);
    } else {
      _futuresMarketConfig = MSXFuturesMarketConfigRepository()
          .getFuturesMarketConfig(
              symbol: _symbol, isUFutures: _marketType.isFutureU);

      final typeValue = MSXMMKVUtil.getInt(_marketType.appLocalKey);
      _futuresUnitType = MSXUnitType.fromInt(typeValue);
      _ticker = _ticker?.copyWith(
          pricePrecision: _futuresMarketConfig?.pricePrecision,
          base: _futuresMarketConfig?.baseCoin);
    }
    return;
  }

  // region 数据请求

  /// 加载用户数据
  void _loadUserData() {
    if (_marketType.isSpot) {
      final bizType = _marketType == MSXKlineMarketType.spot ? 'SPOT' : 'LEVER';
      _loadSpotOpenOrder(bizType: bizType);
      _loadSpotTrade(bizType: bizType);
    } else {
      _loadFuturesPosition();
      _loadFuturesOpenOrder();
      _loadFuturesTrade();
    }
  }

  // 现货当前委托
  void _loadSpotOpenOrder({required String bizType}) {
    _getSpotOpenOrder(symbol: _symbol, bizType: bizType).then((value) {
      var datas =
          value?.sortedByDescending((element) => element.time ?? 0).take(5);
      var list = datas?.mapNotNull((e) {
        final price = e.price?.toDoubleOrNull();
        final amount = e.origQty?.toDecimalString(
            minDigits: _spotMarketConfig?.quantityPrecision ?? 0,
            scale: _spotMarketConfig?.quantityPrecision ?? 18);
        if (price != null && amount != null) {
          final context = Global.navigatorKey.currentState?.context;
          return CurrentOrderEntity(
            price: price,
            amount: amount,
            orderType: e.side?.value == 'BUY'
                ? OrderDirection.buy
                : OrderDirection.sell,
            orderName: context?.l10n().k_line_limit_entrust ?? '',
          );
        } else {
          return null;
        }
      }).toList();
      _currentOrders = list;
      delegate.currentOrderUpdate(_currentOrders);
    }).onError((error, stackTrace) {
    });
  }

  // 现货历史成交
  void _loadSpotTrade({required String bizType}) {
    _getSpotTrade(
            symbol: _symbol,
            bizType: bizType,
            limit: 100,
            startTime: DateTime.now().after(day: -30).millisecondsSinceEpoch,
            endTime: DateTime.now().daysLastSeconds().millisecondsSinceEpoch)
        .then((value) {
      final list = value?.items?.mapNotNull((e) {
        final time = e?.time;
        if (time != null) {
          return HistoryOrderEntity(
              time: time,
              orderType: e?.orderSide == 'BUY'
                  ? OrderDirection.buy
                  : OrderDirection.sell);
        } else {
          return null;
        }
      }).toList();
      _historyOrders = list;
      delegate.historyOrderUpdate(_historyOrders);
    }).onError((error, stackTrace) {
    });
  }

  // 当前委托
  Future<List<MSXSpotOrderInfo>?> _getSpotOpenOrder(
      {String? symbol, String? bizType}) async {
    return await _spotRepository.getOpenOrder(symbol: symbol, bizType: bizType);
  }

  // 成交
  Future<MSXSpotTradeInfoPaging?> _getSpotTrade({
    String? symbol,
    String? bizType,
    int? limit,
    int? startTime,
    int? endTime,
  }) async {
    return await _spotRepository.getTrade(
        symbol: symbol,
        bizType: bizType,
        limit: limit,
        startTime: startTime,
        endTime: endTime);
  }

  // 合约持仓
  void _loadFuturesPosition() {
    _getFuturesPositionList(symbol: _symbol).then((value) {
      _sourcePositions = value?.filter((e) => e.symbol == _symbol).toList();
      _calculatePositionPnl();
    }).onError((error, stackTrace) {
    });
  }

  // 合约当前委托
  void _loadFuturesOpenOrder() async {
    try {
      // 限价|市价列表
      _futuresOrder = await _loadFuturesCurrentOrder();
      // 止盈止损
      _futuresStopPL = await _loadFuturesCurrentStopPl();
      // 计划委托列表
      _futuresEntrust = await _loadFuturesCurrentEntrust();
      // 跟踪委托
      _futuresTrack = await _loadFuturesCurrentTrack();

      _updateFuturesCurrentOrders();
    } catch (e) {
    }
  }

  // 合约历史成交
  void _loadFuturesTrade() {
    _getFuturesOrderEntrustList(
            symbol: _symbol, state: 'HISTORY', type: 'ORDER')
        .then((value) {
      final list = value.mapNotNull((element) {
        if (element.state == 'PARTIALLY_FILLED' || element.state == 'FILLED') {
          final time = element.updatedTime;
          if (time != 0) {
            return HistoryOrderEntity(
                time: time,
                orderType: element.orderSide == 'BUY'
                    ? OrderDirection.buy
                    : OrderDirection.sell);
          } else {
            return null;
          }
        } else {
          return null;
        }
      }).toList();
      _historyOrders = list;
      delegate.historyOrderUpdate(_historyOrders);
    }).onError((error, stackTrace) {
    });
  }

  // 计算持仓盈亏
  void _calculatePositionPnl() async {

    final priceType = MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
    final list = _sourcePositions?.mapNotNull((element) {
      final price = element.entryPrice?.toDoubleOrNull();
      var pnl = 0.0;

      bool isUBased = true;
      switch (_marketType) {
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
        case MSXKlineMarketType.uType:
        case MSXKlineMarketType.deUType:
        case MSXKlineMarketType.forceType:
        case MSXKlineMarketType.simUType:
          isUBased = true;
          break;
        case MSXKlineMarketType.cType:
        case MSXKlineMarketType.deCType:
        case MSXKlineMarketType.simCType:
          isUBased = false;
          break;
      }
      final zhang = element.positionSize?.toIntOrNull();
      final par = _futuresMarketConfig?.contractSize;
      final currentPrice = _ticker?.price?.toDoubleOrNull();
      final markPrice = _ticker?.markPrice?.toDoubleOrNull();
      final usedPrice = priceType == 0 ? currentPrice : markPrice;
      if (zhang != null && par != null && usedPrice != null && price != null) {
        final positionM = MSXFuturesPositionModel.fromPosition(element);
        pnl = MSXFuturesPositionMath(coinType: _marketType, position: positionM)
            .mathFloatProfit(isMathOwn: true)
            .toDouble();
      }

      var amount = element.positionSize;
      final futuresConfig = _futuresMarketConfig;
      final futuresType = _marketType.futuresType;
      if (futuresConfig != null && futuresType != null) {
        final precision = MSXUnitHelper.contUnitPrecision(_futuresUnitType,
            futuresType: futuresType, config: futuresConfig);
        if (currentPrice != null) {
          final unitSize = MSXUnitHelper.contToUnit(_futuresUnitType,
              contNum: element.positionSize?.toInt() ?? 0,
              price: currentPrice,
              futuresSize: futuresConfig.contractSize,
              futuresType: futuresType);
          amount =
              unitSize.toDecimalString(minDigits: precision, scale: precision);
        }
      }
      if (price != null && amount != null) {
        final context = Global.navigatorKey.currentState?.context;
        return PositionEntity(
          price: price,
          pnl:
              '${pnl < 0 ? '' : '+'}${pnl.toDecimalString(minDigits: isUBased ? _futuresMarketConfig?.quoteCoinDisplayPrecision ?? 0 : _futuresMarketConfig?.baseCoinDisplayPrecision ?? 0, scale: isUBased ? _futuresMarketConfig?.quoteCoinDisplayPrecision ?? 0 : _futuresMarketConfig?.baseCoinDisplayPrecision ?? 0, mode: MSXRoundingMode.floor)}',
          pnlTitle: context?.l10n().k_line_futures_pnl ?? '',
          amount: amount,
          isPositive: pnl == 0
              ? 0
              : pnl > 0
                  ? 1
                  : -1,
          orderDirection: element.positionSide == 'LONG'
              ? OrderDirection.buy
              : OrderDirection.sell,
        );
      } else {
        return null;
      }
    }).toList();
    _currentPositions = list;
    delegate.currentPositionsUpdate(_currentPositions);
  }

  // 当前委托数据处理
  void _updateFuturesCurrentOrders() {
    final context = Global.navigatorKey.currentState?.context;
    var items = <MSXFuturesChartCurrentOrderEntity>[];
    _futuresOrder
        ?.map((e) {
          return MSXFuturesChartCurrentOrderEntity.fromModel(
            context!,
            e,
            type: MSXFuturesEntrustTabType.limit,
            marketType: _marketType,
          );
        })
        .toList()
        .let((self) => items += self);
    _futuresStopPL
        ?.map((e) {
          return MSXFuturesChartCurrentOrderEntity.fromModel(
            context!,
            e,
            type: MSXFuturesEntrustTabType.stopPL,
            marketType: _marketType,
          );
        })
        .toList()
        .let((self) => items += self);
    _futuresEntrust
        ?.map((e) {
          return MSXFuturesChartCurrentOrderEntity.fromModel(
            context!,
            e,
            type: MSXFuturesEntrustTabType.plan,
            marketType: _marketType,
          );
        })
        .toList()
        .let((self) => items += self);
    _futuresTrack
        ?.map((e) {
          return MSXFuturesChartCurrentOrderEntity.fromModel(
            context!,
            e,
            type: MSXFuturesEntrustTabType.tracking,
            marketType: _marketType,
          );
        })
        .toList()
        .let((self) => items += self);
    items = items
        .sortedByDescending((element) => element.createdTime)
        .take(5)
        .toList();

    final list = <CurrentOrderEntity>[];
    for (var element in items) {
      list.addAll(element.entity);
    }
    _currentOrders = list;
    delegate.currentOrderUpdate(_currentOrders);
  }

  // 限价|市价列表
  Future<List<MSXFuturesOrderModel>> _loadFuturesCurrentOrder() async {
    return await _getFuturesOrderEntrustList(symbol: _symbol, type: 'ORDER');
  }

  // 止盈止损
  Future<List<MSXFuturesOrderModel>> _loadFuturesCurrentStopPl() async {
    return await _getFuturesStopPLEntrustList(symbol: _symbol);
  }

  // 计划委托列表
  Future<List<MSXFuturesOrderModel>> _loadFuturesCurrentEntrust() async {
    return await _getFuturesOrderEntrustList(symbol: _symbol, type: 'ENTRUST');
  }

  // 跟踪委托
  Future<List<MSXFuturesOrderModel>> _loadFuturesCurrentTrack() async {
    return await _getFuturesTrackEntrustList(symbol: _symbol);
  }

  // 持仓
  Future<List<MSXFuturesPosition>?> _getFuturesPositionList(
      {String? symbol}) async {
    return await _futuresRepository.positionList();
  }

  // 委托
  Future<List<MSXFuturesOrderModel>> _getFuturesOrderEntrustList({
    String? symbol,
    String state = 'UNFINISHED',
    required String type,
  }) async {
    return await _futuresRepository.entrustList(
        symbol: symbol, state: state, type: type);
  }

  // 止盈止损
  Future<List<MSXFuturesOrderModel>> _getFuturesStopPLEntrustList(
      {String? symbol, String state = 'UNFINISHED'}) async {
    return await _futuresRepository.stopProfitLossList(
        symbol: symbol, state: state);
  }

  // 跟踪委托
  Future<List<MSXFuturesOrderModel>> _getFuturesTrackEntrustList(
      {String? symbol, String state = 'UNFINISHED'}) async {
    return await _futuresRepository.trackList(symbol: symbol, state: state);
  }

  // endregion

  // region 回调方法

  // ETF
  /// 净值更新
  @override
  void didReceiveNetAssetData(MSXEtfNetAsset data) {
    delegate.netAssetUpdate(data);
    final model = (_ticker ?? MSXMarketCurrentHeaderWidgetModel()).copyWith(
      isEnableNetAsset: true,
      netAsset: data.netAsset,
    );
    _ticker = model;
    delegate.tickerDataUpdate(_ticker);
  }

  // 行情
  /// 行情更新
  @override
  void didReceiveTickerData(MSXTickerModel data) async {
    if (data.symbol?.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    String? base;
    String? quote;
    int? quantityPrecision;
    int? pricePrecision;
    int? quotePrecision;
    bool isEnableMarkPrice = false;
    String? quantity;
    String? volume;

    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        base = _spotMarketConfig?.baseCurrency;
        quote = _spotMarketConfig?.quoteCurrency;
        quantityPrecision = _spotMarketConfig?.quantityPrecision;
        pricePrecision = _spotMarketConfig?.pricePrecision;
        quotePrecision = pricePrecision;
        isEnableMarkPrice = false;
        quantity = data.quantity;
        volume = data.volume;
        break;
      default:
        MSXFuturesState state =
            kGlobalRef.read(futuresStateProvider(type: _marketType));
        if (state.symbolM.symbol.toLowerCase() == data.symbol?.toLowerCase()) {
          _stateNotifier.updateTicker(
              MSXFuturesTickertModel.fromTicker(data.toFuturesTicker()));
        }
        base = _futuresMarketConfig?.baseCoin;
        quote = _futuresMarketConfig?.quoteCoin;
        quantityPrecision = _futuresMarketConfig?.quantityPrecision;
        pricePrecision = _futuresMarketConfig?.pricePrecision;
        quotePrecision = _futuresMarketConfig?.quoteCoinDisplayPrecision;
        isEnableMarkPrice = true;
        var dQuantity = data.quantity?.decimal;
        var dContractSize = _futuresMarketConfig?.contractSize.decimal;
        String? q;
        if (dQuantity != null &&
            dQuantity != Decimal.zero &&
            dContractSize != null &&
            dContractSize != Decimal.zero) {
          q = (dQuantity * dContractSize).toString();
        }
        if (_marketType == MSXKlineMarketType.cType ||
            _marketType == MSXKlineMarketType.deCType ||
            _marketType == MSXKlineMarketType.simCType) {
          quantity = data.volume;
          volume = q;
        } else {
          quantity = q;
          volume = data.volume;
        }
        break;
    }
    var unit = MSXConvertRepository().getLegalTenderUnit();
    String? eqPrice;
    if (quote != null && data.close != null) {
      eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
          coin: quote, amount: data.close!, fiat: MSXConvertRepository().currency);
    }

    int? compare;
    if (_ticker != null) {
      compare = (data.close?.toDouble() ?? 0)
          .compareTo(_ticker!.price?.toDouble() ?? 0);
    }

    final model = (_ticker ?? MSXMarketCurrentHeaderWidgetModel()).copyWith(
      symbol: data.symbol,
      base: base,
      quote: quote,
      price: data.close,
      eqPrice: eqPrice,
      eqUnit: unit,
      priceCompare: compare == 0 ? null : compare,
      changeRate: data.changeRate,
      isEnableMarkPrice: isEnableMarkPrice,
      low: data.low,
      high: data.high,
      quantity: quantity,
      volume: volume,
      pricePrecision: pricePrecision,
      quantityPrecision: quantityPrecision,
      quotePrecision: quotePrecision,
    );
    _ticker = model;
    delegate.tickerDataUpdate(_ticker);
    if (!_marketType.isSpot) {
      _calculatePositionPnl();
      _updateFuturesCurrentOrders();
    }
  }

  /// 合约标记、指数价格更新
  @override
  void didReceiveMarkIndexPriceData(MSXFuturesMarkIndexPrice data) {
    if (data.symbol?.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    MSXFuturesState state =
        kGlobalRef.read(futuresStateProvider(type: _marketType));
    switch (data.type) {
      case MSXFuturesMarkIndexPriceType.markPrice:
        if (state.symbolM.symbol.toLowerCase() == data.symbol?.toLowerCase()) {
          _stateNotifier
              .updateMarkPrice(MSXFuturesPriceModel.fromMap(data.toMap()));
        }
        _ticker = (_ticker ?? MSXMarketCurrentHeaderWidgetModel())
            .copyWith(isEnableMarkPrice: true, markPrice: data.price);
        delegate.tickerDataUpdate(_ticker);
        _calculatePositionPnl();
        break;
      case MSXFuturesMarkIndexPriceType.indexPrice:
        _stateNotifier
            .updateIndexPrice(MSXFuturesPriceModel.fromMap(data.toMap()));
        break;
      default:
        break;
    }
    _updateFuturesCurrentOrders();
  }

  // k线
  /// 接收到K线数据
  @override
  void didReceiveKlineDatas(List<KLineEntity> datas,
      {required String symbol,
      required String interval,
      required int timezone}) async {
    if (symbol.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    MSXKlineInterval currentInterval;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        currentInterval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      default:
        currentInterval = await MSXKlineDataPrefs.getFuturesSelectedInterval();
        break;
    }
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    _processingKlineData(datas, symbol);
  }

  /// 请求K线数据报错
  @override
  void loadKlineDatasFailure() {
    delegate.loadKlineDataFailure();
  }

  /// 接收到历史K线数据
  @override
  void didReceiveHistoryKlineDatas(List<KLineEntity> datas,
      {required String symbol,
      required String interval,
      required int timezone}) async {
    if (symbol.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    MSXKlineInterval currentInterval;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        currentInterval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      default:
        currentInterval = await MSXKlineDataPrefs.getFuturesSelectedInterval();
        break;
    }
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    _processingKlineData(datas, symbol);
  }

  // k线数据处理
  void _processingKlineData(List<KLineEntity> data, String symbol) async {
    final params = await MSXKlineIndicatorPrefs.getAwaitIndicatorSP();
    var mainChartStyle = MainChartStyle();
    var secondaryChartStyle = SecondaryChartStyle();
    mainChartStyle = MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        mainChartStyle, params.ma, params.ema, params.boll, params.sar);
    secondaryChartStyle = MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
        secondaryChartStyle,
        params.macd,
        params.kdj,
        params.rsi,
        params.wr,
        params.obv,
        params.stochRSI);
    DataUtil.resolveData(data, mainChartStyle, secondaryChartStyle).then(
      (value) {
        _klineData = value;
        delegate.klineDataUpdate(_klineData);
      },
    );
  }

  // 深度
  /// 未格式化的原始数据
  @override
  void didReceiveDepthData(
      {required String symbol,
      required List<MSXDepthItem> asks,
      required List<MSXDepthItem> bids}) {
    if (symbol.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    final bidData =
        bids.sortedByDescending((element) => element.price).take(30).toList();
    final askData = asks.sortedBy((element) => element.price).take(30).toList();

    _bidEntity = bidData
        .map((e) => DepthEntity(e.price, e.depthAmount))
        .sortedBy((element) => element.price);
    _askEntity =
        askData.map((e) => DepthEntity(e.price, e.depthAmount)).toList();
    delegate.depthDataUpdate(_bidEntity, _askEntity);
  }

  /// 格式化后的深度数据
  @override
  void didReceiveFormattedDepthData(String symbol, List<MSXDepthItemModel> listBuy,
      List<MSXDepthItemModel> listSell) async {
    if (symbol != _symbol.toLowerCase()) {
      return;
    }
    final currentPrice = _ticker?.price;
    final message = MSXJCDepthComputeMessage(
      marketType: _marketType,
      currentPrice: currentPrice,
      asks: listSell,
      bids: listBuy,
      futuresMarketConfig: _futuresMarketConfig,
      futuresUnitType: _futuresUnitType,
      isChineseLang: MSXAppInfoManager().languageIsChinese(),
      isChineseSimple: MSXAppInfoManager().languageIsSimpleChinese(),
      mGroupingSeparator: MSXAppInfoManager().groupSeparator(),
      mDecimalSeparator: MSXAppInfoManager().decimalSeparator(),
    );

    /// 子isolate 进行计算逻辑
    // final resp = await compute(_recalculateDepthAmount, message);
    final resp = await workerManager.execute(() => recalculateDepthAmount(message));
    _depthData = resp;
    delegate.formattedDepthDataUpdate(_depthData);
  }

  /// 合约时 重新计算显示数量
  static Future<List<MSXDepthItemWidgetModel>> recalculateDepthAmount(
      MSXJCDepthComputeMessage message) async {
    final currentPrice = message.currentPrice;
    final bids = message.bids;
    final asks = message.asks;
    List<MSXDepthItemWidgetModel> list = [];
    for (var i = 0; i < max(bids.length, asks.length); i++) {
      MSXDepthItemModel? bid;
      if (i < bids.length) {
        final data = bids[i];
        var showAmount = data.amount;
        switch (message.marketType) {
          case MSXKlineMarketType.spot:
          case MSXKlineMarketType.stock:
          case MSXKlineMarketType.margin:
            showAmount = data.showAmount;
            break;
          default:
            final futuresConfig = message.futuresMarketConfig;
            final futuresType = message.marketType.futuresType;
            if (futuresConfig != null && futuresType != null) {
              final precision = MSXUnitHelper.contUnitPrecision(
                  message.futuresUnitType,
                  futuresType: futuresType,
                  config: message.futuresMarketConfig!);
              if (currentPrice != null) {
                final amount = MSXUnitHelper.contToUnit(message.futuresUnitType,
                    contNum: data.amount
                            ?.reverseFormat(
                                mGroupingSeparator: message.mGroupingSeparator,
                                mDecimalSeparator: message.mDecimalSeparator)
                            ?.toInt() ??
                        0,
                    price: currentPrice.toDouble(),
                    futuresSize: futuresConfig.contractSize,
                    futuresType: futuresType);
                showAmount = amount.toAbbreviationString(
                    mGroupingSeparator: message.mGroupingSeparator,
                    mDecimalSeparator: message.mDecimalSeparator,
                    isChineseLanguage: message.isChineseLang,
                    isChineseLanguageSimple: message.isChineseSimple,
                    scale: precision,
                    mode: MSXRoundingMode.floor);
              }
            }
            break;
        }
        bid = MSXDepthItemModel(
            price: data.price,
            amount: data.amount,
            showAmount: showAmount,
            totalAmount: data.totalAmount,
            showTotalAmount: data.showTotalAmount,
            amountInQuote: data.amountInQuote,
            showAmountInQuote: data.showAmountInQuote,
            totalAmountInQuote: data.totalAmountInQuote,
            showTotalAmountInQuote: data.showTotalAmountInQuote,
            progress: data.progress);
      }
      MSXDepthItemModel? ask;
      if (i < asks.length) {
        final data = asks[i];
        var showAmount = data.amount;
        switch (message.marketType) {
          case MSXKlineMarketType.stock:
          case MSXKlineMarketType.spot:
          case MSXKlineMarketType.margin:
            showAmount = data.showAmount;
            break;
          default:
            final futuresConfig = message.futuresMarketConfig;
            final futuresType = message.marketType.futuresType;
            if (futuresConfig != null && futuresType != null) {
              final precision = MSXUnitHelper.contUnitPrecision(
                  message.futuresUnitType,
                  futuresType: futuresType,
                  config: message.futuresMarketConfig!);
              if (currentPrice != null) {
                final amount = MSXUnitHelper.contToUnit(message.futuresUnitType,
                    contNum: data.amount
                            ?.reverseFormat(
                                mGroupingSeparator: message.mGroupingSeparator,
                                mDecimalSeparator: message.mDecimalSeparator)
                            ?.toInt() ??
                        0,
                    price: currentPrice.toDouble(),
                    futuresSize: futuresConfig.contractSize,
                    futuresType: futuresType);
                showAmount = amount.toAbbreviationString(
                    mGroupingSeparator: message.mGroupingSeparator,
                    mDecimalSeparator: message.mDecimalSeparator,
                    isChineseLanguage: message.isChineseLang,
                    isChineseLanguageSimple: message.isChineseSimple,
                    scale: precision,
                    mode: MSXRoundingMode.floor);
              }
            }
            break;
        }
        ask = MSXDepthItemModel(
            price: data.price,
            amount: data.amount,
            showAmount: showAmount,
            totalAmount: data.totalAmount,
            showTotalAmount: data.showTotalAmount,
            amountInQuote: data.amountInQuote,
            showAmountInQuote: data.showAmountInQuote,
            totalAmountInQuote: data.totalAmountInQuote,
            showTotalAmountInQuote: data.showTotalAmountInQuote,
            progress: data.progress);
      }
      final model = MSXDepthItemWidgetModel(
        index: i,
        bid: bid,
        ask: ask,
      );
      list.add(model);
    }
    return list;
  }

  // 成交
  /// 最新成交
  @override
  void didReceiveTradeRecentDatas(List<MSXTradeModel> datas,
      {required bool isFull, required String symbol}) async {
    if (symbol.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    final currentPrice = _ticker?.price;
    int? precision;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        precision = _spotMarketConfig?.quantityPrecision;
        break;
      default:
        final futuresConfig = _futuresMarketConfig;
        final futuresType = _marketType.futuresType;
        if (futuresConfig != null && futuresType != null) {
          precision = MSXUnitHelper.contUnitPrecision(_futuresUnitType,
              futuresType: futuresType, config: futuresConfig);
        }
        break;
    }

    var values = <MSXTradeRecordWidgetModel>[];
    for (var i = 0; i < datas.length; i++) {
      final data = datas[i];
      var amount = data.amount?.toDouble();
      switch (_marketType) {
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
          break;
        default:
          final futuresConfig = _futuresMarketConfig;
          final futuresType = _marketType.futuresType;
          if (futuresConfig != null &&
              futuresType != null &&
              currentPrice != null) {
            amount = MSXUnitHelper.contToUnit(_futuresUnitType,
                contNum: data.amount?.toInt() ?? 0,
                price: currentPrice.toDouble(),
                futuresSize: futuresConfig.contractSize,
                futuresType: futuresType);
          }
          break;
      }
      values.add(MSXTradeRecordWidgetModel(
          time: data.time,
          price: data.price,
          amount: amount?.toAbbreviationString(scale: precision ?? 18),
          symbol: data.symbol,
          isBuy: data.isBuy));
    }

    List<MSXTradeRecordWidgetModel> combineList;
    if (isFull) {
      combineList = values;
    } else {
      combineList = values + (_tradeRecords ?? <MSXTradeRecordWidgetModel>[]);
    }
    final sortList =
        combineList.sortedByDescending((element) => element.time ?? 0).toList();

    final newestPrice = sortList.firstOrNull?.price;
    if (newestPrice != null) {
      int? compare;
      if (_ticker != null) {
        compare =
            (newestPrice.toDouble()).compareTo(_ticker!.price?.toDouble() ?? 0);
      }
      _ticker = _ticker?.copyWith(
          price: newestPrice, priceCompare: compare == 0 ? null : compare);
      delegate.tickerDataUpdate(_ticker);
      _calculatePositionPnl();

      final list = _klineData;
      if (list != null && list.isNotEmpty) {
        list.last.close = newestPrice.toDouble();
        _processingKlineData(list, symbol);
      }
    }
    _tradeRecords = sortList.take(30).toList();
    delegate.tradeRecordsUpdate(_tradeRecords);
  }

  // 现货用户数据
  /// 余额变动
  @override
  void didReceiveBalanceChange(MSXSpotBalance balance) {}

  /// 委托变动
  @override
  void didReceiveTriggerChange(String symbol, String triggerId, String state) {
    final bizType = _marketType == MSXKlineMarketType.spot ? 'SPOT' : 'LEVER';
    _loadSpotOpenOrder(bizType: bizType);
  }

  /// 订单变动
  @override
  void didReceiveOrderChange(MSXSpotOrderInfo order) {
    final bizType = _marketType == MSXKlineMarketType.spot ? 'SPOT' : 'LEVER';
    _loadSpotOpenOrder(bizType: bizType);
  }

  /// 跟单订单变动
  @override
  void didReceiveCopyTradeOrderChange(
      MSXCopyTradeStatus direction, MSXSpotCopyTradeOrder order) {}

  /// 订单成交
  @override
  void didReceiveTradeChange(String symbol, String tradeId, String orderId) {
    final bizType = _marketType == MSXKlineMarketType.spot ? 'SPOT' : 'LEVER';
    _loadSpotOpenOrder(bizType: bizType);
    _loadSpotTrade(bizType: bizType);
  }

  // 合约用户数据
  /// 用户计划委托
  @override
  void didReceiveFuturesUserEntrustData(MSXFuturesOrder data) {
    _loadFuturesCurrentEntrust().then((value) {
      _futuresEntrust = value;
      _updateFuturesCurrentOrders();
    });
  }

  /// 用户止盈止损
  @override
  void didReceiveFuturesUserProfitData(MSXFuturesProfitOrder data) {
    _loadFuturesCurrentStopPl().then((value) {
      _futuresStopPL = value;
      _updateFuturesCurrentOrders();
    });
  }

  /// 用户余额
  @override
  void didReceiveFuturesUserBalanceData(MSXFuturesBalance data) {}

  /// 用户仓位
  @override
  void didReceiveFuturesUserPositionData(MSXFuturesPosition data) {
    _loadFuturesPosition();
  }

  /// 用户订单
  @override
  void didReceiveFuturesUserOrderData(MSXFuturesOrder data) {
    _loadFuturesTrade();
    _loadFuturesCurrentOrder().then((value) {
      _futuresOrder = value;
      _updateFuturesCurrentOrders();
    });
  }

  /// 触发价格
  @override
  void didReceiveFuturesUserTrackEntrustData(MSXFuturesOrderModel data) {
    _loadFuturesCurrentTrack().then((value) {
      _futuresTrack = value;
      _updateFuturesCurrentOrders();
    });
  }
// endregion
}
