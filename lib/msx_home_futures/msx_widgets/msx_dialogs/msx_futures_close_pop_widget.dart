import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_home_math.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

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
  MSXKlineMarketType? displayMarket,
  required MSXFuturesPositionModel data,
  required Function() closePositionCallback,
  required Function() dealPosition,
  MSXFuturesFollowUpSubmissionGuard? submissionGuard,
}) async {
  final account = MSXUserInfoManager().getUserInfo()?.token;
  final limitOnly = await loadRwaFuturesLimitOnly(context, market: coinType,
      symbols: [MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: data.symbol)]);
  if (limitOnly == null || !context.mounted ||
      account != MSXUserInfoManager().getUserInfo()?.token) {
    return;
  }
  MSXUserBehaviorTracker().trackPageView('仓位平仓弹框', isDialog: true, extraData: {
    "symbol": data.symbol,
    "origQty": data.positionSize,
    "positionSide": data.positionSide,
    'isolatedMargin': data.isolatedMargin
  });
  await showModalBottomSheet<void>(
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
            submissionGuard: submissionGuard,
            coinType: coinType,
            displayMarket: displayMarket,
            positionModel: data,
            closePositionCallback: closePositionCallback,
            dealPosition: dealPosition);
      });
}

class MSXJCFuturesClosePopWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesClosePopWidget({
    super.key,
    required this.coinType,
    this.displayMarket,
    required this.positionModel,
    required this.closePositionCallback,
    required this.dealPosition,
    this.limitOnly = false,
    this.repository,
    this.submissionGuard,
  });

  ///
  final MSXKlineMarketType coinType;
  final MSXKlineMarketType? displayMarket;

  /// 持仓列表的数据
  final MSXFuturesPositionModel positionModel;

  final Function() closePositionCallback;
  final Function() dealPosition;
  final bool limitOnly;
  final MSXFuturesRepository? repository;
  final MSXFuturesFollowUpSubmissionGuard? submissionGuard;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXJCFuturesClosePopWidgetState();
}

class MSXJCFuturesClosePopWidgetState
    extends ConsumerState<MSXJCFuturesClosePopWidget> {
  final _closeSubmission = MSXFuturesFollowUpSubmissionGuard();
  final _account = MSXUserInfoManager().getUserInfo()?.token;
  ///
  MSXKlineMarketType get _coinType => widget.coinType;

  ///
  MSXKlineMarketType get _displayMarket => widget.displayMarket ?? _coinType;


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

  /// 已被平仓委托占用的张数不能再次用于平仓。
  Decimal get _maxZhang => MSXFuturesMath.closableQuantity(widget.positionModel);

  Decimal get _minimum =>
      MSXFuturesOrderQuantity.minimum(_symbolModel.tradeMinQty.decimal);

  Decimal get _maxOrderQuantity =>
      MSXFuturesOrderQuantity.floor(_maxZhang, minQty: _minimum);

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
    return ref.read(futuresStateProvider(type: _displayMarket)).unitType;
  }

  // 默认 100%、滑杆和超限回填都保留原始张数，手动编辑才按显示单位反算。
  Decimal? _selectedOrderQuantity;

  Decimal get _inputZhang =>
      _selectedOrderQuantity ?? _manualInputZhang(_unitType);

  Decimal _manualInputZhang(MSXUnitType unit) {
    final price = _latestPrice;
    final zhang = MSXUnitConverter.getDecimalZhang(
      unitType: unit,
      sideType: widget.positionModel.isLong
          ? MSXLongShortDirection.LONG
          : MSXLongShortDirection.SHORT,
      isUBased: _coinType.isUBased,
      par: _symbolModel.tradeContractSize,
      amounts: _countController?.text ?? '',
      inputPrice: price,
      newestPrice: price,
      leverage: BigInt.from(widget.positionModel.leverage),
    );
    if (unit == MSXUnitType.cont || unit == MSXUnitType.amount) return zhang;
    return MSXFuturesOrderQuantity.floor(zhang, minQty: _minimum);
  }

  int get _countF {
    if (_unitType == MSXUnitType.cont) return 0;
    if (_unitType == MSXUnitType.amount) {
      return _symbolModel.tradeContractSize.decimal.scale;
    }
    return MSXFuturesDataCenter.getCountPrecision(
        coinType: _coinType, symbolM: _symbolModel);
  }

  ///
  final GlobalKey<MSXJCDiamondNodeSlisderState> _slisderStateKey = GlobalKey();

  //
  static const double _inputViewHeight = 40;

  String? _displayQuantity(Decimal zhang) {
    final qty = MSXUnitConverter.getShowDecimalAmounts(
      unitType: _unitType,
      isUBased: _coinType.isUBased,
      zhang: zhang,
      par: _symbolModel.tradeContractSize,
      price: _latestPrice,
      lever: widget.positionModel.leverage,
    );
    final amount = Decimal.tryParse(qty);
    if (amount == null) return null;
    final formatted = amount.scaleString(digits: _countF).decimal;
    return (formatted == Decimal.zero ? amount : formatted).toString();
  }

  void _selectQuantity(Decimal zhang) {
    _selectedOrderQuantity = zhang;
    final text = _displayQuantity(zhang) ?? '';
    final controller = _countController!;
    if (text != controller.text) {
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    _updateQuantityProgress();
  }

  void _updateQuantityProgress() {
    final percent = MSXUnitConverter.amountPercent(
      amount: _inputZhang,
      maximum: _maxOrderQuantity,
    );
    _slisderStateKey.currentState?.updateValue(percent.shift(-2).toDouble());
    _updateFloatMargins();
  }

  void _onQuantityChanged(String _) {
    _selectedOrderQuantity = null;
    final controller = _countController!;
    final maximum = _displayQuantity(_maxOrderQuantity);
    if (maximum != null &&
        clampFuturesCloseQuantityInput(controller.value, maximum) !=
            controller.value) {
      _selectQuantity(_maxOrderQuantity);
      return;
    }
    _updateQuantityProgress();
  }

  void _initUIData() {
    _textController = TextEditingController();
    _textController?.addListener(_updateFloatMargins);
    _selectedOrderQuantity = _maxOrderQuantity;
    _countController = TextEditingController(
      text: _displayQuantity(_maxOrderQuantity),
    );
  }

  void _initData() {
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
    final zhang = _inputZhang;
    if ((!_isSelectedMarketPrice && _textController!.text.isEmpty) ||
        zhang <= Decimal.zero) {
      Color valueColor = context.cvColors().textFirst;
      ref.read(_floatMarginsProvider.notifier).update((state) => '--');
      ref
          .read(_floatMarginsColorProvider.notifier)
          .update((state) => valueColor);
      return;
    }

    /// 预计盈亏
    final expectedPl = MSXFuturesPositionMath(
            coinType: _displayMarket, position: widget.positionModel, symbolM: _symbolModel)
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initData();
        _updateQuantityProgress();
      }
    });
  }

  void _addListener() {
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
    _textController?.dispose();
    _countController?.dispose();
    _textFocusNode.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
        futuresStateProvider(type: _coinType)
            .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)), (previous, next) {
      // 行情变化只更新所选张数的显示值，手动输入继续按最新行情计算。
      final selected = _selectedOrderQuantity;
      if (selected != null) {
        _selectQuantity(selected);
      } else {
        _updateQuantityProgress();
      }
      setState(() {});
    });
    ref.listen(futuresStateProvider(type: _displayMarket).select((v) => v.unitType),
        (previous, next) {
      // 单位切换时先保留旧单位对应的张数，再按新单位回填。
      _selectQuantity(_selectedOrderQuantity ?? _manualInputZhang(previous ?? next));
      setState(() {});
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

    final amountsUnit = _coinType.amountsUnit(
        ref: ref, unitType: _unitType, symbolModel: _symbolModel);
    final singleShowName = widget.positionModel.singleShowName(context);
    final futureType = widget.positionModel.futureType(context);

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

                        /// 可平数量
                        _getTitleValueWidget(
                          16,
                          context.l10n().futures_avail_size,
                          value:
                              "${_displayQuantity(_maxOrderQuantity) ?? '--'} $amountsUnit",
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
            rightText: _symbolModel.quoteCoin.toUpperCase(),
            hintText: _isSelectedMarketPrice
                ? context.l10n().market_price
                : context.l10n().jc_closing_price,
            topText:
                '${context.l10n().jc_closing_price}(${_symbolModel.quoteCoin.toUpperCase()})',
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
    final unit = _coinType.amountsUnit(
        ref: ref, unitType: _unitType, symbolModel: _symbolModel);
    return MSXCommonTradeTextfieldWidget(
      inputFormatters: [MSXFuturesQuantityFormatter(
        digits: _countF,
        onRejected: () => XCMToast.error(context.l10n().futures_quantity_precision_error.format(['$_countF'])),
      )],
      controller: _countController!,
      onChanged: _onQuantityChanged,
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
          _selectQuantity(MSXUnitConverter.getSliderZhang(
            maximum: _maxZhang,
            percent: value,
            minimum: _minimum,
          ));
        },
      ),
    );
  }

  /// 底部按钮
  Widget _bottomButtonWidget() {
    double screenWidth = MediaQuery.of(context).size.width;
    double buttonWidth = screenWidth - 16 * 2;
    return InkWell(
      onTap: () => (widget.submissionGuard ?? _closeSubmission).runAction(_createCloseOrder),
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
  Future<void> _createCloseOrder() async {
    if (_account != MSXUserInfoManager().getUserInfo()?.token) return;
    // 弹窗停留期间可能从开市转为休市，提交前再次检查，禁止用旧状态发市价单。
    final limitOnly = await loadRwaFuturesLimitOnly(context,
        market: _coinType, symbols: [_symbolModel]);
    if (limitOnly == null || !mounted ||
        _account != MSXUserInfoManager().getUserInfo()?.token) {
      return;
    }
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
    final inputZhang = _inputZhang;
    // 输入阶段已限制上限；提交仍复核整数张、最小量和可平数量，超限时不静默改单。
    if (!MSXFuturesOrderQuantity.isValid(inputZhang, minQty: _minimum)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, _symbolModel, inputZhang));
      return;
    }
    if (inputZhang > _maxZhang) {
      XCMToast.error(context.l10n().toast_num_can_close_max_error);
      return;
    }
    final orderQuantity = MSXFuturesOrderQuantity.serialize(inputZhang, minQty: _minimum);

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
    final isWelfare = widget.positionModel.welfareAccount == true;
    final rawPrice = _textController?.text.trim() ?? '';
    final parsedPrice = parseFuturesCloseLimitPrice(rawPrice);
    // 休市默认限价时可能还没有行情填价，不能把空输入转换为 0 后提交。
    if (!isWelfare && !_isSelectedMarketPrice && parsedPrice == null) {
      XCMToast.error(context.l10n().jc_enter_price);
      return;
    }
    final repository = widget.repository ?? MSXFuturesRepository(type: _coinType);
    widget.closePositionCallback();
    try {
      await runFuturesOrderRequest(
        showLoading: () => MSXLoading.show(blockTouches: true),
        dismissLoading: () => MSXLoading.dismiss(),
        request: () => repository.createOrder(
          welfareClose: isWelfare ? 'true' : null,
          symbol: symbol,
          orderSide: orderSide,
          orderType: isWelfare ? 'MARKET' : orderType,
          origQty: orderQuantity,
          positionSide: positionSide,
          timeInForce: isWelfare || _isSelectedMarketPrice ? 'IOC' : 'GTC',
          price: isWelfare || _isSelectedMarketPrice ? null : parsedPrice?.toString(),
          reduceOnly: futuresCloseReduceOnly(_coinType),
          isFastClose: isWelfare ? 'true' : null,
          instrumentId: _coinType == MSXKlineMarketType.rwaFutures
              ? _symbolModel.instrumentId
              : null,
          stockType: _coinType == MSXKlineMarketType.rwaFutures
              ? widget.positionModel.stockType ?? _symbolModel.stockType
              : null,
        ),
      );
      if (mounted && _account == MSXUserInfoManager().getUserInfo()?.token) {
        XCMToast.success(context.l10n().delegated_successfully);
      }
    } catch (error) {
      logger.e('合约平仓请求失败：${error.runtimeType}');
      if (mounted && _account == MSXUserInfoManager().getUserInfo()?.token) {
        widget.dealPosition.call();
      }
    }
    if (!mounted || _account != MSXUserInfoManager().getUserInfo()?.token) return;
    final route = ModalRoute.of(context);
    if (route?.isCurrent == true) route?.navigator?.maybePop();
  }
}
