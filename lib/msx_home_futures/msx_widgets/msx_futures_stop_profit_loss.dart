import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXJCFuturesStopProfitLossWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesStopProfitLossWidget({
    super.key,
    required this.width,
    required this.coinType,
    required this.tpSlCallBack,
    required this.seniorCallBack,
  });

  //
  final double width;

  ///
  final MSXKlineMarketType coinType;
  // 止盈止损
  final Function(bool) tpSlCallBack;
  // 高级
  final Function() seniorCallBack;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesStopProfitLossWidgetState();
  }
}

class MSXJCFuturesStopProfitLossWidgetState extends ConsumerState<MSXJCFuturesStopProfitLossWidget> {
  ///
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  ///
  final controllerProfit = TextEditingController();

  ///
  final controllerLoss = TextEditingController();

  ///
  final profitFocusNode = FocusNode();

  ///
  final lossFocusNode = FocusNode();

  /// 下单成功后同步清空可见输入框；草稿状态由下单页统一重置。
  void clearOrderInputs() {
    controllerProfit.clear();
    controllerLoss.clear();
  }
  // 止盈止损是否选择
  bool _isSelectedTpSl = false;

  ///
  MSXFuturesOrderType? _orderType;

  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  @override
  void initState() {
    super.initState();
    final stopPLNotifier = ref.read(
        stopPLProvider(coinType: widget.coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order)
            .notifier);
    controllerProfit.text = stopPLNotifier.state.pTriggerNormalPrice;
    controllerLoss.text = stopPLNotifier.state.lTriggerNormalPrice;

    controllerProfit.addListener(() {
      stopPLNotifier.update((s) => s.copyWith(pTriggerNormalPrice: controllerProfit.text));
    });
    controllerLoss.addListener(() {
      stopPLNotifier.update((s) => s.copyWith(lTriggerNormalPrice: controllerLoss.text));
    });
    profitFocusNode.addListener(() {
      if (profitFocusNode.hasFocus == false) {
        if (controllerProfit.text.isEmpty) {
          return;
        }
        final state = ref.read(futuresStateProvider(type: widget.coinType));
        controllerProfit.text = state.getFinalStepPrice(controllerProfit.text);
      }
    });
    lossFocusNode.addListener(() {
      if (lossFocusNode.hasFocus == false) {
        if (controllerLoss.text.isEmpty) {
          return;
        }
        final state = ref.read(futuresStateProvider(type: widget.coinType));
        controllerLoss.text = state.getFinalStepPrice(controllerLoss.text);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _addListener();
    _isSelectedTpSl = ref.read(futuresStateProvider(type: widget.coinType)).isEnabledProfitLoss;
    savePLStatus(status: _isSelectedTpSl);
    // ref.read(futuresStateProvider(type: _coinType).select((value){
    //   if (_orderType != value.orderType) {
    //     setState(() {
    //       _orderType = value.orderType;
    //       _isSelectedTpSl = false;
    //       savePLStatus(status:_isSelectedTpSl);
    //     });
    //   }
    // }));
    return _getStopProfitLossWidget();
  }

  void _addListener() {
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.symbolM), (previous, next) {
      if (next.symbol != previous?.symbol) {
        controllerProfit.text = "";
        controllerLoss.text = "";
      }
    });
  }

  /// 保存止盈止损状态到本地
  void savePLStatus({required bool status}) {
    switch (_coinType) {
      case MSXKlineMarketType.uType:

        MSXMMKVUtil.setBool(kJCFuturesTpSlBoxChooseUType, status);
        break;
      case MSXKlineMarketType.cType:

        MSXMMKVUtil.setBool(kJCFuturesTpSlBoxChooseCType, status);
        break;
      case MSXKlineMarketType.simUType:

        MSXMMKVUtil.setBool(kJCFuturesTpSlBoxChooseSimUType, status);
        break;
      case MSXKlineMarketType.simCType:

        MSXMMKVUtil.setBool(kJCFuturesTpSlBoxChooseSimCType, status);
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.deCType:
        break;
    }
  }

  Widget _getStopProfitLossWidget() {
    //
    final stopPL = ref
        .read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order));
    // 是否设置了高级止盈止损数据
    final isHighSettings = stopPL.isHighSettings;

    return Padding(
      padding: const EdgeInsets.only(bottom: 0, top: 8),
      child: Column(
        children: [
          Row(
            children: [
              MSXCheckboxUnderlineView(
                value: _isSelectedTpSl,
                title: context.l10n().futures_tp_sl,
                textStyle: context.cvColors().textSecond.s12W400,
                // 图标保持 12px，点击热区扩大到 16px。
                size: 12,
                hitArea: 16,
                onChanged: (value) {
                  MSXEventsTrackUtil.track(futuresTpSlToggle, properties: {
                    'from_type': _isSelectedTpSl,
                    'to_type': value,
                    'contract_type': _coinType.eventTrackType
                  });
                  setState(() {
                    _isSelectedTpSl = !_isSelectedTpSl;
                    savePLStatus(status: _isSelectedTpSl);
                  });
                  MSXUserBehaviorTracker().trackButtonClick('合约止盈止损输入框勾选按钮点击',
                      screenName: '合约主页面', extraData: {'select': value});

                  widget.tpSlCallBack(_isSelectedTpSl);
                  if (!_isSelectedTpSl) {
                    controllerProfit.text = "";
                    controllerLoss.text = "";
                  }
                },
                onTitleTap: () {
                  showCommonTipsBottomSheetDialog(context,
                      title: context.l10n().jc_reminder_stop_limit_title,
                      content: context.l10n().jc_reminder_stop_limit_detail,
                      useInverseButtonStyle: true);
                },
              ),
              // Expanded(child: Container()),
              const Spacer(),
              _isSelectedTpSl
                  ? InkWell(
                      onTap: () {
                        widget.seniorCallBack();
                      },
                      // 编辑/高级入口：与左侧“止盈止损”标题一致，使用点状下划线装饰
                      child: Container(
                        decoration: BoxDecoration(
                          border: RDottedLineBorder(
                            dottedLength: 3,
                            dottedSpace: 2,
                            bottom: BorderSide(
                              color: context.cvColors().textFirst,
                            ),
                          ),
                        ),
                        child: Text(
                            // 编辑、高级
                            isHighSettings
                                ? context.l10n().jc_edit
                                : context.l10n().jc_senior,
                            style: context.cvColors().textFirst.s12W400),
                      ),
                    )
                  : Container(),
            ],
          ),
          _getTpSlWidget(),
        ],
      ),
    );
  }

  //
  Widget _getTpSlWidget() {
    if (_isSelectedTpSl == false) {
      // 没有展开
      return Container();
    }
    //
    final stopPL = ref
        .watch(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order));
    // 是否设置了高级止盈止损数据
    final isHighSettings = stopPL.isHighSettings;
    if (isHighSettings) {
      // 高级止盈止损数据
      return _getHighSettingsView();
    } else {
      // 输入框
      return Container(
        margin: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Expanded(
                child: _getStopProfitLossInput(context.l10n().futures_take_profit,
                    controller: controllerProfit, focusNode: profitFocusNode)),
            const SizedBox(width: 10),
            Expanded(
                child: _getStopProfitLossInput(context.l10n().futures_stop_loss,
                    controller: controllerLoss, focusNode: lossFocusNode))
          ],
        ),
      );
    }
  }

  // 止盈和止损两个按钮
  Widget _getStopProfitLossInput(hintText,
      {TextEditingController? controller, required FocusNode focusNode}) {
    return Container(
      height: MSXUIConstants.px_36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: context.cvColors().bgSecond, borderRadius: BorderRadius.circular(4)),
      child: MSXCommonTradeTextfieldWidget(
        controller: controller!,
        focusNode: focusNode,
        // textAlign: TextAlign.center,
        // style: context.cvColors().textFirst.s12W400,
        // scrollPadding: EdgeInsets.zero,
        hintText: hintText,
        height: 36,
        textSize: 12,
        rightTextSize: 12,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          MSXNumberTextInputFormatter(
            decimalSeparator: MSXAppInfoManager().decimalSeparator(),
            groupSeparator: MSXAppInfoManager().groupSeparator(),
          ),
        ],
        // minLines: 1,
        // decoration: InputDecoration(
        //     hintText: hintText,
        //     hintStyle: context.cvColors().textDisable.s12W400,
        //     isCollapsed: true,
        //     border: InputBorder.none,
        //     counterText: ''),
      ),
    );
  }

  Widget _getHighSettingsView() {
    final stopPL = ref
        .read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order));
    final symbolM = ref.read(futuresStateProvider(type: _coinType)).symbolM;
    // 是否设置了高级止盈止损数据
    final isHighSettings = stopPL.isHighSettings;
    // 是否开启止盈
    final isEnableP = stopPL.isEnableP;
    // 是否开启止损
    final isEnableL = stopPL.isEnableL;
    // 是否为买入开多
    // final isBuyLong = stopPL.isBuyLong;

    // final pTriggerText = stopPL.pTriggerPrice.decimal.formatString(digits: symbolM.pricePrecision);
    final pDelegateText = stopPL.isProfitDelegateMarket
        ? context.l10n().market_price
        : stopPL.pDelegatePrice.decimal.formatString(digits: symbolM.pricePrecision);
    // final lTriggerText = stopPL.lTriggerPrice.decimal.formatString(digits: symbolM.pricePrecision);
    final lDelegateText = stopPL.isLossDelegateMarket
        ? context.l10n().market_price
        : stopPL.lDelegatePrice.decimal.formatString(digits: symbolM.pricePrecision);

    // 标记、最新
    final priceType = stopPL.priceType.shortTitle(context);
    final pTriggerPrice = stopPL.pTriggerPrice.decimal.formatString(digits: symbolM.pricePrecision);
    final lTriggerPrice = stopPL.lTriggerPrice.decimal.formatString(digits: symbolM.pricePrecision);
    // 止盈触发
    // final pTriggerText = "$priceType $pTriggerPrice ${symbolM.priceUnit}";
    final pTriggerText = "$priceType $pTriggerPrice";
    // 止损触发
    // final lTriggerText = "$priceType $lTriggerPrice ${symbolM.priceUnit}";
    final lTriggerText = "$priceType $lTriggerPrice";
    //
    TextStyle titleStyle = context.cvColors().textThird.s12W400;
    TextStyle valueStyle = context.cvColors().textFirst.s12W400;

    ///
    List<Widget> columnChildren = [];
    if (isEnableP && stopPL.pTriggerPrice.decimal > 0.decimal) {
      columnChildren.add(
        /// 止盈触发
        MSXJCTitleValueRowWidget(
          title: context.l10n().jc_short_tp_trigger,
          value: pTriggerText,
          marginTop: 0,
          titleStyle: titleStyle,
          valueStyle: valueStyle,
        ),
      );
      columnChildren.add(
        /// 止盈委托
        MSXJCTitleValueRowWidget(
          title: context.l10n().jc_short_tp_order,
          value: pDelegateText,
          marginTop: 4,
          titleStyle: titleStyle,
          valueStyle: valueStyle,
        ),
      );
    }
    if (isEnableL && stopPL.lTriggerPrice.decimal > 0.decimal) {
      columnChildren.add(
        /// 止损触发
        MSXJCTitleValueRowWidget(
          title: context.l10n().jc_short_sl_trigger,
          value: lTriggerText,
          marginTop: isEnableP ? 4 : 0,
          titleStyle: titleStyle,
          valueStyle: valueStyle,
        ),
      );
      columnChildren.add(
        /// 止损委托
        MSXJCTitleValueRowWidget(
          title: context.l10n().jc_short_sl_order,
          value: lDelegateText,
          marginTop: 4,
          titleStyle: titleStyle,
          valueStyle: valueStyle,
        ),
      );
    }
    return isHighSettings
        ? Container(
            margin: const EdgeInsets.only(top: 12),
            child: Column(
              children: columnChildren,
            ),
          )
        : Container();
  }
}
