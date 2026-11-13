import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_single_fund_rate_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'dart:async';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart';
import 'package:msx/msx_futures/msx_information/msx_futures_k_line_information.dart';

class MSXFuturesInformationTabPageTradingRules extends StatefulWidget {
  final bool showSelect;
  final String symbol;
  final String futuresTypeApi;
  final MSXFuturesInformationController? controller;

  const MSXFuturesInformationTabPageTradingRules({
    Key? key,
    required this.showSelect,
    required this.symbol,
    required this.futuresTypeApi,
    this.controller,
  }) : super(key: key);

  @override
  State<MSXFuturesInformationTabPageTradingRules> createState() =>
      MSX_FuturesInformationTabPageTradingRules();
}

class MSX_FuturesInformationTabPageTradingRules
    extends State<MSXFuturesInformationTabPageTradingRules> {
  MSX_FuturesInformationTabPageTradingRules();

  //合约面值
  late String contractSize = "";

  //最小下单数量
  late String ordersNumber = "";

  //最小价格波动单位
  late String fluctuationUnits = "";

  //限价订单价格上限/下限比例
  late String limitOrderPriceRate = "";

  //最大挂单数量
  late String pendingOrdersNumber = "";

  //最大条件单挂单数量
  late String conditionPendingOrdersNumber = "";

  //市价单价格上限/下限比例
  late String priceProtectionThreshold = "";

  //价差保护阈值
  late String priceDifferenceProtectionThreshold = "";

  //强平清算费
  late String liquidationFees = "";

  //最小名义价值
  late String minNominalValue = "";

  //仓位名义价值
  late String positionNotional = "";

  //风险保证金余额
  late String riskBalance = "";

  //是否显示资金费率和倒计时
  late bool ifShowFeeTime = false;

  //资金费率
  late String fundsRateTime = "--/--";

  final GlobalKey _key0 = GlobalKey();
  final GlobalKey _key1 = GlobalKey();
  final GlobalKey _key2 = GlobalKey();
  final GlobalKey _key3 = GlobalKey();
  final GlobalKey _key4 = GlobalKey();
  final GlobalKey _key5 = GlobalKey();
  final GlobalKey _key6 = GlobalKey();
  final GlobalKey _key7 = GlobalKey();
  final GlobalKey _key8 = GlobalKey();
  final GlobalKey _key9 = GlobalKey();
  final GlobalKey _key10 = GlobalKey();

  double? _width0 = 0.0;
  double? _width1 = 0.0;
  double? _width2 = 0.0;
  double? _width3 = 0.0;
  double? _width4 = 0.0;
  double? _width5 = 0.0;
  double? _width6 = 0.0;
  double? _width7 = 0.0;
  double? _width8 = 0.0;
  double? _width9 = 0.0;
  double? _width10 = 0.0;

  Timer? countDownTimer;
  Timer? _fundingRefreshTimer;
  int _fundingGeneration = 0;
  Future<void>? _pendingFunding;
  late String _symbol;
  late String _futuresTypeApi;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _getWidth();
    });
    _symbol = widget.symbol;
    _futuresTypeApi = widget.futuresTypeApi;
    loadRuleData();
    widget.controller?.addListener(_onSymbolChanged);
  }

  @protected
  void loadRuleData() {
    _getSymbolInfo();
    loadRiskFund();
  }

  void _onSymbolChanged() {
    if (!mounted) return;
    final symbol = widget.controller?.symbol;
    final api = widget.controller?.futuresTypeApi;
    if (symbol == null || api == null) return;
    _fundingGeneration++;
    _pendingFunding = null;
    countDownTimer?.cancel();
    _fundingRefreshTimer?.cancel();
    setState(() {
      _symbol = symbol;
      _futuresTypeApi = api;
      fundsRateTime = '--/--';
      ifShowFeeTime = false;
    });
    loadRuleData();
  }

  @override
  void dispose() {
    _fundingGeneration++;
    widget.controller?.removeListener(_onSymbolChanged);
    countDownTimer?.cancel();
    _fundingRefreshTimer?.cancel();
    super.dispose();
  }

  void _getWidth() {
    setState(() {
      _width0 = _key0.currentContext?.size?.width;
      _width1 = _key1.currentContext?.size?.width;
      _width2 = _key2.currentContext?.size?.width;
      _width3 = _key3.currentContext?.size?.width;
      _width4 = _key4.currentContext?.size?.width;
      _width5 = _key5.currentContext?.size?.width;
      _width6 = _key6.currentContext?.size?.width;
      _width7 = _key7.currentContext?.size?.width;
      _width8 = _key8.currentContext?.size?.width;
      _width9 = _key9.currentContext?.size?.width;
      _width10 = _key10.currentContext?.size?.width;
    });
  }

  @protected
  void loadRiskFund() async {
    MSXFuturesInformationRepository()
        .getRiskFundList(
            futuresTypeApi: _futuresTypeApi, symbol: _symbol, id: null)
        .then((value) {
      //处理数据
      if (value != null && value.items != null && value.items!.isNotEmpty) {
        setState(() {
          riskBalance =
              "${value.items?[0]?.amount} ${value.items?[0]?.coin?.toUpperCase()}";
        });
      } else {
        setState(() {
          riskBalance = "--";
        });
      }
    }).onError((error, stackTrace) {});
  }

  @protected
  Future<MSXFuturesSymbolModel?> requestSymbolInfo(String symbol, String api) =>
      MSXFuturesMarketDataRepository.instance.resolve(
          MSXFuturesMarketDataRepository.marketForApi(api), symbol);

  // 信息页独立解析市场配置；切换币对/市场或销毁后不应用旧结果。
  void _getSymbolInfo() async {
    final requestedSymbol = _symbol;
    final requestedApi = _futuresTypeApi;
    MSXFuturesSymbolModel? infoBean;
    try {
      infoBean = await requestSymbolInfo(requestedSymbol, requestedApi);
    } catch (error) {
      logger.w('Futures information config unavailable: error=${error.runtimeType}');
      return;
    }
    if (!mounted || requestedSymbol != _symbol || requestedApi != _futuresTypeApi) return;

    setState(() {
      if (infoBean != null) {
        //合约面值
        if (infoBean.underlyingType == "U_BASED") {
          contractSize =
              "${infoBean.contractSize} ${infoBean.baseCoin.toUpperCase()}";
        } else {
          contractSize =
              "${infoBean.contractSize} ${infoBean.quoteCoin.toUpperCase()}";
        }
        //最小下单数量
        ordersNumber = "${infoBean.minQty}";
        //最小价格波动单位
        fluctuationUnits =
            "${infoBean.minStepPrice.toDecimalString()} ${infoBean.quoteCoin.toUpperCase()}";

        //限价订单价格上限/下限比例
        final upRate =
            Decimal.parse('${infoBean.multiplierUp}') * Decimal.fromInt(100);
        final downRate =
            Decimal.parse('${infoBean.multiplierDown}') * Decimal.fromInt(100);
        limitOrderPriceRate = "$upRate% / $downRate%";
        //最大挂单数量
        pendingOrdersNumber = infoBean.maxOpenOrders.toDecimalString()!;
        //最大条件单挂单数量
        conditionPendingOrdersNumber = infoBean.maxEntrusts.toDecimalString()!;
        //市价单价格上限/下限比例
        final priceProtection =
            Decimal.parse('${infoBean.marketTakeBound}') * Decimal.fromInt(100);
        priceProtectionThreshold = "$priceProtection%";
        //价差保护阈值
        final priceDifferenceProtectionThresholdValue =
            Decimal.parse('${infoBean.latestPriceDeviation}') * Decimal.fromInt(100);
        priceDifferenceProtectionThreshold =
            "$priceDifferenceProtectionThresholdValue%";
        //强平清算费
        final fees = Decimal.parse(infoBean.liquidationFee) * Decimal.fromInt(100);
        liquidationFees = "$fees%";
        //最小名义价值
        String? unit = "";
        if (infoBean.underlyingType == "U_BASED") {
          unit = infoBean.quoteCoin.toUpperCase();
        } else {
          unit = infoBean.baseCoin.toUpperCase();
        }
        minNominalValue = "${infoBean.minNotional.toDecimalString()}  $unit";
        //仓位名义价值
        positionNotional = "${infoBean.maxNotional.toDecimalString()}  $unit";
        //是否是永续合约显示资金费率和结算时间
        if (infoBean.contractType == MSXContractType.PERPETUAL.name) {
          ifShowFeeTime = true;
        } else {
          ifShowFeeTime = false;
        }
      }
    });
    if (ifShowFeeTime) {
      getFundRate();
    }
  }

  @protected
  DateTime fundingNow() => DateTime.now();

  @protected
  Future<MSXFundingSingleRatesModel?> requestFundingRate() =>
      MSXFuturesInformationRepository().getFundRate(
        futuresTypeApi: _futuresTypeApi, symbol: _symbol);

  // 信息页恢复独立定时器，不引用交易页倒计时；保留监听释放与旧响应保护。
  Future<void> getFundRate() {
    final existing = _pendingFunding;
    if (existing != null) return existing;
    late final Future<void> pending;
    pending = _loadFundRate().whenComplete(() {
      if (identical(_pendingFunding, pending)) _pendingFunding = null;
    });
    _pendingFunding = pending;
    return pending;
  }

  Future<void> _loadFundRate() async {
    final generation = ++_fundingGeneration;
    countDownTimer?.cancel();
    _fundingRefreshTimer?.cancel();
    try {
      final value = await requestFundingRate();
      if (!mounted || generation != _fundingGeneration) return;
      final rate = Decimal.tryParse(value?.fundingRateText ?? '');
      final deadline = value?.nextCollectionTime ?? 0;
      if (rate == null || deadline <= 0 || value?.symbol != _symbol) {
        setState(() => fundsRateTime = '--/--');
        _scheduleFundingRefresh(2000, generation);
        return;
      }
      final percentage = (rate * Decimal.fromInt(100)).shift(4).truncate().shift(-4);
      void update() {
        if (!mounted || generation != _fundingGeneration) return;
        final seconds = ((deadline - fundingNow().millisecondsSinceEpoch) ~/ 1000).clamp(0, 2147483647);
        setState(() => fundsRateTime = '${percentage.toStringAsFixed(4)}%/${getHHmmss(seconds)}');
      }
      update();
      countDownTimer = Timer.periodic(const Duration(seconds: 1), (_) => update());
      final remaining = deadline - fundingNow().millisecondsSinceEpoch;
      _scheduleFundingRefresh(remaining > 0 ? remaining : 2000, generation);
    } catch (error) {
      logger.w('Information funding refresh failed: error=${error.runtimeType}');
      _scheduleFundingRefresh(2000, generation);
    }
  }

  void _scheduleFundingRefresh(int delay, int generation) {
    if (!mounted || generation != _fundingGeneration) return;
    _fundingRefreshTimer?.cancel();
    _fundingRefreshTimer = Timer(Duration(milliseconds: delay), () {
      if (mounted && generation == _fundingGeneration) unawaited(getFundRate());
    });
  }
  void showDiaLog(String contentText) {
    showCommonTipsBottomSheetDialog(
        context,
        title: context.l10n().hint,
        content: contentText,
        btnText: context.l10n().confirm,
        useInverseButtonStyle: true);
  }

  //虚线下划线文案提示
  Widget underLineText(
      {required String content,
        required String title,
        required GlobalKey key,
        required double? width,
        bool isUnderLine = true}) {
    return InkWell(
      onTap: () {
        showDiaLog(content);
      },
      child: Container(
        decoration: isUnderLine ? BoxDecoration(
          border: RDottedLineBorder(
            dottedLength: 2,
            dottedSpace: 2,
            bottom: BorderSide(
              color: context.cvColors().textSecond,
            ),
          ),
        ) : null,
        child: Text(
            textAlign: TextAlign.left,
            key: key,
            title,
            softWrap: true,
            style: context.cvColors().textSecond.s14W400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return SingleChildScrollView(
      child: Container(
        padding:
            const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 16),
        child: Column(children: [
          if (widget.showSelect) _selectBox(context),
          //交易规则内容
          SizedBox(
              child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content: context.l10n().contract_face_value_tip,
                          title: context.l10n().contract_face_value,
                          key: _key0,
                          width: _width0)),
                  Expanded(
                    child: Text(contractSize,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  )
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content: context
                              .l10n()
                              .futures_minimum_order_quantity_tip,
                          title:
                              context.l10n().futures_minimum_order_quantity,
                          key: _key1,
                          width: _width1)),
                  Expanded(
                    child: Text(
                        '$ordersNumber ${context.l10n().flutter_contract_sheet_unit}',
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  )
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content: context
                              .l10n()
                              .futures_minimum_unit_of_price_fluctuation_tip,
                          title: context
                              .l10n()
                              .futures_minimum_unit_of_price_fluctuation,
                          key: _key2,
                          width: _width2)),
                  Expanded(
                    child: Text(fluctuationUnits,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  )
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      width: 200,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: underLineText(
                            content: context
                                .l10n()
                                .futures_limit_order_price_cap_floor_ratio_tip,
                            title: context
                                .l10n()
                                .futures_limit_order_price_cap_floor_ratio,
                            key: _key3,
                            width: _width3),
                      )),
                  Expanded(
                    child: Text(limitOrderPriceRate,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      width: 200,
                      child: Align(
                          alignment: Alignment.topLeft,
                          child: underLineText(
                              content: context
                                  .l10n()
                                  .futures_maximum_number_of_pending_orders_tip,
                              title: context
                                  .l10n()
                                  .futures_maximum_number_of_pending_orders,
                              key: _key4,
                              width: _width4))),
                  Expanded(
                    child: Text(pendingOrdersNumber,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      width: 200,
                      child: Align(
                          alignment: Alignment.topLeft,
                          child: underLineText(
                              content: context
                                  .l10n()
                                  .futures_max_number_pending_orders_conditional_tip,
                              title: context
                                  .l10n()
                                  .futures_max_number_pending_orders_conditional,
                              key: _key5,
                              width: _width5))),
                  Expanded(
                    child: Text(conditionPendingOrdersNumber,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content: context
                              .l10n()
                              .futures_price_protection_threshold_tip,
                          title:
                              context.l10n().market_price_upper_lower_limits,
                          key: _key6,
                          width: _width6)),
                  Expanded(
                    child: Text(priceProtectionThreshold,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content: context
                              .l10n()
                              .price_difference_protection_threshold_tips,
                          title: context
                              .l10n()
                              .price_difference_protection_threshold,
                          key: _key7,
                          width: _width7)),
                  Expanded(
                    child: Text(priceDifferenceProtectionThreshold,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content:
                              context.l10n().futures_liquidation_fees_tip,
                          title: context.l10n().futures_liquidation_fees,
                          key: _key8,
                          width: _width8)),
                  Expanded(
                    child: Text(liquidationFees,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content: context
                              .l10n()
                              .futures_minimum_nominal_value_tip,
                          title: context.l10n().futures_minimum_nominal_value,
                          key: _key9,
                          width: _width9)),
                  Expanded(
                    child: Text(minNominalValue,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                      child: underLineText(
                          content: context
                              .l10n()
                              .futures_the_notional_value_position_tip,
                          title: context
                              .l10n()
                              .futures_the_notional_value_position,
                          key: _key10,
                          width: _width10)),
                  Expanded(
                    child: Text(positionNotional,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context.l10n().risk_balance,
                      style: context.cvColors().textSecond.s14W400),
                  Expanded(
                    child: Text(riskBalance,
                        textAlign: TextAlign.right,
                        style: context.cvColors().textFirst.s14W500),
                  ),
                ],
              ),
              const SizedBox(
                height: 22,
              ),
              if (ifShowFeeTime)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.l10n().funds_rate_time,
                        style: context.cvColors().textSecond.s14W400),
                    Expanded(
                      child: Text(fundsRateTime,
                          textAlign: TextAlign.right,
                          style: context.cvColors().textFirst.s14W500),
                    ),
                  ],
                ),
            ],
          ))
        ]),
      ),
    );
  }
}

//选择条件
Widget _selectBox(BuildContext context) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      //合约类型
      SizedBox(
          child: SizedBox(
        child: Text("333", style: context.h3()),
      )),
      //合约市场
      SizedBox(
          child: SizedBox(
        child: Text("444", style: context.h3()),
      )),
    ],
  );
}
