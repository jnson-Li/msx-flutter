import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'dart:async';

import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_risk_fund_model.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_trading_rules_cell.dart';

class MSXJCFuturesTradingRulesList extends ConsumerStatefulWidget {
  const MSXJCFuturesTradingRulesList({
    super.key,
    required this.coinType,
    required this.symbol,
  });

  //
  final MSXKlineMarketType coinType;
  //
  final String symbol;

  @override
  ConsumerState<MSXJCFuturesTradingRulesList> createState() =>
      MSX_JCFuturesTradingRulesListState();
}

class MSX_JCFuturesTradingRulesListState
    extends ConsumerState<MSXJCFuturesTradingRulesList> {
  //
  late MSXKlineMarketType _coinType = widget.coinType;
  // 合约市场配置
  List<MSXFuturesSymbolModel> get _allSymbolList {
    final allSymbolList =
        ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    return allSymbolList;
  }

  //
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: _coinType).notifier);
  }

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  //
  late String _symbol = widget.symbol;
  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _controller = ScrollController(keepScrollOffset: false);
  // 等待加载数据
  late bool _isWaitingLoad = true;
  //
  late MSXRiskFundModel _firstRiskFundModel = MSXRiskFundModel.fromJson({});
  //
  final List<MSXJCTradingRulesModel> _dataArray = [];
  //
  late MSXFuturesSymbolModel _symbolM = MSXFuturesSymbolModel.fromMap({});
  //
  Timer? _countDownTimer;
  bool _fundingLoading = false;
  int _fundingRetryAt = 0;
  //
  late MSXFuturesFundRateModel? _fundRateModel = MSXFuturesFundRateModel.fromMap({});

  @override
  void initState() {
    super.initState();
    initializeRuleData();
    _startTimer();
  }

  @protected
  void initializeRuleData() {
    _initData();
    _refreshData();
  }

  @protected
  DateTime fundingNow() => DateTime.now();

  @protected
  bool get showsFunding => _symbolM.contractType == MSXContractType.PERPETUAL.name;

  @protected
  void updateFundingRow(String text) {
    if (_dataArray.isEmpty) return;
    _dataArray.removeLast();
    _dataArray.add(MSXJCTradingRulesModel(title: context.l10n().funds_rate_time, value: text));
    setState(() {});
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    _refreshController.dispose();
    _controller.dispose();
    _cancelTimer();
  }

  void _initData() {
    setState(() {
      _symbolM = MSXFuturesDataCenter.getSymbolModel(
          coinType: _coinType, symbol: _symbol);
    });
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = 46;
    return MSXKeepAliveWrapper(
      child: _isWaitingLoad
          ? _shimmerWidget()
          : SizedBox(
              height: double.infinity,
              child: Column(
                children: [
                  MSXJCFuturesInforsScreenView(
                    height: screenHeight,
                    coinType: _coinType,
                    symbol: _symbol,
                    coinTypeOnChanged: (coinType) {
                      setState(() async {
                        _coinType = coinType;
                        if (_allSymbolList.isEmpty) {
                          await _refreshAllSymbolList();
                        }
                        final symbol = _allSymbolList.first.symbol;
                        _symbol = symbol;
                        _symbolM = MSXFuturesDataCenter.getSymbolModel(
                            coinType: _coinType, symbol: _symbol);
                        _refreshData();
                      });
                    },
                    symbolOnChanged: (infoItem) {
                      final symbol = infoItem.symbol;
                      _symbol = symbol;
                      _symbolM = MSXFuturesDataCenter.getSymbolModel(
                          coinType: _coinType, symbol: _symbol);
                      _refreshData();
                    },
                  ),
                  const MSXCommonDividerLine(),
                  Expanded(
                      child: Stack(
                    children: [
                      SmartRefresher(
                          enablePullUp: false,
                          enablePullDown: true,
                          onRefresh: () {
                            _refreshData();
                          },
                          onLoading: null,
                          controller: _refreshController,
                          child: ListView.builder(
                              padding: EdgeInsets.only(
                                  bottom: kJCScreenUtil.bottomBarHeight),
                              controller: _controller,
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: _dataArray.length,
                              itemBuilder: _itemBuilder)),
                      MSXJCBackToTopWidget(
                        controller: _controller,
                      ),
                    ],
                  )),
                ],
              ),
            ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final model = _dataArray[index];
    return MSXJCFuturesTradingRulesCell(
      model: model,
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(const MSXJCFuturesTradingRulesCellShimmer());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  void _updateDataArray() {
    _dataArray.clear();
    // 合约面值
    late String contractSize = "--";
    if (_symbolM.underlyingType == "U_BASED") {
      contractSize =
          "${_symbolM.contractSize} ${_symbolM.baseCoin.toUpperCase()}";
    } else {
      contractSize =
          "${_symbolM.contractSize} ${_symbolM.quoteCoin.toUpperCase()}";
    }
    // 最小下单数量
    final minQty = _symbolM.minQty.decimal.scaleString(digits: 0);
    final ordersNumber =
        "$minQty ${context.l10n().flutter_contract_sheet_unit}";
    // 最小价格波动单位
    final fluctuationUnits =
        "${_symbolM.minStepPrice} ${_symbolM.quoteCoin.toUpperCase()}";
    // 限价订单价格上限/下限比例
    var upRate = _symbolM.multiplierUp.toDouble() * 100;
    var downRate = _symbolM.multiplierDown.toDouble() * 100;
    final limitOrderPriceRate = "$upRate% / $downRate%";
    // 最大挂单数量
    final pendingOrdersNumber = _symbolM.maxOpenOrders.toDecimalString()!;
    // 最大条件单挂单数量
    final conditionPendingOrdersNumber =
        _symbolM.maxEntrusts.toDecimalString()!;
    // 价格保护阈值
    var priceProtection = _symbolM.marketTakeBound.toDouble() * 100;
    final priceProtectionThreshold = "$priceProtection%";
    // 价差保护阈值
    var config = MSXFuturesMarketDataRepository.instance.symbol(_coinType, _symbolM.symbol);
    var latestPriceDeviation = (config?.latestPriceDeviation ?? 0.0) * 100;
    final latestPriceDeviationValue = '$latestPriceDeviation%';
    // 强平清算费
    var fees = _symbolM.liquidationFee.toDouble() * 100;
    final liquidationFees = "$fees%";
    //最小名义价值
    String? unit = "";
    if (_symbolM.underlyingType == "U_BASED") {
      unit = _symbolM.quoteCoin.toUpperCase();
    } else {
      unit = _symbolM.baseCoin.toUpperCase();
    }
    final minNominalValue = "${_symbolM.minNotional.toDecimalString()} $unit";
    // 仓位名义价值
    final positionNotional = "${_symbolM.maxNotional.toDecimalString()} $unit";
    // 风险保证金余额
    final riskBalance =
        "${_firstRiskFundModel.amount ?? '0'} ${_symbolM.quoteCoin.toUpperCase()}";
    // 是否是永续合约显示资金费率和结算时间
    final ifShowFeeTime = _symbolM.contractType == MSXContractType.PERPETUAL.name;

    List<MSXJCTradingRulesModel> dataArray = [
      MSXJCTradingRulesModel(
        title: context.l10n().contract_face_value, // "合约面值",
        value: contractSize,
        message: context.l10n().contract_face_value_tip,
      ),
      MSXJCTradingRulesModel(
        title: context.l10n().futures_minimum_order_quantity, // "最小下单数量",
        value: ordersNumber,
        message: context.l10n().futures_minimum_order_quantity_tip,
      ),
      MSXJCTradingRulesModel(
        title: context
            .l10n()
            .futures_minimum_unit_of_price_fluctuation, //"最小价格波动单位",
        value: fluctuationUnits,
        message: context.l10n().futures_minimum_unit_of_price_fluctuation_tip,
      ),
      MSXJCTradingRulesModel(
        title: context
            .l10n()
            .futures_limit_order_price_cap_floor_ratio, // "限价订单价格上限/下限比例",
        value: limitOrderPriceRate,
        message: context.l10n().futures_limit_order_price_cap_floor_ratio_tip,
      ),
      MSXJCTradingRulesModel(
        title: context
            .l10n()
            .futures_maximum_number_of_pending_orders, // "最大挂单数量",
        value: pendingOrdersNumber,
        message: context.l10n().futures_maximum_number_of_pending_orders_tip,
      ),
      MSXJCTradingRulesModel(
        title: context
            .l10n()
            .futures_max_number_pending_orders_conditional, // "最大条件单挂单数量",
        value: conditionPendingOrdersNumber,
        message:
            context.l10n().futures_max_number_pending_orders_conditional_tip,
      ),
      MSXJCTradingRulesModel(
        title:
            context.l10n().market_price_upper_lower_limits, // "市价单价格上限/下限比例",
        value: priceProtectionThreshold,
        message: context.l10n().futures_price_protection_threshold_tip,
      ),
      MSXJCTradingRulesModel(
          title: context.l10n().price_difference_protection_threshold,
          value: latestPriceDeviationValue,
          message: context.l10n().price_difference_protection_threshold_tips),
      MSXJCTradingRulesModel(
        title: context.l10n().futures_liquidation_fees, // "强平清算费",
        value: liquidationFees,
        message: context.l10n().futures_liquidation_fees_tip,
      ),
      MSXJCTradingRulesModel(
        title: context.l10n().futures_minimum_nominal_value, // "最小名义价值",
        value: minNominalValue,
        message: context.l10n().futures_minimum_nominal_value_tip,
      ),
      MSXJCTradingRulesModel(
        title: context.l10n().futures_the_notional_value_position, // "仓位名义价值",
        value: positionNotional,
        message: context.l10n().futures_the_notional_value_position_tip,
      ),
      MSXJCTradingRulesModel(
        title: context.l10n().risk_balance, // "风险保证金余额",
        value: riskBalance,
      ),
    ];

    if (ifShowFeeTime) {
      _getFundRate();
      dataArray.add(
        MSXJCTradingRulesModel(
          title: context.l10n().funds_rate_time, // "资金费率/倒计时",
          value: "--/--",
        ),
      );
    }

    _dataArray.addAll(dataArray);
    setState(() {});
  }

  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _countDownTimer = Timer.periodic(period, (timer) {
      if (!mounted || !showsFunding) return;
      final rate = Decimal.tryParse(_fundRateModel?.fundingRateText ?? '');
      final deadline = _fundRateModel?.nextCollectionTime ?? 0;
      if (rate == null || deadline <= fundingNow().millisecondsSinceEpoch) {
        unawaited(refreshFundingRate());
      }
      if (rate == null || deadline <= 0) return;
      final percent = (rate * Decimal.fromInt(100)).shift(4).truncate().shift(-4);
      final seconds = ((deadline - fundingNow().millisecondsSinceEpoch) ~/ 1000).clamp(0, 2147483647);
      updateFundingRow('${percent.toStringAsFixed(4)}%/${getHHmmss(seconds)}');
    });
  }

  void _cancelTimer() {
    if (_countDownTimer != null) {
      _countDownTimer?.cancel();
      _countDownTimer = null;
    }
  }

  void _refreshData() {
    MSXLoading.show();
    final infoItem =
        _allSymbolList.lastWhere((element) => element.symbol == _symbol);
    final symbol = infoItem.symbol;
    _apiServer
        .getContractRiskBalanceList(
      symbol: symbol,
    )
        .then((value) {
      MSXLoading.dismiss();
      _finishLoad();
      setState(() {
        _isWaitingLoad = false;
      });
      if (value != null) {
        var valueItems = value.items ?? [];
        _firstRiskFundModel = valueItems.first as MSXRiskFundModel;
      }
      _updateDataArray();
    }).onError((error, stackTrace) {
      _updateDataArray();
    });
  }

  @protected
  Future<MSXFuturesFundRateModel> requestFundingRate() =>
      _apiServer.symbolFundRate(symbol: _symbol);

  // 规则列表沿用自己的周期定时器，不使用交易页倒计时。
  void _getFundRate() => unawaited(refreshFundingRate());

  @protected
  Future<void> refreshFundingRate() async {
    if (!mounted || _fundingLoading || fundingNow().millisecondsSinceEpoch < _fundingRetryAt) return;
    _fundingLoading = true;
    final symbol = _symbol;
    try {
      final value = await requestFundingRate();
      if (mounted && symbol == _symbol && value.symbol == symbol && value.nextCollectionTime > 0) {
        _fundRateModel = value;
      }
    } catch (error) {
      logger.w('Trading rules funding refresh failed: error=${error.runtimeType}');
    } finally {
      _fundingLoading = false;
      _fundingRetryAt = fundingNow().millisecondsSinceEpoch + 2000;
    }
  }

  // 刷新所有交易对列表
  Future<bool> _refreshAllSymbolList({bool noCache = false}) async {
    // 模拟盘数据
    if (_coinType.isDemoFutures()) {
      var list = await MSXFuturesCoreRepository().getMarketConfigList(_coinType, noCache: noCache);
      if (list.isEmpty) {
        return false;
      }
      if (!mounted) return false;
      _stateNotifier.updateAllSymbolList(list);
      return true;
    } else {
      // 实盘数据
      var list = await (MSXFuturesCoreRepository().getMarketConfigList(_coinType, noCache: noCache))
          .timeout(
        const Duration(seconds: 5),
      );
      if (!mounted) return false;
      _stateNotifier.updateAllSymbolList(list);
      return false;
    }
  }
}
