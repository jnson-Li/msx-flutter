import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_extension/msx_futures_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_fee_display.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_futures_tradeinfo.dart';

class MSXJCFuturesHistoryLimitDetail extends ConsumerStatefulWidget {
  const MSXJCFuturesHistoryLimitDetail({
    super.key,
    required this.coinType,
    required this.welfareAccount,
    required this.orderModel,
    required this.entrustTabType,
  });

  final MSXKlineMarketType coinType;

  //
  final bool welfareAccount;

  //
  final MSXFuturesOrderModel orderModel;

  //
  final MSXFuturesEntrustTabType entrustTabType;

  @override
  ConsumerState<MSXJCFuturesHistoryLimitDetail> createState() =>
      MSX_JCFuturesHistoryLimitDetailState();
}

class MSX_JCFuturesHistoryLimitDetailState
    extends ConsumerState<MSXJCFuturesHistoryLimitDetail> {
  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  //
  late MSXUnitType _unitType = MSXUnitType.cont;

  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }

  //
  late MSXFuturesSymbolModel? _symbolModel;

  //
  int get _maxF {
    return MSXFuturesDataCenter.getCountPrecision(
        coinType: _coinType, symbolM: _symbolModel!);
  }

  int get _pricePrecision {
    return _symbolModel!.pricePrecision;
  }

  //
  int get _feeLength {
    if (_symbolModel == null) {
      return 0;
    }
    return _coinType.isUBased
        ? _symbolModel!.quoteCoinDisplayPrecision
        : _symbolModel!.baseCoinDisplayPrecision;
  }

  //
  String get _priceUnit {
    return _symbolModel!.priceUnit;
  }

  //
  String get _unitText {
    return _coinType.amountsUnit(
        ref: ref, unitType: _unitType, symbolModel: _symbolModel);
  }

  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  //
  final _refreshController = RefreshController(initialRefresh: false);

  //
  final _searchController = TextEditingController();

  //
  final _controller = ScrollController(keepScrollOffset: false);

  //
  // 记录最后成功加载的页码，失败不推进，下一次加载可重试同一页。
  int _currentPage = 0;
  Future<void>? _tradeRequest;
  bool _isTradeRefresh = false;
  bool _pendingTradeRefresh = false;

  //
  late bool _hasNextPage = true;

  // 数据源数组
  final List<MSXJCFuturesTradeInfo> _tradeInfors = [];
  //
  int get _itemCount {
    if (widget.entrustTabType == MSXFuturesEntrustTabType.plan) {
      return 3;
    }
    if (_tradeInfors.isEmpty) {
      return 5;
    }
    return _tradeInfors.length + 4;
  }

  // // 手续费
  late String _totalFee = "--";
  // 订单状态
  MSXJCOrderState? _orderState;

  @override
  void initState() {
    super.initState();
    _initData();
    _refreshData();
  }

  @override
  void dispose() {
    _pendingTradeRefresh = false;
    _refreshController.dispose();
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _initData() {
    _orderState = MSXJCOrderState.fromValue(_orderModel.state);
    if (widget.entrustTabType == MSXFuturesEntrustTabType.liqEntrust) {
      _orderState = MSXJCOrderState.FILLED;
    }
    //
    final symbolModel = MSXFuturesMarketDataRepository.instance.symbol(_coinType, widget.orderModel.symbol);
    setState(() {
      _symbolModel = symbolModel;
    });


    final value = MSXMMKVUtil.getInt(widget.coinType.appLocalKey);
    final defaultUnit =
    widget.coinType.isUBased ? MSXUnitType.amount : MSXUnitType.cont;
    MSXUnitType unitType = MSXUnitType.fromInt(value, defaultUnit: defaultUnit);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _unitType = unitType;
        });
      }
    });



    setState(() {
      _totalFee = _orderModel.totalFee;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: MSXJCAppBar(
        title: context.l10n().spot_order_details, // "订单详情",
      ),
      body: SmartRefresher(
        enablePullUp: _hasNextPage,
        enablePullDown: true,
        onRefresh: () {
          _refreshData(isRefresh: true);
        },
        onLoading: () {
          _refreshData(isRefresh: false);
        },
        controller: _refreshController,
        child: ListView.builder(
            padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
            controller: _controller,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: _itemCount,
            itemBuilder: _itemBuilder),
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (index == 0) {
      return Column(
        children: [
          _headerWidget(),
          spaceLineView(context: context, height: 0.5),
        ],
      );
    } else if (index == 1) {
      return Column(
        children: [
          _firstSection(),
          spaceLineView(context: context, height: 0.5),
        ],
      );
    } else if (index == 2) {
      return Column(
        children: [
          widget.entrustTabType == MSXFuturesEntrustTabType.plan
              ? _planSecondSection()
              : _secondSection(),
          spaceLineView(context: context, height: 0.5),
          widget.entrustTabType == MSXFuturesEntrustTabType.plan
              ? cellSpace(height: kJCScreenUtil.screenWidth / 2)
              : const SizedBox(),
        ],
      );
    } else if (index == 3) {
      //
      return widget.entrustTabType == MSXFuturesEntrustTabType.plan
          ? const SizedBox()
          : Container(
              color: context.cvColors().bgFirst,
              padding: const EdgeInsets.only(
                  top: 30, bottom: 0, left: 16, right: 16),
              child: Text(
                context.l10n().spot_traded_details, // "成交详情",
                textAlign: TextAlign.left,
                style: context.h7().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
              ),
            );
    } else {
      if (_tradeInfors.isEmpty) {
        return const MSXEmptyDataWidget(top: 60, bottom: 60);
      }
      final tradeInfoIndex = index - 4;
      return Column(
        children: [
          _thirdSection(
            tradeInfoIndex: tradeInfoIndex,
            tradeInfo: _tradeInfors[tradeInfoIndex],
          ),
        ],
      );
    }
  }

  Widget _headerWidget() {
    // BTCUSDT 永续
    final title = _symbolModel!.singleShowName(context);
    return Container(
      width: kJCScreenUtil.screenWidth,
      padding: const EdgeInsets.only(top: 20, bottom: 20),
      color: context.cvColors().bgFirst,
      child: Column(
        children: [
          Text(
            title,
            style: context.font28().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500,
                  height: 40 / 29,
                ),
          ),
          const SizedBox(
            height: 4,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Visibility(
                visible: _orderState?.iconPath().isNotNullOrEmpty ?? false,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: SvgPicture.asset(
                    _orderState?.iconPath() ?? "",
                  ),
                ),
              ),
              Text(
                _orderState?.title(context) ?? "",
                textAlign: TextAlign.center,
                style: context.font13().copyWith(
                      color: _orderState?.titleColor(context),
                      fontWeight: FontWeight.w500,
                      height: 18 / 13,
                    ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _firstSection() {
    late String orderId = "${_orderModel.id}";
    if (_orderModel.id == 0 && _orderModel.entrustId.isNotNullOrEmpty) {
      orderId = _orderModel.entrustId;
    }
    // "限价/平多"
    late String typeTitle = _orderModel.getTypeSideText(context);
    // 颜色
    final typeColor = _orderModel.getSideColor(context);
    // 成交数量/数量(张) 5/5
    final amounts = _filledAmounts();
    // 数量单位与页面使用的数量换算模式一致，预测合约沿用 USDT。
    final amountsUnit = _symbolModel!.contractType == "PREDICT"
        ? "USDT"
        : _unitText;
    //
    final prices = _avgPriceList();
    List<Widget> children = [];

    children.addAll([
      cellWithBorder(
          context: context,
          title: context.l10n().wallet_fiat_order_id, //"订单号",
          values: [orderId],
          copyOnTap: () {
            Clipboard.setData(ClipboardData(text: orderId));
            XCMToast.success(context.l10n().copy_success);
          }),
      cellSpace(),
      cellWithBorder(
          context: context,
          title: context.l10n().type, //"类型",
          values: [typeTitle],
          valueColors: [typeColor]),
      cellSpace(),
    ]);

    if (widget.entrustTabType == MSXFuturesEntrustTabType.plan) {
      // 用来计算委托量的委托价格
      String price = _orderModel.price;
      // 只有计划委托的时候才判断是不是市价
      bool isMarketPrice = _orderModel.entrustType.contains("MARKET");
      if (isMarketPrice) {
        // 如果是市价，用stopPrice计算委托数量
        price = _orderModel.stopPrice;
        // price = MSXFuturesDataCenter.getMathPrice(coinType: _coinType, symbol: _orderModel.symbol, priceType: MSXJCCoinSelectedPrice.NEW);
      }
      // 持仓数量, 张转为对应单位的数量
      final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.origQty.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      final origQtyValue = origQtyAmount.decimal == 0.decimal
          ? "--"
          : origQtyAmount.quantityFormat(digits: _maxF);
      String entrustPrice = "--";
      final priceDecimal = _orderModel.price.decimal;
      if (widget.entrustTabType == MSXFuturesEntrustTabType.plan &&
          _orderModel.entrustType.contains("MARKET")) {
        entrustPrice = context.l10n().market_price;
      } else if (priceDecimal > 0.decimal) {
        entrustPrice = priceDecimal.formatString(digits: _pricePrecision);
      }
      // 价格类型
      final priceTypeText = _orderModel.coinSelectedPrice.title(context);
      final typePrice = _orderModel.typePrice(ref, _coinType);
      final sign = _orderModel.stopPrice.decimal >= typePrice ? "≥" : "≤";
      final stopPrice =
          _orderModel.stopPrice.decimal.formatString(digits: _pricePrecision);

      // 计划委托
      children.addAll([
        cellWithBorder(
          context: context,
          title: context.l10n().futures_trust_amount, //"委托量",
          values: [origQtyValue, " $amountsUnit"],
        ),
        cellSpace(),
        cellWithBorder(
          context: context,
          title: context.l10n().txt_entrust_price_title, //"委托价",
          values: [entrustPrice, if (!isMarketPrice) " $_priceUnit"],
        ),
        cellSpace(),
        cellWithBorder(
          context: context,
          title: context.l10n().futures_trigger_price, //"触发价",
          values: ["$priceTypeText$sign$stopPrice $_priceUnit"],
        ),
        cellSpace(),
      ]);
    } else {
      children.addAll([
        cellWithBorder(
            context: context,
            title: context.l10n().futures_filled_amount, // "成交数量/数量(张)",
            values: [
              amounts.first,
              " / ",
              amounts.second,
              " $amountsUnit"
            ],
            valueColors: [
              context.cvColors().textFirst,
              context.cvColors().textDisable,
              context.cvColors().textDisable,
              context.cvColors().textFirst
            ]),
        cellSpace(),
        cellWithBorder(
            context: context,
            title: context.l10n().spot_avg_price, // "均价/价格",
            values: [
              prices.first,
              " / ",
              prices.second,
              " $_priceUnit"
            ],
            valueColors: [
              context.cvColors().textFirst,
              context.cvColors().textDisable,
              context.cvColors().textDisable,
              context.cvColors().textFirst
            ]),
      ]);
    }

    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(top: 16, bottom: 16, left: 20, right: 20),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _secondSection() {
    //
    String realizedPL = "--";
    if (_orderModel.closeProfit.isNotNullOrEmpty) {
      realizedPL = _orderModel.closeProfit.decimal.formatString(digits: 8);
    }
    final createdTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));
    final updatedTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.updatedTime));

    bool showUnderLine = ((_orderModel.couponAmount?.decimal ?? Decimal.zero) +
            (_orderModel.bonusAmount?.decimal ?? Decimal.zero)) >
        Decimal.zero;
    var alertContent = '';
    if ((_orderModel.couponAmount?.decimal ?? Decimal.zero) > Decimal.zero) {
      alertContent =
          '${context.l10n().flutter_wallet_deductions}: ${_orderModel.couponAmount ?? '--'}${_symbolModel?.quoteCoin.toUpperCase()}';
    }
    if ((_orderModel.bonusAmount?.decimal ?? Decimal.zero) > Decimal.zero) {
      final bonusStr =
          '${context.l10n().welfare_center_coupon_name}: ${_orderModel.bonusAmount ?? '--'}${_symbolModel?.quoteCoin.toUpperCase()}';
      if (alertContent.isNotNullOrBlank) {
        alertContent = '$alertContent\n';
      }
      alertContent = alertContent + bonusStr;
    }

    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(top: 16, bottom: 16, left: 16, right: 16),
      child: Column(
        children: [
          cellWithBorder(
              context: context,
              title: context.l10n().fee, // "手续费",
              values: [
                formatFuturesOrderFee(
                  order: _orderModel,
                  fallbackText: "$_totalFee ${_symbolModel!.coinUnit}",
                ),
              ],
              showUnderLine: showUnderLine,
              alertContent: alertContent),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().realized_pnl, // "平仓盈亏",
            values: ["$realizedPL ${_symbolModel!.coinUnit}"],
          ),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().futures_delegate_type, // "委托类型",
            values: [_orderModel.sourceTypeValue(context)],
          ),
          cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().finance_create_time, // "创建时间",
            values: [createdTime],
          ),
          // cellSpace(),
          cellWithBorder(
            context: context,
            title: context.l10n().spot_update_time, // "更新时间",
            values: [updatedTime],
          ),
        ],
      ),
    );
  }

  // 计划委托的
  Widget _planSecondSection() {
    // 计划委托的
    final executedQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: _coinType.isUBased,
      zhang: _orderModel.executedQty.decimal,
      par: _symbolModel!.contractSize.toString(),
      price: _orderModel.avgPrice,
      lever: _orderModel.leverage,
    );
    String executedQtyText = executedQtyAmount.decimal == 0.decimal
        ? "--"
        : executedQtyAmount.quantityFormat(digits: _maxF);
    executedQtyText = "$executedQtyText $_unitText";
    //
    String avgPriceText = "-- $_priceUnit";
    if (_orderModel.avgPrice.isNotNullOrEmpty) {
      avgPriceText =
          _orderModel.avgPrice.decimal.formatString(digits: _pricePrecision);
      avgPriceText = "$avgPriceText $_priceUnit";
    }
    //
    final createdTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));
    final updatedTime = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(_orderModel.updatedTime));

    List<Widget> childrens = [];
    childrens.addAll([
      cellTitleValue(
          context: context,
          title: context.l10n().transaction_quantity, // "成交数量",
          value: executedQtyText),
      cellSpace(height: 20),
      cellTitleValue(
        context: context,
        title: context.l10n().average_transaction_price, // "成交均价",
        value: avgPriceText,
      ),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().finance_create_time, // "创建时间",
          value: createdTime),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().spot_update_time, // "更新时间",
          value: updatedTime),
    ]);
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(top: 20, bottom: 20, left: 16, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: childrens,
      ),
    );
  }

  Widget _thirdSection({
    required int tradeInfoIndex,
    required MSXJCFuturesTradeInfo tradeInfo,
  }) {
    final timestamp = _defaultDft
        .format(DateTime.fromMillisecondsSinceEpoch(tradeInfo.timestamp ?? 0));
    //
    final amounts = _finalAmount(qty: "${tradeInfo.quantity ?? 0}", price: "${tradeInfo.price ?? 0}");
    //
    final price =
        "${tradeInfo.price}".decimal.formatString(digits: _pricePrecision);
    final fees = formatFuturesFee(
      fallbackText: "${tradeInfo.fee} ${_symbolModel!.coinUnit}",
      deductFee: tradeInfo.deductFee,
      deductCoin: tradeInfo.deductCoin,
    );

    bool showUnderLine = ((tradeInfo.couponDeductFee?.decimal ?? Decimal.zero) +
            (tradeInfo.bonusDeductFee?.decimal ?? Decimal.zero)) >
        Decimal.zero;
    var alertContent = '';
    if ((tradeInfo.couponDeductFee?.decimal ?? Decimal.zero) > Decimal.zero) {
      alertContent =
          '${context.l10n().flutter_wallet_deductions}: ${tradeInfo.couponDeductFee ?? '--'}${_symbolModel?.quoteCoin.toUpperCase()}';
    }
    if ((tradeInfo.bonusDeductFee?.decimal ?? Decimal.zero) > Decimal.zero) {
      final bonusStr =
          '${context.l10n().welfare_center_coupon_name}: ${tradeInfo.bonusDeductFee ?? '--'}${_symbolModel?.quoteCoin.toUpperCase()}';
      if (alertContent.isNotNullOrBlank) {
        alertContent = '$alertContent\n';
      }
      alertContent = alertContent + bonusStr;
    }

    List<Widget> childrens = [];
    childrens.addAll([
      cellTitleValue(
          context: context,
          title: context.l10n().copytrade_date_time, // "日期",
          value: timestamp),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().wallet_fiat_deposit_amount, // "数量",
          value: amounts),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().price, // "价格",
          value: "$price $_priceUnit"),
      cellSpace(height: 20),
      cellTitleValue(
          context: context,
          title: context.l10n().fee_softnote, // "手续费",
          showUnderLine: showUnderLine,
          alertContent: alertContent,
          value: fees),
      cellSpace(height: 20),
      cellTitleValue(
        context: context,
        title: context.l10n().spot_role, // "角色",
        value: tradeInfo.takerMaker?.toUpperCase() ?? "--",
      ),
    ]);
    return Column(
      children: [
        tradeInfoIndex == 0
            ? Container(
                color: context.cvColors().bgFirst,
                height: 10,
              )
            : const SizedBox(),
        Container(
          color: context.cvColors().bgFirst,
          padding:
              const EdgeInsets.only(top: 20, bottom: 20, left: 16, right: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: childrens,
          ),
        ),
        spaceLineView(context: context, height: 0.5),
        tradeInfoIndex != (_tradeInfors.length - 1)
            ? const SizedBox()
            : cellSpace(height: kJCScreenUtil.screenWidth / 2),
      ],
    );
  }

  List<String> _filledAmounts() {
    String origQtyValue = "0.0";
    String executedQtyValue = "0.0";
    String price = _orderModel.quantityDisplayPrice;
    if (widget.entrustTabType == MSXFuturesEntrustTabType.takeover) {
      price = _orderModel.markPrice;
      final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.positionSize.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
      //
      final executedQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.positionSize.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      executedQtyValue = executedQtyAmount.quantityFormat(digits: _maxF);
    } else {
      // 持仓数量, 张转为对应单位的数量
      final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.origQty.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
      //
      final executedQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType,
        isUBased: _coinType.isUBased,
        zhang: _orderModel.executedQty.decimal,
        par: _symbolModel!.contractSize.toString(),
        price: price,
        lever: _orderModel.leverage,
      );
      executedQtyValue = executedQtyAmount.quantityFormat(digits: _maxF);
    }
    return [executedQtyValue, origQtyValue];
  }

  List<String> _avgPriceList() {
    String avgPrice = "--";
    String price = "--";
    if (widget.entrustTabType == MSXFuturesEntrustTabType.liqEntrust) {
      if (_orderModel.markPrice.isNotNullOrEmpty) {
        avgPrice =
            _orderModel.markPrice.decimal.formatString(digits: _pricePrecision);
      }
      if (_orderModel.markPrice.isNotNullOrEmpty) {
        price =
            _orderModel.markPrice.decimal.formatString(digits: _pricePrecision);
      }
    } else {
      if (_orderModel.avgPrice.isNotNullOrEmpty) {
        avgPrice =
            _orderModel.avgPrice.decimal.formatString(digits: _pricePrecision);
      }
      if (_orderModel.price.isNotNullOrEmpty) {
        price = _orderModel.price.decimal.formatString(digits: _pricePrecision);
      }
      if (widget.entrustTabType == MSXFuturesEntrustTabType.plan &&
          _orderModel.entrustType.contains("MARKET")) {
        price = context.l10n().market_price;
      }
    }
    return [avgPrice, price];
  }

  String _finalAmount({required String qty, required String price}) {
    // 单位
    final foreType = _symbolModel!.contractType == "PREDICT";
    final amountsUnit = foreType == true
        ? "USDT"
        : _coinType.amountsUnit(
            ref: ref, unitType: _unitType, symbolModel: _symbolModel);

    // 历史成交按该笔价格估值，张/币数量不依赖行情，避免历史数量随当前价漂移。
    final origQtyAmount = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: _coinType.isUBased,
      zhang: qty.decimal,
      par: _symbolModel!.contractSize.toString(),
      price: price,
      lever: _orderModel.leverage,
    );
    final origQtyValue = origQtyAmount.quantityFormat(digits: _maxF);
    return "$origQtyValue $amountsUnit";
  }

  void _finishLoad({bool failed = false}) {
    if (failed) {
      if (_refreshController.isLoading) _refreshController.loadFailed();
      if (_refreshController.isRefresh) _refreshController.refreshFailed();
      return;
    }
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted(resetFooterState: true);
    }
    if (_hasNextPage) {
      _refreshController.resetNoData();
    } else {
      _refreshController.loadNoData();
    }
  }

  void _updateTotalFee() {
    // double totalFee = 0;
    // for (var element in _tradeInfors) {
    //   totalFee += (element.fee?.toDouble() ?? 0);
    // }
    // setState(() {
    //   _totalFee = totalFee.decimal
    //       .formatString(digits: _feeLength, mode: MSXRoundingMode.floor);
    // });
  }

  // 查询成交明细
  Future<void> _refreshData({bool isRefresh = true}) {
    if (!mounted) return Future.value();
    // 相同刷新及加载请求共用进行中的任务；加载下一页时收到刷新，只保留一次
    // 首页面刷新意图，旧分页结果不再追加，等它结束后串行请求第一页。
    final running = _tradeRequest;
    if (running != null) {
      if (isRefresh && !_isTradeRefresh) _pendingTradeRefresh = true;
      return running;
    }
    if (!isRefresh && !_hasNextPage) {
      _finishLoad();
      return Future.value();
    }
    _isTradeRefresh = isRefresh;
    final request = _loadTradePage(isRefresh: isRefresh);
    _tradeRequest = request;
    return request;
  }

  // 刷新成功才替换列表，加载成功才推进页码；接口中的独立成交逐条保留，
  // 不以时间、价格或数量去重，避免误删同秒同价的真实分笔成交。
  Future<void> _loadTradePage({required bool isRefresh}) async {
    final page = isRefresh ? 1 : _currentPage + 1;
    try {
      final value = await _apiServer.tradeListHistory(
        orderId: widget.orderModel.id,
        page: page,
        welfareAccount: widget.welfareAccount,
      ).timeout(const Duration(seconds: 15));
      if (!mounted || _pendingTradeRefresh) return;
      setState(() {
        if (isRefresh) _tradeInfors.clear();
        _tradeInfors.addAll(value);
        _currentPage = page;
        _hasNextPage = value.length == kRequestSize;
      });
      _finishLoad();
      _updateTotalFee();
    } catch (error) {
      // 不输出订单、用户标识或接口整包；保留现有列表与页码供失败后重试。
      logger.w('成交明细加载失败：market=${_coinType.name} page=$page '
          'errorType=${error.runtimeType}');
      if (mounted && !_pendingTradeRefresh) _finishLoad(failed: true);
    } finally {
      _tradeRequest = null;
      if (mounted && _pendingTradeRefresh) {
        _pendingTradeRefresh = false;
        await _refreshData(isRefresh: true);
      }
    }
  }
}
