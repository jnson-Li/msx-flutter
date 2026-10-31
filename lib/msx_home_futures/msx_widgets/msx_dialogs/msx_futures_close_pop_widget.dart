import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';

/// 限价平仓必须填写正数价格；兼容输入框的千分位，不把空值当作 0 提交。
Decimal? parseFuturesCloseLimitPrice(String text) {
  final price = Decimal.tryParse(text.trim().replaceAll(',', ''));
  return price != null && price > Decimal.zero ? price : null;
}

/// 平仓输入超过可平上限时回填上限；空值、无效值和上限内输入交由原校验处理。
TextEditingValue clampFuturesCloseQuantityInput(
    TextEditingValue value, String maximum) {
  final input = Decimal.tryParse(value.text);
  final limit = Decimal.tryParse(maximum);
  if (input == null || limit == null || limit < Decimal.zero || input <= limit) {
    return value;
  }
  return TextEditingValue(
    text: maximum,
    selection: TextSelection.collapsed(offset: maximum.length),
  );
}

Future<void> showCloseBottomSheet(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required MSXFuturesPositionModel data,
  required Function() closePositionCallback,
  required Function() dealPosition,
}) async {
  final limitOnly = await loadRwaFuturesLimitOnly(context, market: coinType,
      symbols: [MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: data.symbol)]);
  if (limitOnly == null || !context.mounted) return;
  MSXUserBehaviorTracker().trackPageView('仓位平仓弹框', isDialog: true, extraData: {
    "symbol": data.symbol,
    "origQty": data.positionSize,
    "positionSide": data.positionSide,
    'isolatedMargin': data.isolatedMargin
  });
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCFuturesClosePopWidget(
            limitOnly: limitOnly,
            coinType: coinType,
            positionModel: data,
            closePositionCallback: closePositionCallback,
            dealPosition: dealPosition);
      });
}

class MSXJCFuturesClosePopWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesClosePopWidget({
    super.key,
    required this.coinType,
    required this.positionModel,
    required this.closePositionCallback,
    required this.dealPosition,
    this.limitOnly = false,
  });

  ///
  final MSXKlineMarketType coinType;

  /// 持仓列表的数据
  final MSXFuturesPositionModel positionModel;

  final Function() closePositionCallback;
  final Function() dealPosition;
  final bool limitOnly;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXJCFuturesClosePopWidgetState();
}

class MSXJCFuturesClosePopWidgetState
    extends ConsumerState<MSXJCFuturesClosePopWidget> {
  ///
  MSXKlineMarketType get _coinType => widget.coinType;

  ///
  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: _coinType));
  }

  /// 是否选择了市价
  late bool _isSelectedMarketPrice = true;
  late bool _limitOnly;

  /// 市价
  TextEditingController? _textController;

  ///
  final _textFocusNode = FocusNode();

  /// 数量
  TextEditingController? _countController;

  ///
  final _focusNode = FocusNode();

  /// 持仓数量
  Decimal get _maxZhang {
    return widget.positionModel.positionSize.decimal;
  }

  late Decimal _maxAmounts;

  ///
  final _floatMarginsProvider =
      StateProvider((ref) => "0".decimal.formatString(digits: 2));

  ///
  final _floatMarginsColorProvider = StateProvider<Color?>((ref) => null);

  ///
  MSXFuturesSymbolModel get _symbolModel {
    return MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: widget.positionModel.symbol);
  }

  ///
  String get _latestPrice {
    return ref.read(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)));
  }

  ///
  MSXUnitType get _unitType {
    return ref.read(futuresStateProvider(type: _coinType)).unitType;
  }

  ///
  // 保存滑杆已经对齐的张数，避免显示金额再反算百分比产生二次舍入。
  Decimal? _sliderOrderQuantity;
  bool _updatingSliderQuantity = false;

  int get _countF {
    if (_unitType == MSXUnitType.cont) return 0;
    if (_unitType == MSXUnitType.amount) return _symbolModel.contractSize.decimal.scale;
    return MSXFuturesDataCenter.getCountPrecision(
        coinType: _coinType, symbolM: _symbolModel);
  }

  ///
  final GlobalKey<MSXJCDiamondNodeSlisderState> _slisderStateKey = GlobalKey();

  //
  static const double _inputViewHeight = 40;

  //
  String getQty({Decimal? zhang}) {
    zhang ??= MSXFuturesOrderQuantity.floor(_maxZhang, minQty: _symbolModel.minQty.decimal);
    final price = _latestPrice.decimal
        .formatString(digits: _symbolModel.pricePrecision)
        .removeGroupingSeparator()
        .toString();
    final qty = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: _coinType.isUBased,
      zhang: zhang,
      par: _symbolModel.contractSize.toString(),
      price: price,
      lever: widget.positionModel.leverage,
    );
    return qty.decimal.scaleString(digits: _countF);
  }

  void _initUIData() {
    _textController = TextEditingController();
    _textController?.addListener(() {
      _updateFloatMargins();
    });

    _countController = TextEditingController();
    _countController?.addListener(() {
      if (!_updatingSliderQuantity) _sliderOrderQuantity = null;
      final controller = _countController!;
      final qty = getQty();
      final limited = clampFuturesCloseQuantityInput(controller.value, qty);
      // 超限输入立即回填可交易上限，缓存对应张数；嵌套监听同步滑杆和盈亏。
      // 写回期间保留缓存，避免金额显示值反算时再次舍入；后续手动编辑会清除缓存。
      if (limited != controller.value) {
        _sliderOrderQuantity = MSXFuturesOrderQuantity.floor(
            _maxZhang, minQty: _symbolModel.minQty.decimal);
        _updatingSliderQuantity = true;
        try {
          controller.value = limited;
        } finally {
          _updatingSliderQuantity = false;
        }
        return;
      }
      final text = controller.text;
      double progress = qty.decimal > Decimal.zero
          ? (text.decimal | qty.decimal).toDouble() : 0;
      if (progress > 1) progress = 1;
      _slisderStateKey.currentState?.updateValue(progress);
      _updateFloatMargins();
    });
  }

  void _initData() {
    ///
    _updateFloatMargins();

    /// 设置输入框最大值
    _countController!.text = _maxAmounts.toString();

    /// 设置市价的输入框
    // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
    final latestPrice = ref.read(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)));
    final price = latestPrice.decimal
        .formatString(digits: _symbolModel.pricePrecision)
        .removeGroupingSeparator()
        .toString();
    // String textFieldText =
    //     _isSelectedMarketPrice ? context.l10n().market_price : price;
    String textFieldText =
        (price.decimal > Decimal.zero ? price : '');
    _textController!.text = textFieldText;
  }

  /// 更新预计盈亏的值和颜色
  void _updateFloatMargins() {
    final progress = _slisderStateKey.currentState?.value.decimal ?? 1.decimal;

    if ((!_isSelectedMarketPrice && _textController!.text.isEmpty) ||
        progress == Decimal.zero) {
      Color valueColor = context.cvColors().textFirst;
      ref.read(_floatMarginsProvider.notifier).update((state) => '--');
      ref
          .read(_floatMarginsColorProvider.notifier)
          .update((state) => valueColor);
      return;
    }

    /// 预计盈亏
    /// 张数
    final zhang = _sliderOrderQuantity ?? MSXFuturesDataCenter.getZhang(
        coinType: _coinType,
        symbol: _symbolModel.symbol,
        count: _countController?.text ?? '');
    final expectedPl = MSXFuturesPositionMath(
            coinType: _coinType, position: widget.positionModel)
        .mathFloatProfit_isolated(
      zhang: zhang,
      inputPrice: _isSelectedMarketPrice ? null : _textController!.text.decimal,
    );
    late String expectedPlFormat = expectedPl.toDecimalString(
            minDigits: _symbolModel.coinPrecision,
            scale: _symbolModel.coinPrecision) ??
        "--";
    Color valueColor = context.cvColors().positive;
    if (expectedPl.decimal > 0.decimal) {
      expectedPlFormat = "+$expectedPlFormat";
      valueColor = context.cvColors().positive;
    } else if (expectedPl.decimal < 0.decimal) {
      expectedPlFormat = expectedPlFormat;
      valueColor = context.cvColors().negative;
    } else {
      expectedPlFormat = expectedPlFormat;
      valueColor = context.cvColors().positive;
    }
    ref
        .read(_floatMarginsProvider.notifier)
        .update((state) => expectedPlFormat);
    ref.read(_floatMarginsColorProvider.notifier).update((state) => valueColor);
  }

  @override
  void initState() {
    super.initState();
    _limitOnly = widget.limitOnly && _coinType == MSXKlineMarketType.rwaFutures;
    _isSelectedMarketPrice = !_limitOnly;
    _initUIData();
    _addListener();
    _maxAmounts = getQty().decimal;
    Future.delayed(Duration.zero).then((value) {
      if (mounted) _initData();
    });
  }

  void _addListener() {
    _focusNode.addListener(() {
      if (_focusNode.hasFocus == false) {
        final amounts = _countController!.text.decimal;
        double progress = 0;
        Decimal zhang = Decimal.zero;
        final maxAmounts = getQty().decimal;
        String text = "";
        if (amounts > maxAmounts) {
          progress = 1;
          zhang = progress.decimal * _maxZhang;
          text = getQty(zhang: zhang);
        } else if (amounts <= 0.decimal) {
          progress = 0;
          zhang = progress.decimal * _maxZhang;
          text = getQty(zhang: zhang);
        } else {
          progress = (amounts | maxAmounts).toDouble();
          text = amounts.formatString(digits: _countF);
        }
        _slisderStateKey.currentState?.updateValue(progress);
        _updateFloatMargins();
      }
    });

    _textFocusNode.addListener(() {
      if (_textFocusNode.hasFocus == false) {
        if (_isSelectedMarketPrice) {
          _textController!.text = context.l10n().market_price;
        } else {
          // if () {
          //
          // }
          // String? amountsText = _textController!.text.decimal
          //     .formatString(digits: _symbolModel.pricePrecision)
          //     .removeGroupingSeparator()
          //     .toString();
          // _textController!.text = amountsText;
          _updateFloatMargins();
        }
      } else {
        if (_isSelectedMarketPrice) {
          setState(() {
            _isSelectedMarketPrice = false;
            _marketLimitPriceHasChanged();
          });
        }
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)), (previous, next) {
      // 最新价变化同时刷新价值单位下的可平上限，输入框保留用户当前输入。
      setState(() => _maxAmounts = getQty().decimal);
      _updateFloatMargins();
    });
    ref.listen(
        futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap),
        (previous, next) {
      _updateFloatMargins();
    });

    ///
    final coinDes = _coinType.regularPriceUnit();

    ///
    String entryPrice = widget.positionModel.entryPrice.toDecimalString(
            minDigits: _symbolModel.pricePrecision,
            scale: _symbolModel.pricePrecision) ??
        "--";

    /// 持仓数量
    bool foreType = _symbolModel.contractType != "PREDICT" ? false : true;

    ///
    final amountsUnit = foreType == true
        ? "USDT"
        : _coinType.amountsUnit(
            ref: ref, unitType: _unitType, symbolModel: _symbolModel);

    ///
    final singleShowName = widget.positionModel.singleShowName(context) ?? "";
    final futureType = widget.positionModel.futureType(context) ?? "";

    ///
    final direction =
        MSXLongShortDirection.fromSting(widget.positionModel.positionSide) ??
            MSXLongShortDirection.LONG;

    ///
    String leverTypeText = widget.positionModel.positionType == "ISOLATED"
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    String leverText = '${widget.positionModel.leverage}X';

    return Container(
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
      padding: EdgeInsets.only(
          bottom: kJCScreenUtil.sheetBottomPadding +
              MSXJCScreenUtil.getKeyboardH(context)),
      child: SafeArea(
        maintainBottomViewPadding: true,
        child: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.only(
                bottom: kJCScreenUtil.sheetBottomPadding,
              ),
              decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8))),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        MSXJCFuturesSheetTitleWidget(
                            coinType: _coinType,
                            title: context.l10n().futures_close,
                            singleShowName: singleShowName,
                            futureType: futureType,
                            direction: direction,
                            leverTypeText: leverTypeText,
                            leverText: leverText,
                            isClose: true),

                        /// 开仓均价
                        _getTitleValueWidget(4, context.l10n().jc_entry_price,
                            value: "$entryPrice $coinDes"),

                        /// 当前价格
                        Consumer(
                          builder: (context, ref, child) {
                            // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
                            final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
                                .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)));
                            String currentPrice = latestPrice.toDecimalString(
                                    minDigits: _symbolModel.pricePrecision,
                                    scale: _symbolModel.pricePrecision) ??
                                "--";
                            return _getTitleValueWidget(
                                4, context.l10n().jc_current_price,
                                value: "$currentPrice $coinDes");
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 16,
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        /// 平仓价格的输入框
                        _closeRateWidget(),
                        const SizedBox(
                          height: 16,
                        ),

                        /// 数量输入框
                        _numberInputWidget(),

                        /// 滑竿
                        _customSlider(),

                        /// 持仓数量
                        _getTitleValueWidget(
                          16,
                          context.l10n().futures_size,
                          value: "${_maxAmounts.toString()} $amountsUnit",
                          // buttonCallBack: () {
                          //   /// 全部
                          //   _slisderStateKey.currentState?.selectedAll();
                          //   BigInt zhang =
                          //       (1.decimal * _maxZhang.decimal).toBigInt();
                          //   _countController!.text = getQty(zhang: zhang);
                          //   FocusManager.instance.primaryFocus?.unfocus();
                          //   _updateFloatMargins();
                          // },
                        ),

                        /// 预计盈亏
                        Consumer(
                          builder: (context, ref, child) {
                            final floatMargins =
                                ref.watch(_floatMarginsProvider);
                            final floatMarginsColor =
                                ref.watch(_floatMarginsColorProvider);
                            return _getTitleValueWidget(
                                4, context.l10n().futures_expected_pl,
                                value: "$floatMargins ${_symbolModel.coinUnit}",
                                valueColor: floatMarginsColor);
                          },
                        ),
                      ],
                    ),
                  ),

                  ///
                  _bottomButtonWidget(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _getTitleValueWidget(
    double top,
    String title, {
    String? value,
    Color? valueColor,
    Function()? buttonCallBack,
  }) {
    ///
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Row(
        children: [
          Text(
            title,
            style: context.cvColors().textThird.s12W400,
          ),
          const Expanded(child: SizedBox()),
          if (value != null && value.isNotEmpty)
            Text(
              value,
              style: (valueColor ?? context.cvColors().textFirst).s12W500,
            )
          else
            const SizedBox(),
          const SizedBox(
            width: 6.5,
          ),
          if (buttonCallBack != null)
            InkWell(
              onTap: () {
                buttonCallBack();
              },
              child: Text(
                context.l10n().all,
                style: context.cvColors().main.s12W500,
              ),
            )
          else
            const SizedBox(),
        ],
      ),
    );
  }

  /// 平仓价格的输入框
  Widget _closeRateWidget() {
    return SizedBox(
      height: _inputViewHeight,
      child: Row(
        children: [
          Expanded(
              child: MSXCommonTradeTextfieldWidget(
            focusNode: _textFocusNode,
            controller: _textController!,
            enableInput: !_isSelectedMarketPrice,
            rightText: _futuresState.symbolM.quoteCoin.toUpperCase(),
            hintText: _isSelectedMarketPrice
                ? context.l10n().market_price
                : context.l10n().jc_closing_price,
            topText:
                '${context.l10n().jc_closing_price}(${_futuresState.symbolM.quoteCoin.toUpperCase()})',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              // 限制小数位数
              MSXNumberTextInputFormatter(
                decimalDigits: _symbolModel.pricePrecision,
              ),
            ],
          )),
          const SizedBox(width: 12),
          InkWell(
            onTap: () {
              if (_limitOnly) return;
              setState(() {
                _isSelectedMarketPrice = !_isSelectedMarketPrice;
              });
              FocusManager.instance.primaryFocus?.unfocus();
              _marketLimitPriceHasChanged();
            },
            child: Container(
              height: _inputViewHeight,
              padding: const EdgeInsets.symmetric(horizontal: 40),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Text(
                _isSelectedMarketPrice
                    ? context.l10n().market_price
                    : context.l10n().jc_limit_price,
                style: context.cvColors().textFirst.s12W500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 数量
  Widget _numberInputWidget() {
    final unit = _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
    return MSXCommonTradeTextfieldWidget(
      inputFormatters: [MSXFuturesQuantityFormatter(
        digits: _countF,
        onRejected: () => XCMToast.error(context.l10n().futures_quantity_precision_error.format(['$_countF'])),
      )],
      controller: _countController!,
      focusNode: _focusNode,
      hintText: context.l10n().count,
      rightText: unit,
      topText: '${context.l10n().count}($unit)',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
  }

  /// 滑竿
  Widget _customSlider() {
    double screenWidth = MediaQuery.of(context).size.width;
    double sliderWidth = screenWidth - 16 * 2;
    return Container(
      height: 20,
      margin: const EdgeInsets.only(top: 4),
      child: MSXJCDiamondNodeSlisder(
        key: _slisderStateKey,
        width: sliderWidth,
        maxValue: 100,
        value: 1,
        bubbleUnit: "%",
        isEnabled: true,
        isShowBubble: false,
        valueChanged: (value) {
          final zhang = MSXFuturesOrderQuantity.floor(
            _maxZhang * value.decimal | 100.decimal,
            minQty: _symbolModel.minQty.decimal,
          );
          _sliderOrderQuantity = zhang;
          _updatingSliderQuantity = true;
          _countController!.text = getQty(zhang: zhang);
          _updatingSliderQuantity = false;
          _updateFloatMargins();
        },
      ),
    );
  }

  /// 底部按钮
  Widget _bottomButtonWidget() {
    double screenWidth = MediaQuery.of(context).size.width;
    double buttonWidth = screenWidth - 16 * 2;
    return InkWell(
      onTap: () {
        EasyDebounce.debounce("close-order", const Duration(milliseconds: 500),
            () {
          _createCloseOrder();
        });
      },
      child: Container(
        margin: const EdgeInsets.only(top: 32, bottom: 0),
        width: buttonWidth,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().bgInversePrimary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          context.l10n().confirm,
          style: context.cvColors().textInverseMain.s16W500,
        ),
      ),
    );
  }

  // 更新市价和限价的状态
  void _marketLimitPriceHasChanged() {
    // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
    final latestPrice = ref.read(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)));
    final price = latestPrice.decimal
        .formatString(digits: _symbolModel.pricePrecision)
        .removeGroupingSeparator()
        .toString();
    String textFieldText =
        _isSelectedMarketPrice ? context.l10n().market_price : price;
    _textController!.text = textFieldText;
    _updateFloatMargins();
  }

  // 创建持仓平仓订单
  void _createCloseOrder() async {
    // 弹窗停留期间可能从开市转为休市，提交前再次检查，禁止用旧状态发市价单。
    final limitOnly = await loadRwaFuturesLimitOnly(context,
        market: _coinType, symbols: [_symbolModel]);
    if (limitOnly == null || !mounted) return;
    if (limitOnly && widget.positionModel.welfareAccount == true) {
      showRwaFuturesMarketClosedTip(context);
      return;
    }
    if (limitOnly && _isSelectedMarketPrice) {
      setState(() {
        _limitOnly = true;
        _isSelectedMarketPrice = false;
      });
      _marketLimitPriceHasChanged();
      showRwaFuturesMarketClosedTip(context);
      return;
    }
    final symbol = widget.positionModel.symbol;
    // 滑杆数量直接复用已对齐的张数；手动输入按当前单位换算，不再由百分比反算。
    final inputZhang = _sliderOrderQuantity ?? MSXFuturesDataCenter.getZhang(
      coinType: _coinType,
      symbol: symbol,
      count: _countController?.text ?? '0',
    );
    // 输入阶段已限制上限；提交仍复核整数张、最小量和可平数量，超限时不静默改单。
    if (!MSXFuturesOrderQuantity.isValid(inputZhang, minQty: _symbolModel.minQty.decimal)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, _symbolModel, inputZhang));
      return;
    }
    if (inputZhang > _maxZhang) {
      XCMToast.error(context.l10n().toast_num_can_close_max_error);
      return;
    }
    final orderQuantity = MSXFuturesOrderQuantity.serialize(inputZhang, minQty: _symbolModel.minQty.decimal);

    final positionSide = widget.positionModel.positionSide;
    final orderSide = widget.positionModel.isLong ? "SELL" : "BUY";
    final orderType = _isSelectedMarketPrice ? "MARKET" : "LIMIT";
    MSXUserBehaviorTracker()
        .trackButtonClick('合约仓位平仓确认按钮点击', screenName: '合约仓位平仓弹框', extraData: {
      "symbol": symbol,
      "orderSide": orderSide,
      "orderType": orderType,
      "origQty": inputZhang.toString(),
      "positionSide": positionSide,
      'welfareClose': widget.positionModel.welfareAccount == true,
    });
    // 体验金平仓
    if (widget.positionModel.welfareAccount == true) {
      widget.closePositionCallback();
      MSXLoading.show();
      print("平仓 close_pop_widget_1");
      MSXFuturesRepository(type: _coinType)
          .createOrder(
        welfareClose: "true",
        symbol: symbol,
        orderSide: orderSide,
        orderType: "MARKET",
        origQty: orderQuantity,
        positionSide: positionSide,
        timeInForce: "IOC",
        reduceOnly: futuresCloseReduceOnly(_coinType),
        isFastClose: true.toString(),
        instrumentId: _coinType == MSXKlineMarketType.rwaFutures
            ? _symbolModel.instrumentId
            : null,
        stockType: _coinType == MSXKlineMarketType.rwaFutures
            ? widget.positionModel.stockType ?? _symbolModel.stockType
            : null,
      )
          .then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().delegated_successfully);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        //不调http，处理ws逻辑
        // 手动刷新1次持仓数据
        // ref.invalidate(refreshPositionDataProvoider);
        // ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
      }).onError((error, stackTrace) {
        print("平仓接口报错了");
        widget.dealPosition.call();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
      return;
    }

    final rawPrice = _textController!.text.trim();
    final parsedPrice = parseFuturesCloseLimitPrice(rawPrice);
    // 休市默认限价时可能还没有行情填价，不能把空输入转换为 0 后提交。
    if (!_isSelectedMarketPrice &&
        (parsedPrice == null || parsedPrice <= Decimal.zero)) {
      return XCMToast.error(context.l10n().jc_enter_price);
    }
    final price = parsedPrice?.toString() ?? '';
    widget.closePositionCallback();
    MSXLoading.show();
    print("平仓 close_pop_widget_2");
    MSXFuturesRepository(type: _coinType)
        .createOrder(
            symbol: symbol,
            orderSide: orderSide,
            orderType: orderType,
            origQty: orderQuantity,
            positionSide: positionSide,
            timeInForce: _isSelectedMarketPrice ? "IOC" : "GTC",
            price: _isSelectedMarketPrice ? null : price,
            reduceOnly: futuresCloseReduceOnly(_coinType),
            instrumentId: _coinType == MSXKlineMarketType.rwaFutures
                ? _symbolModel.instrumentId
                : null,
            stockType: _coinType == MSXKlineMarketType.rwaFutures
                ? widget.positionModel.stockType ?? _symbolModel.stockType
                : null)
        .then((value) {
      MSXLoading.dismiss();
      if (mounted) {
        XCMToast.success(context.l10n().delegated_successfully);
        // 判断当前展示的页面是否是本弹框再关闭
        if (ModalRoute.of(context)?.isCurrent == true && context.canPop()) {
          context.pop();
        }
      }
      //不调http，处理ws逻辑
      // // 手动刷新1次持仓数据
      // ref.invalidate(refreshPositionDataProvoider);
      // ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    }).onError((error, stackTrace) {
      print("平仓接口报错了");
      widget.dealPosition.call();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }
}
