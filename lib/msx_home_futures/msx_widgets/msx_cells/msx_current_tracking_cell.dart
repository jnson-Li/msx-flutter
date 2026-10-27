import 'package:msx/msx_home_futures/msx_widgets/msx_futures_margin_format.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_copytrade_price_history_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_copytrade_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

class MSXJCCurrentTrackingCell extends ConsumerStatefulWidget {
  const MSXJCCurrentTrackingCell({
    super.key,
    required this.coinType,
    required this.orderModel,
    required this.listType,
    required this.symbolChangeCallBack,
    required this.closeAllBlock,
    required this.closeOrderBlock,
  });

  // 币种
  final MSXKlineMarketType coinType;

  // 跟单带单数据模型
  final MSXFuturesLeaderOrderModel orderModel;

  // 当前类型
  final MSXJCCurrentTrackType listType;

  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;

  // 市价全平
  final Function(MSXFuturesLeaderOrderModel) closeAllBlock;

  // 市价单平
  final Function(MSXFuturesLeaderOrderModel) closeOrderBlock;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCCurrentTrackingCellState();
  }
}

class MSX_JCCurrentTrackingCellState extends ConsumerState<MSXJCCurrentTrackingCell> {
  // 币种类型
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 跟单带单数据模型
  MSXFuturesLeaderOrderModel get _orderModel {
    return widget.orderModel;
  }

  // 当前类型
  MSXJCCurrentTrackType get _listType {
    return widget.listType;
  }

  // 当前订单的交易对模型
  MSXFuturesSymbolModel? _symbolM;

  // 当前订单的仓位模型
  MSXFuturesPositionModel? _positionM;

  // 计算公式
  MSXFuturesPositionMath? _positionMath;

  @override
  void initState() {
    _initData();
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXJCCurrentTrackingCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderModel != widget.orderModel) {
      // 处理数据更新逻辑
      _symbolM =
          MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: _orderModel.symbolName);
      _positionM = _orderModel.toPostionModel();
      _positionMath =
          MSXFuturesPositionMath(coinType: _coinType, position: _positionM!, symbolM: _symbolM);
    }
  }

  void _initData() {
    _positionM = _orderModel.toPostionModel();
    _symbolM =
        MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: _orderModel.symbolName);
    _positionMath =
        MSXFuturesPositionMath(coinType: _coinType, position: _positionM!, symbolM: _symbolM);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        padding: const EdgeInsets.only(left: 16, right: 16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
          color: context.cvColors().inputBackground,
        ))),
        child: Column(
          children: [
            //  Cell头部的视图
            _cellTopheaderView(),
            // 第一行数据
            _cellDataFirstRow(),
            // 第二行数据
            _cellDataSecondRow(),
            // 第三行数据
            _cellDataThirdRow(),
            // 底部的2个按钮
            _cellDataButtons(),
          ],
        ));
  }

  // Cell头部的视图
  Widget _cellTopheaderView() {
    // final isBuyLong = _positionM!.isLong;
    // 多 空
    final positionSideType = _positionM!.isLong
        ? context.l10n().futures_position_long
        : context.l10n().futures_position_short;

    //
    final bgColor = _positionM!.positionSide == "LONG"
        ? context.cvColors().positive
        : context.cvColors().negative;

    // 全仓
    final contractTypeTitle = _positionM!.positionType == "ISOLATED"
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;

    // final leverTypeText = _orderModel.positionType == "ISOLATED"
    //     ? context.l10n().futures_isolated
    //     : context.l10n().full_warehouse;
    final lever = _orderModel.openLeverage;
    // BTCUSDT
    final title = _symbolM?.symbol.toUpperCase().replaceAll("_", "");
    // 永续
    String contractTypeDec = _symbolM?.contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;

    final dateText = MSXTimeUtils.formatTimestamp(_orderModel.openTime);
    return Container(
      // height: 40,
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      alignment: Alignment.center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                title ?? '',
                textAlign: TextAlign.left,
                style: context.cvColors().textFirst.s16W600,
              ),
              Container(
                margin: const EdgeInsets.only(
                  left: 4,
                ),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  contractTypeDec,
                  textAlign: TextAlign.left,
                  style: context.cvColors().textFirst.s16W600,
                ),
              ),
              // const Expanded(child: SizedBox()),
              const Spacer(),
              InkWell(
                onTap: () {
                  _cellRightShareBtnClick();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxFuturesFuturePositionShareIcon, noDark: true),
                    width: 20,
                    height: 20,
                    colorFilter:
                        ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            // mainAxisSize: MainAxisSize.max,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: bgColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                alignment: Alignment.center,
                child: Text(
                  positionSideType,
                  style: bgColor.s10W500,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                alignment: Alignment.center,
                child: Text(
                  contractTypeTitle,
                  textAlign: TextAlign.left,
                  style: context.cvColors().textFirst.s10W500,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(left: 4),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                alignment: Alignment.center,
                child: Row(
                  children: [
                    Text(
                      '${lever}X',
                      textAlign: TextAlign.left,
                      style: context.cvColors().textFirst.s10W500,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Visibility(
                visible: _listType == MSXJCCurrentTrackType.details,
                child: Text(
                  dateText,
                  style: context.cvColors().textThird.s12W400,
                ),
              )
            ],
          ),
        ],
      ),
    );
  }

  // 第一行数据
  Widget _cellDataFirstRow() {
    // 跟单model没有entryPrice, 从持仓列表中拿取
    final allPositionList = ref.read(futuresStateProvider(type: _coinType)).allPositionList;
    final targetP = allPositionList.firstWhereOrNull((e) =>
        e.symbol == _orderModel.symbolName &&
        e.positionSide == _orderModel.positionSide &&
        e.welfareAccount == false);
    if (targetP != null) {
      _positionM!.entryPrice = targetP.entryPrice;
    }
    final math = MSXFuturesPositionMath(coinType: _coinType, position: _positionM!);

    final floatProfit = math.mathFloatProfit(isMathOwn: true);
    final floatProfitText = floatProfit.toDecimalString(
        minDigits: _symbolM!.coinPrecision, scale: _symbolM!.coinPrecision, isNeedSign: true);
    final rate = (math.mathProfitRate(isMathOwn: true).decimal * 100.decimal);
    final rateText = rate.formatString(digits: 2);

    /// 未实现盈亏
    final futuresPnl = context.l10n().futures_pnl;

    /// 收益率
    final futuresRoi = context.l10n().futures_roi;

    // floatProfit 大于0 使用上涨颜色，否则是下跌颜色
    final pnlValueColor = floatProfit.decimal >= 0.decimal
        ? context.cvColors().positive
        : context.cvColors().negative;
    final rateValueColor = pnlValueColor;

    return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            _cellDataPart(
              title: "$futuresPnl(USDT)",
              value: floatProfitText ?? '',
              isFirstRow: true,
              valueStyle: pnlValueColor.s14W600,
              titleCallBack: () {
                _showFloatProfitTips();
              },
            ),
            const Expanded(child: SizedBox()),
            _cellDataPart(
                title: futuresRoi,
                value: "$rateText%",
                isFirstRow: true,
                alignment: Alignment.centerRight,
                valueStyle: rateValueColor.s14W600),
          ],
        ));
  }

  // 第二行数据
  Widget _cellDataSecondRow() {
    final quoteText = _symbolM!.quoteCoin.toUpperCase();
    final zhang = _orderModel.positionSize.decimal;
    final price = MSXFuturesDataCenter.getMathPrice(coinType: _coinType, symbol: _symbolM!.symbol);

    /// 持仓数量, 张转为对应单位的数量
    final amount = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType,
        symbolM: _symbolM!,
        zhang: zhang,
        price: price,
        leverage: _orderModel.leverage);
    String amountText = '';

    /// 持仓均价
    final avgPrice = _orderModel.entryPrice <= 0 ? _orderModel.openPrice : _orderModel.entryPrice;
    final openPriceText = avgPrice.decimal.formatString(digits: _symbolM!.pricePrecision);
    // 跟单/带单明细 盈利率 = 未实现盈亏/isolatedMargin
    // 跟单/带单汇总 = 未实现盈亏/isolatedMargin
    final isoMarginText =
        _orderModel.isolatedMargin.decimal.formatString(digits: _symbolM!.coinPrecision);

    /// 持仓数量
    final futuresSize = context.l10n().futures_size;
    String unit = '';

    /// 张
    unit = _coinType.amountsUnit(ref: ref, symbolModel: _symbolM!);
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolM!);
    amountText = ref.read(futuresStateProvider(type: _coinType)).unitType == MSXUnitType.cont
        ? amount
        : amount.decimal.formatString(digits: maxF);

    /// 持仓均价
    final futuresOpenPrice = context.l10n().futures_entry_price;

    /// 保证金
    final futuresMargin = context.l10n().futures_margin;

    return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            _cellDataPart(
              title: "$futuresSize($unit)",
              value: amountText,
            ),
            const SizedBox(width: 24),
            _cellDataPart(
              title: "$futuresMargin($quoteText)",
              value: isoMarginText,
            ),
            _cellDataPart(
                title: "$futuresOpenPrice($quoteText)",
                value: openPriceText,
                alignment: Alignment.centerRight),
          ],
        ));
  }

  // 第三行数据
  Widget _cellDataThirdRow() {
    // 止盈止损数据
    var triggerProfitPriceText =
        _orderModel.triggerProfitPrice.decimal.formatString(digits: _symbolM!.pricePrecision);
    if (_orderModel.triggerProfitPrice.decimal == 0.decimal) {
      triggerProfitPriceText = "--";
    }
    // 止损价
    var triggerStopPriceText =
        _orderModel.triggerStopPrice.decimal.formatString(digits: _symbolM!.pricePrecision);
    if (_orderModel.triggerStopPrice.decimal == 0.decimal) {
      triggerStopPriceText = "--";
    }

    // 标记价格
    final markPriceMap =
        ref.watch(futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap));
    final markPrice = markPriceMap[_symbolM!.symbol]?.p ?? "0";
    final markPriceValue = markPrice.decimal.formatString(digits: _symbolM!.pricePrecision);

    /// 强平价格
    final futuresLiqPrice = context.l10n().futures_liq_price;
    final liqPriceUnit = _symbolM!.priceUnit;
    final liqPriceValue = _positionMath!.mathForcePrice();

    /// 保证金率值
    final marginsRate = _positionMath!.mathMarginsRate();
    final marginRatePosListValue = formatFuturesRiskRate(marginsRate);

    if (_listType == MSXJCCurrentTrackType.summary) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            // 强平价格
            _cellDataPart(
              title: '$futuresLiqPrice($liqPriceUnit)',
              value: liqPriceValue,
            ),
            const SizedBox(width: 24),
            // 保证金率
            _cellDataPart(
              title: context.l10n().futures_margin_rate_posList,
              value: marginRatePosListValue,
            ),
            // 标记价格
            _cellDataPart(
                title: context.l10n().futures_mark_price,
                value: markPriceValue,
                alignment: Alignment.centerRight),
          ],
        ),
      );
    } else {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            // 止盈价
            _cellDataPart(
              title: context.l10n().futures_tp_price,
              value: triggerProfitPriceText,
            ),
            const SizedBox(width: 24),
            // 止损价
            _cellDataPart(
              title: context.l10n().futures_sl_price,
              value: triggerStopPriceText,
            ),
            // 标记价格
            _cellDataPart(
                title: context.l10n().futures_mark_price,
                value: markPriceValue,
                alignment: Alignment.centerRight),
          ],
        ),
      );
    }
  }

  // 底部的2个按钮
  Widget _cellDataButtons() {
    if (_listType == MSXJCCurrentTrackType.summary) {
      return Container(
        height: 28,
        margin: const EdgeInsets.only(top: 16, bottom: 16),
        child: Row(
          children: [
            _cellDataButton(context.l10n().futures_market_price_close_all, 0, orderM: _orderModel,
                onTap: () {
              widget.closeAllBlock.call(_orderModel);
            }),
          ],
        ),
      );
    }
    // List<String> titles = ["止盈止损", "市价平仓"];
    List<String> titles = [context.l10n().futures_tp_sl, context.l10n().futures_market_liq];
    //
    // final width = ((kJCScreenUtil.screenWidth - 16 * 2 - 10) / titles.length);
    List<Widget> buttons = [];
    for (var i = 0; i < titles.length; i++) {
      buttons.add(_cellDataButton(titles[i], i, orderM: _orderModel, onTap: () {
        if (i == 0) {
          // 清空止盈止损数据并弹窗
          ref
              .read(stopPLProvider(
                      coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.copyTrade)
                  .notifier)
              .state = MSXFuturesStopPLState.init();
          showCopyTradeStopPLDialog(
              context: context, coinType: _coinType, copyTradeM: _orderModel, showExtention: true);
        } else if (i == 1) {
          widget.closeOrderBlock.call(_orderModel);
        }
      }));
    }
    return Container(
      height: 28,
      margin: const EdgeInsets.only(top: 16, bottom: 16),
      child: Row(
        children: buttons,
      ),
    );
  }

  // 每一个模块的数据
  Widget _cellDataPart({
    required String title,
    required String value,
    bool isFirstRow = false,
    bool isShowAdd = false,
    Alignment alignment = Alignment.centerLeft,
    TextStyle? valueStyle,
    Function()? titleCallBack,
    Function()? valueCallBack,
  }) {
    valueStyle ??= valueStyle ?? context.cvColors().textSecond.s12W400;
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    if (alignment == Alignment.centerLeft) {
      crossAxisAlignment = CrossAxisAlignment.start;
    } else if (alignment == Alignment.center) {
      crossAxisAlignment = CrossAxisAlignment.center;
    } else if (alignment == Alignment.centerRight) {
      crossAxisAlignment = CrossAxisAlignment.end;
    }
    // 标题
    Widget titleWidget = Container(
      alignment: alignment,
      child: Container(
        decoration: titleCallBack != null
            ? BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 3,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textSecond,
                  ),
                ),
              )
            : null,
        child: Text(
          title,
          softWrap: false,
          style: context.cvColors().textSecond.s12W400,
        ),
      ),
    );

    Widget valueWidget = Container(
      alignment: alignment,
      child: Container(
        decoration: valueCallBack != null
            ? BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 3,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textSecond,
                  ),
                ),
              )
            : null,
        child: AutoSizeText(
          value,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          style: valueStyle,
          minFontSize: 8,
        ),
      ),
    );

    return Expanded(
      child: Container(
        alignment: alignment,
        child: Column(
          crossAxisAlignment: crossAxisAlignment,
          children: [
            // 第一行标题
            InkWell(
              onTap: () {
                titleCallBack!();
              },
              child: Container(
                child: isShowAdd == false
                    ? titleWidget
                    : Row(
                        crossAxisAlignment: crossAxisAlignment,
                        children: [
                          const Expanded(child: SizedBox()),
                          titleWidget,
                          Container(
                            margin: const EdgeInsets.only(left: 4),
                            width: 12,
                            height: 12,
                            alignment: alignment,
                            child: SvgPicture.asset(
                              MsximageAsset.assetSvgMsxSpotAddAvailableIcon,
                              width: MSXUIConstants.px_12,
                              height: MSXUIConstants.px_12,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            // 第二行值
            InkWell(
              onTap: () {
                valueCallBack?.call();
              },
              child: valueWidget,
            ),
            // 第二行值
            // Container(
            //   alignment: alignment,
            //   margin: const EdgeInsets.only(top: 2),
            //   child: Text(
            //     value,
            //     style: valueStyle,
            //   ),
            // )
          ],
        ),
      ),
    );
  }

  // 一个按钮的样式
  Widget _cellDataButton(
    title,
    btnIndex, {
    required MSXFuturesLeaderOrderModel orderM,
    GestureTapCallback? onTap,
  }) {
    // double buttonWidth = width;
    EdgeInsetsGeometry marginLeft =
        btnIndex == 0 ? const EdgeInsets.only(left: 0) : const EdgeInsets.only(left: 12);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          // width: buttonWidth,
          height: 28,
          margin: marginLeft,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: context.cvColors().bgSecond,
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: context.cvColors().textFirst.s12W500,
          ),
        ),
      ),
    );
  }

  /// cell上面的分享
  void _cellRightShareBtnClick() {
    final positionM = _positionM;
    if (positionM == null) return;
    final value = MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
    final MSXJCFuturesShareModel shareBean = showShareDialogDelData(
      ref,
      context,
      _coinType,
      MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.NEW,
      positionM,
    );
    showShareDialog(
        coinType: _coinType,
        context: context,
        type: MSXFuturesShareType.position,
        bean: shareBean,
        shareTime: DateTime.now().millisecondsSinceEpoch,
        priceText: "--",
        isCopyTrade: true);
  }

  // 点击未实现盈亏提示弹窗
  void _showFloatProfitTips() {
    final entryPrice = _orderModel.entryPrice <= 0 ? _orderModel.openPrice : _orderModel.entryPrice;
    final openPriceText = entryPrice.decimal.formatString(digits: _symbolM!.pricePrecision);
    showBasicDialog(
      context: context,
      title: context.l10n().jc_reminder,
      content: context.l10n().order_open_price_tips.format([openPriceText]),
      negativeText: context.l10n().ok,
      positiveText: context.l10n().learn_detail,
      negativeOnPressed: () {
        Navigator.of(context).pop();
      },
      positiveOnPressed: () {
        Navigator.of(context).pop();
        showCopyTradeOpenPriceHistoryDialog(
            context: context, coinType: _coinType, copyTradeM: _orderModel);
      },
    );
  }
}
