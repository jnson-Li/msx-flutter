import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_pnl_price_preference.dart';
import 'dart:math';

import 'package:msx/msx_futures/msx_math/msx_contract_quantity_display.dart';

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
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_apis/msx_k_line/msx_trade_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_state.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_position_math.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_order_book_quantity_format.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_displayed_bars.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_header_price.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_price_basis.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_series.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_model/msx_k_line_data_prefs.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_k_line/msx_trade_record_page.dart';
import 'package:msx/msx_k_line/msx_utils/msx_realtime_kline_merger.dart';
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
        // RWA 现货详情复用现货 ticker、K 线、成交和增量盘口。
        // 首屏 24 小时行情必须带 assetType=1，否则指定 RWA 交易对会返回空。
        _tickerRepository = MSXSpotTickerRepository(
          delegate: this,
          assetType: msxRwaSpotAssetType,
        );
        _klineRepository = MSXSpotKlineRepository(delegate: this);
        _depthRepository = MSXSpotDepthRepository(
          delegate: this,
          getAmountPrecision: () {
            return _spotMarketConfig?.quantityPrecision ?? 4;
          },
          needFormatted: true,
          getPricePrecision: () {
            return _spotMarketConfig?.pricePrecision ?? 2;
          },
        );
        _tradeRepository = MSXSpotTradeRepository(delegate: this);
        _spotUserRepository = MSXSpotUserRepository(delegate: this);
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
    if (_marketType == MSXKlineMarketType.rwaFutures) {
      // 配置数量精度可能为 0，先保留盘口原始小数张精度，再在展示边界换算。
      // 订阅和合并仍走普通合约的 depth_update 增量盘口。
      _depthRepository = MSXFuturesDepthRepository(
        type: _marketType,
        delegate: this,
        getAmountPrecision: () => 4,
        needFormatted: true,
        getPricePrecision: () {
          return _futuresMarketConfig?.pricePrecision ?? 2;
        },
      );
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

  /// 当前交易合约的 K 线报价使用盘口状态；浏览其他币对时保留该详情页自己的行情。
  static String? currentContractLatestPrice(MSXFuturesState state,
      {required String symbol, String? fallback}) {
    if (state.symbolM.symbol.trim().toLowerCase() != symbol.trim().toLowerCase()) {
      return fallback;
    }
    final shared = state.latestTradeOrTickerPriceFor(symbol);
    return shared.isEmpty ? null : shared;
  }

  // 独立 K 线可以浏览其他币对。复用交易页杠杆规则，但使用当前详情的配置和分层。
  static MSXFuturesState? quantityLeverageState(
    MSXFuturesState state, {
    required String symbol,
    MSXFuturesSymbolModel? config,
  }) {
    final key = symbol.trim().toLowerCase();
    if (state.symbolM.symbol.trim().toLowerCase() == key) return state;
    if (config == null || config.symbol.trim().toLowerCase() != key) return null;
    final brackets = state.allLeverList.firstOrNullWhere(
        (item) => item.symbol.trim().toLowerCase() == key);
    return state.copyWith(
      symbolM: config,
      symbolLeverList: brackets?.leverageBrackets ?? [],
    );
  }

  static String tradeRecordQuantity(
    MSXTradeModel trade, {
    required MSXUnitType unit,
    required MSXKlineMarketType market,
    required MSXFuturesSymbolModel? config,
    required int? leverage,
    required int? precision,
  }) {
    final value = MSXContractQuantityDisplay.convert(
      contracts: trade.amount,
      contractSize: config?.tradeContractSize,
      unit: unit,
      isUBased: market.isUBased,
      price: trade.price,
      leverage: leverage,
    );
    if (value == null) return '--';
    final digits = unit == MSXUnitType.cont || unit == MSXUnitType.amount
        ? max(precision ?? 0, value.scale)
        : precision ?? 18;
    final app = MSXAppInfoManager();
    final isChinese = app.languageIsChinese();
    return formatOrderBookQuantity(
      value.toString(),
      scale: digits,
      mode: MSXRoundingMode.floor,
      mDecimalSeparator: app.decimalSeparator(),
      mGroupingSeparator: app.groupSeparator(),
      abbreviations: isChinese ? const {8: '亿', 4: '万'} : null,
    ) ?? '--';
  }

  String? _latestPrice(String? fallback) {
    if (_marketType.futuresType == null) return fallback;
    return currentContractLatestPrice(
        kGlobalRef.read(futuresStateProvider(type: _marketType)),
        symbol: _symbol, fallback: fallback);
  }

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

  /// K线数据。切换价格基准时由它丢掉旧柱，并拦住尚未发布的计算结果。
  final MSXKlineDisplayedBars _displayedBars = MSXKlineDisplayedBars();
  MSXKlineInterval? _activeKlineInterval;
  String? _displayedKlineContext;

  /// 竖屏价格基准。只有币币 U 本位和 RWA 合约会据此切换 K 线。
  MSXKlinePriceBasis _klineSeries = MSXKlinePriceBasis.latest;

  /// 深度数据
  List<MSXDepthItemWidgetModel>? _depthData;
  List<DepthEntity>? _bidEntity;
  List<DepthEntity>? _askEntity;

  /// 最新成交
  List<MSXTradeRecordWidgetModel>? _tradeRecords;
  List<MSXTradeModel> _rawTradeRecords = [];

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

  bool get _usesServerBarMerge =>
      MSXRealtimeKlineMerger.supportsServerBarMerge(_marketType);

  bool get _usesTradeMerge =>
      MSXRealtimeKlineMerger.supportsTradeMerge(_marketType);

  int get _klinePricePrecision {
    if (_marketType == MSXKlineMarketType.spot ||
        _marketType == MSXKlineMarketType.margin ||
        _marketType == MSXKlineMarketType.stock) {
      return _spotMarketConfig?.pricePrecision ??
          (_marketType == MSXKlineMarketType.stock ? 2 : 4);
    }
    return _futuresMarketConfig?.pricePrecision ?? 4;
  }

  String _klineContextKey(String symbol, String interval, int timezone) {
    return '${symbol.toLowerCase()}@$interval@$timezone';
  }

  /// 改变市场
  void changeSymbol({required String symbol}) {
    _displayedKlineContext = null;
    _symbol = symbol;
    _rawTradeRecords = [];
    _tradeRecords = null;
    // 换交易对后丢掉上一份行情，避免新标的先用旧标记价和开盘价计算。
    _ticker = null;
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
      case MSXKlineMarketType.stock:
        interval = await MSXKlineDataPrefs.getSpotSelectedInterval();
        break;
      default:
        interval = await MSXKlineDataPrefs.getFuturesSelectedInterval();
        break;
    }
    _activeKlineInterval = interval;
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

  /// 切换最新价/标记价。跟随的市场先丢掉旧柱并作废进行中的计算，再退订、按新基准拉首屏。
  /// 币币 U 本位和 RWA 合约的竖屏、全屏都会调用；其他市场只记下选择，K 线仍是最新价。
  void updatePriceBasis(MSXKlinePriceBasis basis) {
    if (_klineSeries == basis) {
      return;
    }
    final follows = msxKlineSeriesFollowsPriceBasis(_marketType);
    final interval = _activeKlineInterval;
    // 标记价柱还在时，切到最新价后的成交会改这些柱并发布。不换图的市场不能清。
    final reload = _displayedBars.invalidateForBasisSwitch(
      marketType: _marketType,
      hasActiveInterval: interval != null,
    );
    if (reload) {
      _displayedKlineContext = null;
      _klineRepository.stopKlineFollow();
    }
    _klineSeries = basis;
    if (!follows) {
      return;
    }
    _klineRepository.updateKlineSeries(basis);
    if (interval == null) {
      return;
    }
    _klineRepository.startKlineFollow(symbol: _symbol, interval: interval.key());
  }

  /// 更新时间间隔
  void updateTimeInterval(MSXKlineInterval interval) {
    _activeKlineInterval = interval;
    _displayedKlineContext = null;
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
      if (_marketType != MSXKlineMarketType.stock || _spotMarketConfig == null) {
        _spotMarketConfig =
            MSXSpotMarketConfigRepository().getSpotMarketConfig(symbol: _symbol);
      }
      // _ticker?.pricePrecision = _spotMarketConfig?.pricePrecision;
      _ticker = _ticker?.copyWith(
          pricePrecision: _spotMarketConfig?.pricePrecision,
          base: _spotMarketConfig?.baseCurrency);
    } else if (_marketType == MSXKlineMarketType.rwaFutures) {
      // 配置由详情接口写入，普通合约缓存不含 RWA。换交易对后丢掉上一份。
      if (_futuresMarketConfig?.symbol.toLowerCase() != _symbol.toLowerCase()) {
        _futuresMarketConfig = null;
      }
      final typeValue = MSXMMKVUtil.getInt(_marketType.appLocalKey);
      _futuresUnitType = MSXUnitType.fromInt(typeValue,
          defaultUnit: _marketType.isUBased ? MSXUnitType.amount : MSXUnitType.cont);
      _ticker = _ticker?.copyWith(
          pricePrecision: _futuresMarketConfig?.pricePrecision ?? 2,
          base: _futuresMarketConfig?.baseCoin);
      return;
    } else {
      _futuresMarketConfig = MSXFuturesMarketConfigRepository()
          .getFuturesMarketConfig(
              symbol: _symbol, isUFutures: _marketType.isFutureU);

      final typeValue = MSXMMKVUtil.getInt(_marketType.appLocalKey);
      _futuresUnitType = MSXUnitType.fromInt(typeValue,
          defaultUnit: _marketType.isUBased ? MSXUnitType.amount : MSXUnitType.cont);
      _ticker = _ticker?.copyWith(
          pricePrecision: _futuresMarketConfig?.pricePrecision,
          base: _futuresMarketConfig?.baseCoin);
    }
    return;
  }

  /// 用交易对接口返回的配置覆盖本地缓存，让价格精度和盘口档位跟随后端。
  void updateSpotMarketConfig(MSXSpotMarketConfig config) {
    _spotMarketConfig = config;
    _ticker = _ticker?.copyWith(
      pricePrecision: config.pricePrecision,
      quantityPrecision: config.quantityPrecision,
      base: config.baseCurrency,
      quote: config.quoteCurrency,
    );
    if (_ticker != null) {
      delegate.tickerDataUpdate(_ticker);
    }
  }

  /// 用 RWA 合约详情里的配置覆盖精度和币种，不写入普通合约缓存。
  void updateFuturesMarketConfig(MSXFuturesSymbolModel config) {
    _futuresMarketConfig = config;
    _ticker = _ticker?.copyWith(
      pricePrecision: config.pricePrecision,
      quantityPrecision: config.quantityPrecision,
      base: config.baseCoin,
      quote: config.quoteCoin,
    );
    if (_rawTradeRecords.isNotEmpty) {
      didReceiveTradeRecentDatas([], isFull: false, symbol: _symbol);
    }
    if (_ticker != null) {
      delegate.tickerDataUpdate(_ticker);
    }
  }

  // region 数据请求

  /// 加载用户数据
  void _loadUserData() {
    if (_marketType.isSpot) {
      final bizType = _marketType == MSXKlineMarketType.spot ||
              _marketType == MSXKlineMarketType.stock
          ? 'SPOT'
          : 'LEVER';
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
    } catch (e, stackTrace) {
      logger.e('合约当前委托加载失败', error: e, stackTrace: stackTrace);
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

    final priceType = readFuturesPnlPricePreference().value;
    final list = _sourcePositions?.mapNotNull((element) {
      final price = element.entryPrice?.toDoubleOrNull();
      var pnl = 0.0;

      bool isUBased = true;
      switch (_marketType) {
        case MSXKlineMarketType.spot:
        case MSXKlineMarketType.margin:
        case MSXKlineMarketType.stock:
        case MSXKlineMarketType.onChainType:
        case MSXKlineMarketType.uType:
        case MSXKlineMarketType.deUType:
        case MSXKlineMarketType.forceType:
        case MSXKlineMarketType.simUType:
        case MSXKlineMarketType.rwaFutures:
          // 股票和链上没有币本位持仓；未单独分支时原先也保持默认的 U 本位标记。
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

      // 缺配置时仅张单位可原样展示，其他单位不能把后台张数伪装成币数量。
      String? amount = _futuresUnitType == MSXUnitType.cont ? element.positionSize : '--';
      final futuresConfig = _futuresMarketConfig;
      final futuresType = _marketType.futuresType;
      if (futuresConfig != null && futuresType != null) {
        final precision = MSXUnitHelper.contUnitPrecision(_futuresUnitType,
            futuresType: futuresType, config: futuresConfig);
        // 持仓接口数量为张；张/币单位无须行情即可展示，价值单位显式传入杠杆。
        final unitSize = MSXContractQuantityDisplay.convert(
          contracts: element.positionSize, contractSize: futuresConfig.contractSize.toString(),
          unit: _futuresUnitType, isUBased: _marketType.isUBased,
          price: currentPrice?.toString(), leverage: element.leverage,
        );
        amount = unitSize?.toString().toDecimalString(
            minDigits: precision, scale: precision) ?? '--';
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

  /// 把报价币金额折算成法币金额。缺报价币或金额时返回空，由上层展示未知状态。
  String? _convertedPrice(String? quote, String? amount) {
    if (quote == null || quote.isEmpty || amount == null || amount.isEmpty) {
      return null;
    }
    return MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: quote, amount: amount, fiat: MSXConvertRepository().currency);
  }

  // 行情
  /// 行情更新
  @override
  void didReceiveTickerData(MSXTickerModel data) async {
    if (data.symbol?.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    // 普通合约与 RWA 共用盘口 ticker 缓存；已有最近成交时，ticker 只更新摘要。
    if (_marketType.futuresType != null) {
      final state = kGlobalRef.read(futuresStateProvider(type: _marketType));
      if (state.symbolM.symbol.toLowerCase() == _symbol.toLowerCase()) {
        _stateNotifier.updateTicker(MSXFuturesTickertModel.fromTicker(data.toFuturesTicker()));
      }
    }
    final latestPrice = _latestPrice(data.close);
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
      case MSXKlineMarketType.stock:
        base = _spotMarketConfig?.baseCurrency;
        quote = _spotMarketConfig?.quoteCurrency;
        if (_marketType == MSXKlineMarketType.stock) {
          final parts = _symbol.split('_');
          base ??= parts.first;
          if (parts.length > 1) {
            quote ??= parts.last;
          }
        }
        quantityPrecision = _spotMarketConfig?.quantityPrecision;
        pricePrecision = _spotMarketConfig?.pricePrecision ??
            (_marketType == MSXKlineMarketType.stock ? 2 : null);
        quotePrecision = pricePrecision;
        isEnableMarkPrice = false;
        quantity = data.quantity;
        volume = data.volume;
        break;
      case MSXKlineMarketType.rwaFutures:
        // a 是成交量，v 是成交额。合约乘数不参与这两列，避免配置没到时数量被乘空。
        base = _futuresMarketConfig?.baseCoin ?? _symbol.split('_').first;
        final parts = _symbol.split('_');
        quote = _futuresMarketConfig?.quoteCoin ??
            (parts.length > 1 ? parts.last : null);
        quantityPrecision = _futuresMarketConfig?.quantityPrecision;
        pricePrecision = _futuresMarketConfig?.pricePrecision ?? 2;
        quotePrecision = pricePrecision;
        isEnableMarkPrice = true;
        quantity = data.quantity;
        volume = data.volume;
        break;
      default:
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
    if (quote != null && latestPrice != null) {
      eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
          coin: quote, amount: latestPrice, fiat: MSXConvertRepository().currency);
    }
    // 报价币可能是这一笔 ticker 才拿到，这里补算标记价的折合价。
    final markEqPrice = _convertedPrice(quote, _ticker?.markPrice);

    int? compare;
    if (_ticker != null) {
      compare = (latestPrice?.toDouble() ?? 0)
          .compareTo(_ticker!.price?.toDouble() ?? 0);
    }

    final model = (_ticker ?? MSXMarketCurrentHeaderWidgetModel()).copyWith(
      symbol: data.symbol,
      base: base,
      quote: quote,
      price: latestPrice,
      eqPrice: eqPrice,
      eqUnit: unit,
      priceCompare: compare == 0 ? null : compare,
      changeRate: data.changeRate,
      isEnableMarkPrice: isEnableMarkPrice,
      markEqPrice: markEqPrice,
      low: data.low,
      high: data.high,
      quantity: quantity,
      volume: volume,
      pricePrecision: pricePrecision,
      quantityPrecision: quantityPrecision,
      quotePrecision: quotePrecision,
      rawOpen: data.rawOpen,
      changeValue: data.changeValue,
      marketSession: data.marketSession,
      eventTime: data.eventTime,
      rwaExtra: data.rwaExtra,
    );
    // 今开单独写入：为空时清掉上一笔，标记价涨跌幅才能退回 rawOpen。
    _ticker = msxKlineApplyTickerOpen(model, data.open);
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
        // 标记价只更新自己的价格、跳动方向和折合价，不改最新价涨跌幅。
        _ticker = msxKlineHeaderAfterMarkPrice(
          previous: _ticker,
          price: data.price,
          equivalent: _convertedPrice(_ticker?.quote, data.price),
        );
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
    // 分时的接口周期是 1m。RWA 现货必须用现货周期比对，否则会拿合约的 15m 把回包丢掉，页面一直 loading。
    final currentInterval = _marketType.usesSpotKlineInterval
        ? await MSXKlineDataPrefs.getSpotSelectedInterval()
        : await MSXKlineDataPrefs.getFuturesSelectedInterval();
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    final contextKey = _klineContextKey(symbol, interval, timezone);
    final mergedDatas = _usesServerBarMerge
        ? MSXRealtimeKlineMerger.mergeServerBars(
            serverBars: datas,
            displayedBars:
                _displayedKlineContext == contextKey ? _displayedBars.bars : null,
          )
        : datas;
    _processingKlineData(mergedDatas, symbol, contextKey: contextKey);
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
    final currentInterval = _marketType.usesSpotKlineInterval
        ? await MSXKlineDataPrefs.getSpotSelectedInterval()
        : await MSXKlineDataPrefs.getFuturesSelectedInterval();
    if (currentInterval.key() != interval) {
      return;
    }
    if (timezone != timeZoneSettingController.timezone) {
      return;
    }
    final contextKey = _klineContextKey(symbol, interval, timezone);
    final historyDatas = _usesTradeMerge
        ? MSXRealtimeKlineMerger.cloneBars(datas)
        : datas;
    _processingKlineData(historyDatas, symbol, contextKey: contextKey);
  }

  // k线数据处理
  void _processingKlineData(List<KLineEntity> data, String symbol,
      {String? contextKey}) async {
    return await MSXSentryHomePerformance.observePageData('kline_indicators',
        () => _sentryProcessingKlineData(data, symbol, contextKey: contextKey),
        pages: {
          '/k-line-main',
          '/stock-k-line',
          '/on-chain-k-line',
          '/k-line-fullscreen'
        },
        once: true);
  }

  Future<void> _sentryProcessingKlineData(List<KLineEntity> data, String symbol,
      {String? contextKey}) async {
    // 指标计算会跨过 await。期间如果价格基准已经切走，这次结果属于上一套价格。
    final generation = _displayedBars.capture();
    final params = await MSXKlineIndicatorPrefs.getAwaitIndicatorSP();
    var mainChartStyle = MainChartStyle();
    var secondaryChartStyle = SecondaryChartStyle();
    mainChartStyle = MSXKlineIndicatorSettingsUtils.initMainChartStyle(
        mainChartStyle, params.ma, params.ema, params.boll, params.sar);
    secondaryChartStyle =
        MSXKlineIndicatorSettingsUtils.initSecondaryChartStyle(
            secondaryChartStyle,
            params.macd,
            params.kdj,
            params.rsi,
            params.wr,
            params.obv,
            params.stochRSI);
    await DataUtil.resolveData(data, mainChartStyle, secondaryChartStyle).then(
      (value) {
        if (!_displayedBars.accepts(generation)) {
          return;
        }
        _displayedBars.bars = value;
        if (contextKey != null) {
          _displayedKlineContext = contextKey;
        }
        delegate.klineDataUpdate(_displayedBars.bars);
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
    final state = _marketType.futuresType == null ||
            _futuresUnitType != MSXUnitType.costValue
        ? null
        : quantityLeverageState(
            kGlobalRef.read(futuresStateProvider(type: _marketType)),
            symbol: _symbol,
            config: _futuresMarketConfig,
          );
    final message = MSXJCDepthComputeMessage(
      marketType: _marketType,
      bidLeverage: state?.getLeverage(MSXLongShortDirection.LONG).toInt(),
      askLeverage: state?.getLeverage(MSXLongShortDirection.SHORT).toInt(),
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
    // 与交易页复用同一转换器；所有依赖经 message 传入，worker 内不访问 Provider。
    final sides = await MSXJCFuturesWSHelper().recalculateDepthAmount(message);
    final bids = sides[0] as List<MSXDepthItemModel>;
    final asks = sides[1] as List<MSXDepthItemModel>;
    return List.generate(max(bids.length, asks.length), (i) =>
        MSXDepthItemWidgetModel(index: i,
            bid: i < bids.length ? bids[i] : null,
            ask: i < asks.length ? asks[i] : null));
  }

  // 成交
  /// 最新成交
  @override
  void didReceiveTradeRecentDatas(List<MSXTradeModel> datas,
      {required bool isFull, required String symbol}) async {
    if (symbol.toLowerCase() != _symbol.toLowerCase()) {
      return;
    }
    // HTTP 快照和 WS 成交先走盘口同一时间校验，迟到的成交不能回写详情最新价。
    if (_marketType.futuresType != null &&
        kGlobalRef.read(futuresStateProvider(type: _marketType))
            .symbolM.symbol.toLowerCase() == _symbol.toLowerCase()) {
      _stateNotifier.updateLatestTrades(datas.map((trade) => MSXFuturesTrade(
        symbol: trade.symbol ?? symbol, price: trade.price, time: trade.time,
      )).toList(), snapshot: isFull);
    }
    int? precision;
    switch (_marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.stock:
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

    // 成交原始数量保留为张；全量和增量消息统一重建展示，禁止重复乘面值。
    // 每笔成交使用该笔价格；成本单位使用当前用户对应方向的杠杆估算。
    _rawTradeRecords = (isFull ? datas : [...datas, ..._rawTradeRecords])
        .where((e) => e.symbol == null || e.symbol?.toLowerCase() == _symbol.toLowerCase())
        .sortedByDescending((e) => e.time ?? 0).take(30).toList();
    final leverageState = _marketType.futuresType == null ||
            _futuresUnitType != MSXUnitType.costValue
        ? null
        : quantityLeverageState(
            kGlobalRef.read(futuresStateProvider(type: _marketType)),
            symbol: _symbol,
            config: _futuresMarketConfig,
          );
    final values = _rawTradeRecords.map((data) {
      String? amount;
      if (_marketType.futuresType != null) {
        final buyerTakes = _marketType == MSXKlineMarketType.rwaFutures
            ? data.isBuy == false : data.isBuy == true;
        final leverage = leverageState?.getLeverage(
            buyerTakes ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT);
        amount = tradeRecordQuantity(
          data,
          unit: _futuresUnitType,
          market: _marketType,
          config: _futuresMarketConfig,
          leverage: leverage?.toInt(),
          precision: precision,
        );
      } else {
        final rawScale = Decimal.tryParse(data.amount ?? '')?.scale ?? 0;
        amount = data.amount?.toDouble().toAbbreviationString(scale: max(precision ?? 18, rawScale));
      }
      return MSXTradeRecordWidgetModel(time: data.time, price: data.price,
          amount: amount, symbol: data.symbol, isBuy: data.isBuy);
    }).toList();
    final sortList = values;

    final newestPrice = _latestPrice(sortList.firstOrNull?.price);
    final newestIncomingTrade =
        datas.sortedByDescending((element) => element.time ?? 0).firstOrNull;
    if (newestPrice != null) {
      int? compare;
      if (_ticker != null) {
        compare =
            (newestPrice.toDouble()).compareTo(_ticker!.price?.toDouble() ?? 0);
      }
      _ticker = _ticker?.copyWith(
          price: newestPrice,
          eqPrice: _marketType.futuresType != null
              ? _convertedPrice(_ticker?.quote, newestPrice) : _ticker?.eqPrice,
          priceCompare: compare == 0 ? null : compare);
      delegate.tickerDataUpdate(_ticker);
      _calculatePositionPnl();

      final list = _displayedBars.bars;
      if (list != null && list.isNotEmpty) {
        final interval = _activeKlineInterval;
        // 标记价 K 线不能用最新成交去改柱，否则会把标记价画成最新价。
        if (_usesTradeMerge &&
            interval != null &&
            !msxKlineUsesMarkSeries(marketType: _marketType, basis: _klineSeries)) {
          final updated = MSXRealtimeKlineMerger.applyTrade(
            bars: list,
            tradeTime: newestIncomingTrade?.time,
            tradePrice: newestIncomingTrade?.price,
            interval: interval,
            pricePrecision: _klinePricePrecision,
          );
          if (updated) {
            _processingKlineData(list, symbol);
          }
        }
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
