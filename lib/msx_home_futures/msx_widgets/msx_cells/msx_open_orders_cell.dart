import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_review_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_modify_dialog.dart';

class MSXJCOpenOrdersCell extends ConsumerStatefulWidget {
  const MSXJCOpenOrdersCell({
    super.key,
    required this.orderM,
    required this.coinType,
    this.displayMarket,
    this.isCurrentOrder,
    this.repositoryFor,
    required this.tabType,
    required this.symbolChangeCallBack,
    required this.cancelEntrustBlock,
    required this.trackingOrdersBlock,
  });

  // 订单数据模型
  final MSXFuturesOrderModel orderM;
  // 币种
  final MSXKlineMarketType coinType;
  final MSXKlineMarketType? displayMarket;
  final bool Function()? isCurrentOrder;
  final MSXFuturesRepository Function(MSXKlineMarketType)? repositoryFor;

  /// 点击了列表的交易对
  final Function(String) symbolChangeCallBack;
  // 订单类型
  final MSXFuturesEntrustTabType tabType;
  // 撤销订单
  final Function(MSXFuturesOrderModel)? cancelEntrustBlock;
  // 追单
  final Function(MSXFuturesOrderModel)? trackingOrdersBlock;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCOpenOrdersCellState();
  }
}

class MSX_JCOpenOrdersCellState extends ConsumerState<MSXJCOpenOrdersCell> {
  // 订单类型
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 订单数据模型
  MSXFuturesOrderModel get _orderM {
    return widget.orderM;
  }

  // 当前订单的交易对
  String get _symbol {
    return _orderM.symbol;
  }

  // 订单类型
  MSXFuturesEntrustTabType get _tabType {
    return widget.tabType;
  }

  // 当前订单的交易对模型
  MSXFuturesSymbolModel? _symbolM;
  // 时间格式化
  DateFormat? _dateFormat;
  // 显示数量的精度
  int _maxF = 0;
  // 展示数量单位
  String get _unitText {
    return _coinType.amountsUnit(ref: ref, symbolModel: _symbolM);
  }

  @override
  void initState() {
    _initData();
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXJCOpenOrdersCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderM != widget.orderM) {
      _symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: _orderM.symbol);
      _maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolM!);
    }
  }

  void _initData() {
    _dateFormat = DateFormat('yyyy/MM/dd HH:mm:ss');
    _symbolM = MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: _orderM.symbol);
    _maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolM!);
  }

  void _addListen() {
    ref.listen(futuresStateProvider(type: widget.coinType).select((v) => v.unitType),
        (previous, next) {
      if (next != previous) {
        _maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolM!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _addListen();
    return Container(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: context.cvColors().inputBackground,
            ),
          ),
        ),
        child: Column(
          children: [
            _cellTopheaderView(),
            const SizedBox(
              height: 8,
            ),
            if (_tabType == MSXFuturesEntrustTabType.limit) ...[_limitOrPlanOrderCellWidget()],
            if (_tabType == MSXFuturesEntrustTabType.stopPL) ...[_stopPLOrderCellWidget()],
            if (_tabType == MSXFuturesEntrustTabType.plan) ...[_limitOrPlanOrderCellWidget()],
            if (_tabType == MSXFuturesEntrustTabType.tracking) ...[_trackingOrderCellWidget()],
            const SizedBox(height: 16),
            _bottomActions(),
          ],
        ));
  }

  Widget _executionProgress() {
    final amountLeft = _orderM.executedQty.decimal;
    final amountRight = _orderM.origQty.decimal;

    Decimal percent;
    if (amountRight == Decimal.zero) {
      percent = Decimal.zero;
    } else {
      percent = (amountLeft / amountRight).toDecimal(scaleOnInfinitePrecision: 4);
    }

    int max = 30;
    double p = (Decimal.fromInt(max) * percent).toDouble();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (_tabType == MSXFuturesEntrustTabType.limit) ...[
          InkWell(
            key: const ValueKey('follow-up-order-button'),
            onTap: () => widget.trackingOrdersBlock?.call(_orderM),
            borderRadius: BorderRadius.circular(100),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                context.l10n().tracking_orders,
                style: context.cvColors().textFirst.s12W500,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        _tabType == MSXFuturesEntrustTabType.limit
            ? Container(
                child: Column(
                  children: [
                    Text(
                      '${(percent * Decimal.fromInt(100)).toString().toPercentsString(scale: 2)}%',
                      style: context.cvColors().textFirst.s10W400,
                    ),
                    Row(
                      children: [
                        Container(
                          width: p,
                          height: 2,
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.all(Radius.circular(5)),
                            color: context.cvColors().main,
                          ),
                        ),
                        Container(
                          width: max - p,
                          height: 2,
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.all(Radius.circular(5)),
                            color: context.cvColors().borderStrong,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            : const SizedBox(),
      ],
    );
  }

  // 委托操作固定在数据区之后：撤单独占整行；止盈止损委托左右等宽排列。
  // 保留原有操作回调，仅将头部图标/小按钮改为底部圆角按钮。
  Widget _bottomActions() {
    return Row(
      children: [
        if (_tabType == MSXFuturesEntrustTabType.stopPL) ...[
          Expanded(
            child: _actionButton(
              context.l10n().futures_tp_sl,
              _showStopPLDialog,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: _actionButton(context.l10n().spot_cancel_order, () {
            widget.cancelEntrustBlock?.call(_orderM);
          }),
        ),
      ],
    );
  }

  Widget _actionButton(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.cvColors().textFirst.s14W500,
        ),
      ),
    );
  }

  // 头部
  Widget _cellTopheaderView() {
    // BTCUSDT
    final title = _orderM.symbol.toUpperCase().replaceAll("_", "");
    // 永续
    final contractTypeDec = _symbolM?.contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: InkWell(
                onTap: () => widget.symbolChangeCallBack(_symbol),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: context.cvColors().textFirst.s16W600,
                    ),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8, right: 4),
                        child: Text(
                          contractTypeDec,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.cvColors().textFirst.s16W600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight, noDark: true),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(context.cvColors().textThird, BlendMode.srcIn),
                    ),
                  ],
                ),
              ),
            ),
            _executionProgress(),
          ],
        ),
        _cellDataFirstRow(),
      ],
    );
  }

  // 第二行
  Widget _cellDataFirstRow() {
    Color textColor = _orderM.getSideColor(context);
    String typeText = "--";
    String directionText = "--";
    switch (_tabType) {
      case MSXFuturesEntrustTabType.limit:
      case MSXFuturesEntrustTabType.plan:
        typeText = _orderM.getTypeText(context);
        directionText = _orderM.getSideText2(context);
        break;
      case MSXFuturesEntrustTabType.stopPL:
        typeText = context.l10n().futures_tp_sl;
        directionText = _orderM.positionSide == "LONG"
            ? context.l10n().futures_close_long
            : context.l10n().futures_close_short;
        textColor = _orderM.positionSide == "LONG"
            ? context.cvColors().negative
            : context.cvColors().positive;
        break;
      case MSXFuturesEntrustTabType.tracking:
        // 跟踪委托
        typeText = context.l10n().futures_tracking;
        directionText = _orderM.getSideValue(context);
        break;
      default:
        break;
    }
    final time =
        _dateFormat?.format(DateTime.fromMillisecondsSinceEpoch(_orderM.createdTime)) ?? "--";

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            alignment: Alignment.center,
            child: Text(
              typeText,
              textAlign: TextAlign.left,
              style: context.cvColors().textFirst.s10W500,
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: textColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(4),
            ),
            margin: const EdgeInsets.only(left: 4),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            alignment: Alignment.center,
            child: Text(
              directionText,
              style: textColor.s10W500,
            ),
          ),
          const SizedBox(width: 4),
          const Spacer(),
          Text(
            time,
            textAlign: TextAlign.right,
            style: context.cvColors().textSecond.s12W400,
          ),
        ],
      ),
    );
  }

  // 计划委托 或者 限价|市价
  Widget _limitOrPlanOrderCellWidget() {
    final isPlan = _tabType == MSXFuturesEntrustTabType.plan;
    // 市价委托估算和最新价触发参考跟随盘口；历史成交/原委托价格保持各自基准。
    final newestPrice = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_orderM.symbol)));
    final markPriceMap =
        ref.watch(futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap));
    final markPrice = markPriceMap[_orderM.symbol]?.p ?? "0";
    final indexPriceMap =
        ref.watch(futuresStateProvider(type: _coinType).select((v) => v.allIndexPriceMap));
    final indexPrice = indexPriceMap[_orderM.symbol]?.p ?? "0";
    // 是否为市价
    final isMarketPrice = _orderM.entrustType.contains("MARKET");
    final price = isMarketPrice ? newestPrice : _orderM.price;
    // 数量
    final executedZhang = _orderM.executedQty.decimal;
    final zhang = _orderM.origQty.decimal;
    final amountLeft = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType,
        symbolM: _symbolM!,
        zhang: executedZhang,
        price: price,
        leverage: _orderM.leverage);
    final amountRight = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType,
        symbolM: _symbolM!,
        zhang: zhang,
        price: price,
        leverage: _orderM.leverage);
    final isContractUnit = ref.read(futuresStateProvider(type: _coinType)).unitType == MSXUnitType.cont;
    final leftText = isContractUnit ? amountLeft : amountLeft.decimal.formatString(digits: _maxF, mode: MSXRoundingMode.floor);
    final rightText = isContractUnit ? amountRight : amountRight.decimal.formatString(digits: _maxF, mode: MSXRoundingMode.floor);
    final countText = isPlan ? "$rightText $_unitText" : "$leftText/$rightText $_unitText";
    // 价格
    String priceTypeText;
    Decimal typePrice;
    switch (_orderM.triggerPriceType) {
      case "MARK_PRICE":
        priceTypeText = context.l10n().jc_mark;
        typePrice = markPrice.decimal;
        break;
      case "INDEX_PRICE":
        priceTypeText = context.l10n().jc_index;
        typePrice = indexPrice.decimal;
        break;
      case "LATEST_PRICE":
        priceTypeText = context.l10n().jc_latest;
        typePrice = newestPrice.decimal;
        break;
      default:
        priceTypeText = context.l10n().jc_latest;
        typePrice = newestPrice.decimal;
        break;
    }
    final priceText = isMarketPrice
        ? context.l10n().market_price
        : _orderM.price.decimal.formatString(digits: _symbolM!.pricePrecision);
    final sign = _orderM.stopPrice.decimal >= typePrice ? "≥" : "≤";
    final stopPrice = _orderM.stopPrice.decimal.formatString(digits: _symbolM!.pricePrecision);
    // 是否显示止盈止损
    bool isShowStopPL = _orderM.triggerProfitPrice.decimal > 0.decimal ||
        _orderM.triggerStopPrice.decimal > 0.decimal;

    bool postOnly = _orderM.timeInForce == 'GTX';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 委托量
            _leftTitleText('${context.l10n().filled}/${context.l10n().futures_trust_amount}'),
            _leftTitleText(context.l10n().price),
            if (postOnly) _leftTitleText(context.l10n().futures_order_type_only),
            if (isPlan) ...[_leftTitleText(context.l10n().futures_touch_type)],
            if (isShowStopPL) ...[_leftTitleText(context.l10n().futures_tp_sl)],
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _rightTitleText(countText),
            // 交易页的委托价格和编辑图标共用改单入口，保留限价委托的可编辑条件。
            modifyOrderPrice(
                context: context,
                price: _rightTitleText(priceText),
                visible: [MSXFuturesEntrustTabType.limit].contains(_tabType),
                onTap: () {
                  _modifyOrder();
                }),
            if (postOnly) _rightTitleText(context.l10n().futures_postonly_value),
            if (isPlan) ...[_rightTitleText("$priceTypeText$sign$stopPrice")],
            if (isShowStopPL) ...[
              _rightTitleText(
                context.l10n().futures_see,
                color: context.cvColors().main,
                onTap: () {
                  showStopPLReviewDialog(context: context, coinType: _coinType, orderM: _orderM);
                },
              ),
            ],
          ],
        ),
      ],
    );
  }

  // 止盈止损
  Widget _stopPLOrderCellWidget() {
    final zhang = _orderM.origQty.decimal;
    final amounts = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType,
        symbolM: _symbolM!,
        zhang: zhang,
        leverage: _orderM.leverage);
    var amountsText = ref.read(futuresStateProvider(type: _coinType)).unitType == MSXUnitType.cont
        ? amounts
        : amounts.decimal.formatString(digits: _maxF);
    if (_orderM.closeType == "ALL") {
      amountsText = context.l10n().futures_all_position;
    } else {
      amountsText = "$amountsText $_unitText";
    }

    String priceTypeText = "";
    if (_orderM.triggerPriceType == "LATEST_PRICE") {
      priceTypeText = context.l10n().jc_last_price;
    } else if (_orderM.triggerPriceType == "MARK_PRICE") {
      priceTypeText = context.l10n().futures_mark_price;
    } else if (_orderM.triggerPriceType == "INDEX_PRICE") {
      priceTypeText = context.l10n().flutter_index_price;
    }
    final triggerProfit =
        _orderM.triggerProfitPrice.decimal.formatString(digits: _symbolM!.pricePrecision);
    final triggerLoss =
        _orderM.triggerStopPrice.decimal.formatString(digits: _symbolM!.pricePrecision);
    final profitDelegate = _orderM.profitDelegateOrderType == "MARKET"
        ? context.l10n().market_price
        : _orderM.profitDelegatePrice;
    final lossDelegate = _orderM.stopDelegateOrderType == "MARKET"
        ? context.l10n().market_price
        : _orderM.stopDelegatePrice;

    // 委托量
    var titleChildren = [_leftTitleText(context.l10n().futures_trust_amount)];
    var valueChildren = [_rightTitleText(amountsText)];
    if (_orderM.triggerProfitPrice.decimal > 0.decimal) {
      titleChildren.addAll([
        _leftTitleText(context.l10n().futures_profit_trigger_price),
        _leftTitleText(context.l10n().futures_stop_profit_entrust_price),
      ]);
      final sign = _orderM.positionSide == "LONG" ? "≥" : "≤";
      valueChildren.addAll([
        _rightTitleText("$priceTypeText$sign$triggerProfit", color: context.cvColors().positive),
        _rightTitleText("$profitDelegate"),
      ]);
    }
    if (_orderM.triggerStopPrice.decimal > 0.decimal) {
      titleChildren.addAll([
        _leftTitleText(context.l10n().futures_stop_trigger_price),
        _leftTitleText(context.l10n().futures_sl_order),
      ]);
      final sign = _orderM.positionSide == "LONG" ? "≤" : "≥";
      valueChildren.addAll([
        _rightTitleText("$priceTypeText$sign$triggerLoss", color: context.cvColors().negative),
        _rightTitleText("$lossDelegate"),
      ]);
    }

    return Container(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: titleChildren,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: valueChildren,
            ),
          ],
        ));
  }

  /// 跟踪委托
  Widget _trackingOrderCellWidget() {
    final zhang = _orderM.origQty.decimal;
    final amounts = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType,
        symbolM: _symbolM!,
        zhang: zhang,
        leverage: _orderM.leverage);
    var amountsText = ref.read(futuresStateProvider(type: _coinType)).unitType == MSXUnitType.cont
        ? amounts
        : amounts.decimal.formatString(digits: _maxF);
    if (_orderM.closeType == "ALL") {
      amountsText = context.l10n().futures_all_position;
    } else {
      amountsText = "$amountsText $_unitText";
    }
    // 委托量
    var titleChildren = [_leftTitleText(context.l10n().futures_trust_amount)];
    var valueChildren = [_rightTitleText(amountsText)];
    // 回调幅度 50 USDT
    titleChildren.addAll([
      _leftTitleText(context.l10n().futures_callback_amplitude),
    ]);
    String callbackUnitText = "%";
    String callbackVal = "";
    if (_orderM.callback == MSXJCFuturesTrackType.ratio.callbackType) {
      // 比例
      callbackUnitText = "%";
      callbackVal = (_orderM.callbackVal.decimal * 100.decimal).formatString(digits: 1);
    } else {
      // 价距
      callbackUnitText = _coinType.isUBased ? "USDT" : "USD";
      callbackVal = _orderM.callbackVal.decimal.formatString(digits: 2);
    }
    valueChildren.addAll([
      _rightTitleText("$callbackVal $callbackUnitText"),
    ]);
    // 触发价格 22,500.00
    titleChildren.addAll([
      _leftTitleText(context.l10n().jc_trigger_price),
    ]);
    Decimal stopPrice = _orderM.stopPrice.decimal;
    String stopPriceStr = stopPrice.formatString(digits: _symbolM!.pricePrecision);
    if (stopPrice == 0.decimal) {
      stopPriceStr = "--";
    }
    valueChildren.addAll([
      _rightTitleText(stopPriceStr),
    ]);
    String? activatePrice = _getaActivatePrice(orderModel: _orderM);
    if (activatePrice != null) {
      // 激活价格
      titleChildren.addAll([
        _leftTitleText(context.l10n().futures_activate_price),
      ]);
      valueChildren.addAll([
        _rightTitleText(activatePrice),
      ]);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: titleChildren,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: valueChildren,
        ),
      ],
    );
  }

  // 右侧标题
  Widget _leftTitleText(title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        title,
        textAlign: TextAlign.left,
        style: context.cvColors().textThird.s12W400,
      ),
    );
  }

  // 右侧内容
  Widget _rightTitleText(title, {Color? color, GestureTapCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, left: 15),
        child: Text(
          title,
          textAlign: TextAlign.end,
          style: (color ?? context.cvColors().textFirst).s12W500,
        ),
      ),
    );
  }

  // 修改订单弹窗
  void _modifyOrder() {
    MSXUserBehaviorTracker().trackButtonClick('当前委托修改订单按钮点击事件', screenName: '当前委托cell', extraData: {
      'tabType': _tabType.number,
      'orderId': _orderM.id,
      'profitId': _orderM.profitId,
      'trackId': _orderM.trackId
    });
    showOrderModifySheet(
      context,
      coinType: _coinType,
      orderModel: _orderM,
      isCurrentOrder: widget.isCurrentOrder,
      repositoryFor: widget.repositoryFor,
    );
  }

  /// 修改止盈止损
  void _showStopPLDialog() {
    final positionM = _orderM.toPostionModel();
    final longshortType =
        _orderM.positionSide == "LONG" ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    final position = MSXFuturesDataCenter.getPositionModel(
        coinType: _coinType,
        snapshotMarket: widget.displayMarket,
        longshortType: longshortType,
        symbol: _orderM.symbol);
    positionM.leverage = position.leverage;

    ref
        .read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.fixed)
            .notifier)
        .state = MSXFuturesStopPLState.init();
    ref
        .read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.all)
            .notifier)
        .state = MSXFuturesStopPLState.init();
    final isEditAll = _orderM.closeType == "ALL";
    showTpslSettingDialog(
        context: context,
        coinType: _coinType,
        positionM: positionM,
        isSelectedAll: isEditAll,
        isUpdate: true);
  }

  // https://applink.larksuite.com/client/todo/detail?guid=0e79ed03-5f2a-47c6-a2df-1df42762091a&suite_entity_num=t115632
  // 获取激活价格显示
  //
  // 激活价格类型为最新价格时，
  // 如果设置的价格高于当前最新价格，则显示最新≥30000
  // 如果设置的价格低于当前最新价格，则显示最新≤30000
  //
  // 激活价格类型为标记价格时
  // 如果设置的价格高于当前标记价格，则显示标记≥30000
  // 如果设置的价格低于当前标记价格，则显示标记≤30000
  //
  // 激活价格类型为指数价格时，
  // 如果设置的价格高于当前指数价格，则显示指数≥30000
  // 如果设置的价格低于当前指数价格，则显示指数≤30000
  //
  // 未设置激活价格显示--
  String? _getaActivatePrice({required MSXFuturesOrderModel orderModel}) {
    if (orderModel.configActivation == false ||
        orderModel.symbol.isNullOrEmpty ||
        orderModel.currentPrice.isNullOrEmpty) {
      return null;
    }
    // 激活价格
    final activationPrice = orderModel.activationPrice.decimal;
    final currentPrice = orderModel.currentPrice.decimal;
    // 触发价格类型：INDEX_PRICE(指数价格)，MARK_PRICE(标记价格)，LATEST_PRICE(最新价格)
    final priceType =
        MSXJCCoinSelectedPrice.fromType(orderModel.triggerPriceType) ?? MSXJCCoinSelectedPrice.NEW;
    final sign = activationPrice > currentPrice ? "≥" : "≤";
    return "${priceType.shortTitle(context)}$sign$activationPrice";
  }
}
