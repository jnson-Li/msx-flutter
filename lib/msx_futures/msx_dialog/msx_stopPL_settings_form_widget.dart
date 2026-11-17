import 'package:msx/msx_futures/msx_math/msx_futures_exact_decimal.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_dialog_data.dart';
// ignore_for_file: file_names, constant_identifier_names
import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_type_dialog.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_stop_pl_math.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_select_trigger_type_dialog.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:keyboard_actions/keyboard_actions.dart';

import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

// 弹窗点击确认按钮事件
class MSXFuturesStopPLConfirmEvent {}

// 修改订单的provider
final modifyOrderPriceProvider = StateProvider((ref) => 0.decimal); // 价格
final modifyOrderZhangProvider = StateProvider((ref) => 0.decimal); // 张数量

enum MSXFuturesStopPLSettingsTabType {
  order, // 下单区止盈止损
  fixed, // 持仓止盈止损-固定数量
  all, // 持仓止盈止损-全部仓位
  copyTrade, //跟单止盈止损
  modifyOrder, // 修改订单
}

enum MSXFuturesStopPLInputType {
  p_trigger,
  p_delegate,
  p_updown,
  l_trigger,
  l_delegate,
  l_updown,
  amounts,
}

Decimal _maxPresent = 25.decimal;

class MSXFuturesStopPLSettingsFormWidget extends ConsumerStatefulWidget {
  const MSXFuturesStopPLSettingsFormWidget({
    super.key,
    required this.coinType,
    required this.tabType,
    this.isUpdate = false,
    this.positionM,
    this.isEnableConfirmBlock,
    this.forceLimitOnly = false,
  });
  final MSXKlineMarketType coinType;
  final MSXFuturesStopPLSettingsTabType tabType;
  final MSXFuturesPositionModel? positionM;
  final bool isUpdate;
  final Function(bool value)? isEnableConfirmBlock;
  final bool forceLimitOnly;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_FuturesStopPLSettingsFormWidgetState();
  }
}

class MSX_FuturesStopPLSettingsFormWidgetState extends ConsumerState<MSXFuturesStopPLSettingsFormWidget>
    with LifecycleAware, LifecycleMixin {
  late Decimal _maxAmounts;
  bool _quantityReady = true;
  late Decimal _maxZhang;
  late bool _enableStopProfit;
  late bool _enableStopLoss;
  late MSXJCCoinSelectedPrice _priceType;
  late StreamSubscription<MSXFuturesStopPLConfirmEvent> _confirmEvent;
  late ProviderContainer _providerContainer;

  @override
  void didChangeDependencies() {
    // LifecycleMixin 在销毁时也会派发 invisible，提前保存容器以免访问已失效的 WidgetRef。
    _providerContainer = ProviderScope.containerOf(context, listen: false);
    super.didChangeDependencies();
  }

  ///
  late bool _pMarketSelected;
  late bool _lMarketSelected;
  bool _limitOnlyOverride = false;
  bool get _limitOnly => (widget.forceLimitOnly || _limitOnlyOverride) &&
      _coinType == MSXKlineMarketType.rwaFutures &&
      (widget.tabType == MSXFuturesStopPLSettingsTabType.fixed ||
          widget.tabType == MSXFuturesStopPLSettingsTabType.order);
  Decimal _leverValue = 100.decimal;

  ///
  // String _pFloatPLValue = "--";
  final _pFloatPLValueProvider = StateProvider((ref) => "--");

  ///
  // String _lFloatPLValue = "--";
  final _lFloatPLValueProvider = StateProvider((ref) => "--");

  ///
  final _pTriggerController = TextEditingController();
  final _pUpdownController = TextEditingController();
  final _pDelegateController = TextEditingController();
  final _pTriggerFocusNode = FocusNode();
  final _pUpdownFocusNode = FocusNode();
  final _pDelegateFocusNode = FocusNode();

  ///
  final _lTriggerController = TextEditingController();
  final _lUpdownController = TextEditingController();
  final _lDelegateController = TextEditingController();
  final _lTriggerFocusNode = FocusNode();
  final _lUpdownFocusNode = FocusNode();
  final _lDelegateFocusNode = FocusNode();

  ///
  final _amountsController = TextEditingController();
  final _amountsFocusNode = FocusNode();

  ///
  final _slisderStateKey = GlobalKey<MSXJCDiamondNodeSlisderState>();

  int _currentPLever = 0;
  int _currentLLever = 0;

  bool get _isHideDelegate {
    final flag = widget.tabType == MSXFuturesStopPLSettingsTabType.all ||
        widget.tabType == MSXFuturesStopPLSettingsTabType.copyTrade;
    return !flag;
  }

  MSXKlineMarketType get _coinType => widget.coinType;
  bool get _isBuyLong {
    final s = ref.read(_stateProvider);
    return widget.tabType == MSXFuturesStopPLSettingsTabType.order
        ? s.isBuyLong
        : (widget.positionM?.isLong ?? true);
  }

  MSXFuturesSymbolModel get _symbolM {
    if (widget.tabType == MSXFuturesStopPLSettingsTabType.order) {
      return ref.read(futuresStateProvider(type: _coinType)).symbolM;
    } else {
      final symbol = widget.positionM?.symbol ?? "";
      return MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: symbol);
    }
  }

  int get _pricePrecision {
    return _symbolM.pricePrecision;
  }

  MSXUnitType get _unitType {
    return ref.read(futuresStateProvider(type: _coinType)).unitType;
  }

  // 类型输入框精度
  int get _typeInputPrecision {
    return ref.read(stopPLTypeProvider) == MSXStopPLType.pnl ? _symbolM.coinPrecision : 2;
  }

  bool get _showClearP {
    return _pTriggerController.text.isNotEmpty ||
        _pDelegateController.text.isNotEmpty ||
        _pUpdownController.text.isNotEmpty;
  }

  bool get _showClearL {
    return _lTriggerController.text.isNotEmpty ||
        _lDelegateController.text.isNotEmpty ||
        _lUpdownController.text.isNotEmpty;
  }

  Decimal _getLeverage() {
    var leverage = 0.decimal;
    final longshortType = _isBuyLong ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    switch (widget.tabType) {
      case MSXFuturesStopPLSettingsTabType.order:
        leverage =
            ref.read(futuresStateProvider(type: _coinType)).getLeverage(longshortType).decimal;
        break;
      case MSXFuturesStopPLSettingsTabType.fixed:
      case MSXFuturesStopPLSettingsTabType.all:
      case MSXFuturesStopPLSettingsTabType.copyTrade:
      case MSXFuturesStopPLSettingsTabType.modifyOrder:
        leverage = (widget.positionM?.leverage ?? 0).decimal;
        break;
    }
    return leverage;
  }

  Decimal _getZhang() {
    var zhang = 0.decimal;

    final longshortType = _isBuyLong ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    final positionZhang = (widget.positionM?.positionSize ?? "0").decimal;
    switch (widget.tabType) {
      case MSXFuturesStopPLSettingsTabType.order:
        zhang = ref.read(futuresStateProvider(type: _coinType)).getZhang(longshortType);
        break;
      case MSXFuturesStopPLSettingsTabType.fixed:
        // 固定数量计算杠杆比例
        // zhang = (positionZhang * _leverValue | 100.decimal).toBigInt().decimal;
        zhang = MSXFuturesDataCenter.getZhang(
            coinType: _coinType,
            symbol: _symbolM.symbol,
            count: _amountsController.text,
            inputPrice: _getOrderPrice().toString(),
            leverage: _getLeverage().toBigInt());
        break;
      case MSXFuturesStopPLSettingsTabType.all:
        zhang = positionZhang;
        break;
      case MSXFuturesStopPLSettingsTabType.copyTrade:
        zhang = positionZhang;
        break;
      case MSXFuturesStopPLSettingsTabType.modifyOrder:
        zhang = ref.read(modifyOrderZhangProvider);
        break;
    }
    return zhang;
  }

  // 获取止盈止损的委托价格
  Decimal _getOrderPrice() {
    final state = ref.read(futuresStateProvider(type: _coinType));

    var orderPrice = 0.decimal;
    switch (widget.tabType) {
      case MSXFuturesStopPLSettingsTabType.order:
        // 限价单/只做Maker返回输入框价格
        if (state.orderType != MSXFuturesOrderType.MARKET) {
          return state.priceInputValue.decimal;
        }
        orderPrice = MSXFuturesDataCenter.getMathPrice(
                coinType: _coinType, symbol: _symbolM.symbol, priceType: _priceType)
            .decimal;
        break;
      case MSXFuturesStopPLSettingsTabType.fixed:
      case MSXFuturesStopPLSettingsTabType.all:
      case MSXFuturesStopPLSettingsTabType.copyTrade:
        orderPrice = (widget.positionM?.entryPrice ?? "0").decimal;
        break;
      case MSXFuturesStopPLSettingsTabType.modifyOrder:
        orderPrice = ref.read(modifyOrderPriceProvider);
        break;
    }
    return orderPrice;
  }

  StateController<MSXFuturesStopPLState> get _stateNotifier {
    return ref.read(_stateProvider.notifier);
  }

  StateProvider<MSXFuturesStopPLState> get _stateProvider {
    return stopPLProvider(coinType: _coinType, stopPLType: widget.tabType);
  }

  /// 父弹窗提交前同步当前数量输入，确保提交读到与可见表单相同的 provider 状态。
  void syncQuantityInputToState() {
    if (widget.positionM == null ||
        (widget.tabType != MSXFuturesStopPLSettingsTabType.fixed &&
            widget.tabType != MSXFuturesStopPLSettingsTabType.all)) {
      return;
    }
    _inputValueChanged(MSXFuturesStopPLInputType.amounts, _amountsController.text);
  }

  // 获取的计算步长后的价格
  String _getFinalStepPrice(String value) {
    final alignedPrice = MSXFuturesPriceRule.alignUp(
      price: value.decimal,
      tickSize: _symbolM.minStepPrice.decimal,
    );
    return alignedPrice.scale <= _symbolM.pricePrecision
        ? alignedPrice.scaleString(digits: _symbolM.pricePrecision)
        : alignedPrice.toString();
  }

  void _handleMinStepPrice({required TextEditingController inputController}) {
    if (inputController.text.isNullOrEmpty) {
      return;
    }
    final rawPrice = inputController.text;
    final price = rawPrice.decimal;
    final tickSize = _symbolM.minStepPrice.decimal;
    if (price <= Decimal.zero ||
        MSXFuturesPriceRule.isOnTick(price: price, tickSize: tickSize)) {
      return;
    }
    final alignedPrice = _getFinalStepPrice(rawPrice);
    inputController.text = alignedPrice;
    XCMToast.message(context.l10n().jc_price_tick_aligned.format([
      tickSize.toString(),
      alignedPrice,
    ]));
  }

  TextSpan _getFooterTextV2({required bool isProfit}) {
    var a = _priceType.title(context);
    var b = isProfit ? _pTriggerController.text : _lTriggerController.text;
    if (b.isNullOrEmpty || b.decimal <= 0.decimal) {
      b = "--";
    } else {
      b = b.decimal.formatString(digits: _symbolM.pricePrecision);
    }
    bool flag = isProfit ? _pMarketSelected : _lMarketSelected;
    final c = flag ? context.l10n().market_order : context.l10n().limit_order;
    final text = context.l10n().futures_trigger_price_tip;
    final t1 = text.split("%1\$s")[0];
    final t2 = text.split("%1\$s")[1].split("%2\$s")[0];
    final t3 = text.split("%1\$s")[1].split("%2\$s")[1].split("%3\$s")[0];
    var t4 = text.split("%1\$s")[1].split("%2\$s")[1].split("%3\$s")[1].split("%4\$s")[0];
    t4 = t4.replaceRange(t4.length - 1, t4.length, "");
    final style1 = context.cvColors().textThird.s12W400;
    final style2 = context.cvColors().textFirst.s12W500;
    return TextSpan(children: [
      TextSpan(text: t1, style: style1),
      TextSpan(text: a, style: style2),
      TextSpan(text: t2, style: style1),
      TextSpan(text: b, style: style2),
      TextSpan(text: t3, style: style1),
      TextSpan(text: c, style: style2),
      TextSpan(text: t4, style: style1),
    ]);
  }

  // String _getFooterText({required bool isProfit}) {
  //   var b = isProfit ? _pTriggerController.text : _lTriggerController.text;
  //   if (b.isNullOrEmpty || b.decimal <= 0.decimal) {
  //     b = "--";
  //   } else {
  //     b = b.decimal.formatString(digits: _symbolM.pricePrecision);
  //   }
  //   bool flag = isProfit ? _pMarketSelected : _lMarketSelected;
  //   final c = flag ? context.l10n().market_order : context.l10n().limit_order;
  //   // final text = '当$a达到 $b 时，它将触$c，预期盈亏为';
  //   final text = context
  //       .l10n()
  //       .futures_trigger_price_tip
  //       .format([_priceType.title(context), b, c, "@@", "@@"]);
  //   var res = text.replaceAll(" @@ @@", "");
  //   res = res.replaceRange(res.length - 1, res.length, "");
  //   return res;
  // }

  void _updateSliderAmountsText({Decimal? orderZhang}) {
    final unitPrecision = MSXFuturesDataCenter.getCountPrecision(
        coinType: _coinType, symbolM: _symbolM);
    final maxF = MSXUnitConverter.maxDisplayPrecision(
      unitType: _unitType,
      symbol: _symbolM,
      unitPrecision: unitPrecision,
    );
    Decimal zhang = orderZhang ?? (_maxZhang * _leverValue / Decimal.fromInt(100)).toDecimal(scaleOnInfinitePrecision: 32);
    // modifyOrder 的 orderZhang 来自后台 origQty，回填输入框时不做取整或最小量对齐。
    if (orderZhang == null) {
      zhang = MSXUnitConverter.normalizeOrderZhang(
        value: zhang,
        minimum: _symbolM.minQty.decimal,
      );
    }
    Decimal amounts = Decimal.zero;
    if (orderZhang != null || [MSXUnitType.cont, MSXUnitType.amount].contains(_unitType)) {
      // 无配置、无价或缺少杠杆时保留未知，不将 '--' 经 decimal 强制回填为 0。
      final raw = MSXUnitConverter.getShowDecimalAmounts(
        unitType: _unitType, isUBased: _symbolM.isUBased, zhang: zhang,
        par: _symbolM.contractSizeString, price: _getOrderPrice().toString(),
        lever: _getLeverage().toBigInt().toInt());
      final converted = Decimal.tryParse(raw);
      _quantityReady = converted != null;
      if (converted == null) {
        _amountsController.clear();
        _refreshConfirmButtonState();
        return;
      }
      amounts = converted;
    } else {
      if (!_quantityReady) { _amountsController.clear(); return; }
      amounts = (_maxAmounts * _leverValue / Decimal.fromInt(100))
          .toDecimal(scaleOnInfinitePrecision: 32);
    }
    if (orderZhang == null && (_leverValue >= 100.decimal || amounts > _maxAmounts)) {
      amounts = _maxAmounts;
    }
    final amountsText = orderZhang != null && _unitType == MSXUnitType.cont
        ? amounts.toString()
        : amounts.scaleString(digits: maxF);
    _amountsController.text = amountsText.decimal > 0.decimal ? amountsText : "0";
    TextSelection selection =
        TextSelection.fromPosition(TextPosition(offset: _amountsController.text.length));
    _amountsController.selection = selection;

    final zhangStr = zhang.toString();
    _stateNotifier.update((state) => state.copyWith(amounts: zhangStr));
    _refreshConfirmButtonState();
  }

  void _initMaxAmounts() {
    if (widget.positionM == null) {
      return;
    }
    final m = widget.positionM!;
    final zhang = m.positionSize.decimal;
    final unitType = ref.read(futuresStateProvider(type: _coinType)).unitType;
    final price = m.entryPrice.decimal > Decimal.zero ? m.entryPrice
        : MSXFuturesDataCenter.getMathPrice(coinType: _coinType, symbol: _symbolM.symbol);

    /// 持仓数量, 张转为对应单位的数量
    final rawAmounts = MSXUnitConverter.getShowDecimalAmounts(
      unitType: unitType,
      isUBased: _symbolM.isUBased,
      zhang: zhang,
      par: _symbolM.contractSizeString,
      price: price,
      lever: _getLeverage().toBigInt().toInt(),
    );
    final amounts = Decimal.tryParse(rawAmounts);
    _quantityReady = amounts != null;
    _maxZhang = zhang;
    _maxAmounts = amounts ?? Decimal.zero;

    final origZhang = widget.positionM?.origQty.decimal ?? 0.decimal;
    Decimal? orderZhang;
    if (widget.isUpdate && origZhang > 0.decimal) {
      orderZhang = origZhang;
    }
    Future(() { if (mounted) _updateSliderAmountsText(orderZhang: orderZhang); }).then((value) {
      if (!mounted) return;
      if (widget.isUpdate) {
        _inputValueChanged(MSXFuturesStopPLInputType.amounts, _amountsController.text);

        // 编辑持仓止盈止损时，收益率反算依赖回填后的数量；在数量同步后重算已恢复的触发价。
        if (_pTriggerController.text.isNotEmpty) {
          _inputValueChanged(MSXFuturesStopPLInputType.p_trigger, _pTriggerController.text);
        }
        if (_lTriggerController.text.isNotEmpty) {
          _inputValueChanged(MSXFuturesStopPLInputType.l_trigger, _lTriggerController.text);
        }

        _leverValue = MSXUnitConverter.amountPercent(
            amount: _amountsController.text.decimal, maximum: _maxAmounts);
      }
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.invisible:
        _providerContainer.invalidate(_stopPLPriceTypeProvider);
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    _confirmEvent.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _initMaxAmounts();
    _initFuturesStopPLState();
    _addListener();
  }

  void _initFuturesStopPLState() {
    final state = ref.read(_stateProvider);
    _priceType = state.priceType;
    _enableStopProfit = state.isEnableP;
    _enableStopLoss = state.isEnableL;
    _pMarketSelected = !_limitOnly && state.isProfitDelegateMarket;
    _lMarketSelected = !_limitOnly && state.isLossDelegateMarket;
    _pTriggerController.text = state.pTriggerPrice;
    _pDelegateController.text = state.pDelegatePrice;
    _lTriggerController.text = state.lTriggerPrice;
    _lDelegateController.text = state.lDelegatePrice;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_limitOnly) requireLimitOrders();
      if (state.pTriggerPrice.isNotEmpty) {
        _inputValueChanged(MSXFuturesStopPLInputType.p_trigger, state.pTriggerPrice);
      }
      if (state.lTriggerPrice.isNotEmpty) {
        _inputValueChanged(MSXFuturesStopPLInputType.l_trigger, state.lTriggerPrice);
      }
    });
  }

  // RWA 休市时，下单及持仓部分仓位止盈止损只允许限价；同步委托草稿并保留用户输入。
  void requireLimitOrders() {
    if (!mounted || _coinType != MSXKlineMarketType.rwaFutures ||
        (widget.tabType != MSXFuturesStopPLSettingsTabType.fixed &&
            widget.tabType != MSXFuturesStopPLSettingsTabType.order)) {
      return;
    }
    setState(() {
      _limitOnlyOverride = true;
      _pMarketSelected = false;
      _lMarketSelected = false;
    });
    _stateNotifier.update((state) => state.copyWith(
        isProfitDelegateMarket: false, isLossDelegateMarket: false));
    _refreshConfirmButtonState();
  }

  void _addListener() {
    _confirmEvent = eventBus.on<MSXFuturesStopPLConfirmEvent>().listen((event) {
      _onTapConfirmButton();
    });
    _pTriggerController.addListener(() {
      _stateNotifier.update((state) => state.copyWith(pTriggerPrice: _pTriggerController.text));
    });
    _pDelegateController.addListener(() {
      _stateNotifier.update((state) => state.copyWith(pDelegatePrice: _pDelegateController.text));
      // _inputValueChanged(
      //     MSXFuturesStopPLInputType.p_delegate, _pDelegateController.text);
    });
    _pTriggerFocusNode.addListener(() {
      if (_pTriggerFocusNode.hasFocus == false) {
        _handleMinStepPrice(inputController: _pTriggerController);
      }
    });
    _pDelegateFocusNode.addListener(() {
      if (_pDelegateFocusNode.hasFocus == false) {
        _handleMinStepPrice(inputController: _pDelegateController);
      }
    });
    _pUpdownFocusNode.addListener(() {
      // 买入开多和卖出开空是收益率、盈亏输入框的符号一样，涨跌幅的符号相反
      if (_isBuyLong == false && ref.read(stopPLTypeProvider) == MSXStopPLType.updown) {
        if (_pUpdownFocusNode.hasFocus && _pUpdownController.text.isEmpty) {
          _pUpdownController.text = "-";
        }
        if (_pUpdownFocusNode.hasFocus == false && _pUpdownController.text == "-") {
          _pUpdownController.text = "";
        }
      }
    });
    _lTriggerController.addListener(() {
      _stateNotifier.update((state) => state.copyWith(lTriggerPrice: _lTriggerController.text));
      // _inputValueChanged(
      //     MSXFuturesStopPLInputType.l_trigger, _lTriggerController.text);
    });
    _lDelegateController.addListener(() {
      _stateNotifier.update((state) => state.copyWith(lDelegatePrice: _lDelegateController.text));
      // _inputValueChanged(
      //     MSXFuturesStopPLInputType.l_delegate, _lDelegateController.text);
    });
    _lTriggerFocusNode.addListener(() {
      if (_lTriggerFocusNode.hasFocus == false) {
        _handleMinStepPrice(inputController: _lTriggerController);
      }
    });
    _lDelegateFocusNode.addListener(() {
      if (_lDelegateFocusNode.hasFocus == false) {
        _handleMinStepPrice(inputController: _lDelegateController);
      }
    });
    _lUpdownFocusNode.addListener(() {
      // 买入开多和卖出开空是收益率、盈亏输入框的符号一样，涨跌幅的符号相反
      if (_isBuyLong == false && ref.read(stopPLTypeProvider) == MSXStopPLType.updown) {
        return;
      }
      if (_lUpdownFocusNode.hasFocus && _lUpdownController.text.isEmpty) {
        _lUpdownController.text = "-";
      }
      if (_lUpdownFocusNode.hasFocus == false && _lUpdownController.text == "-") {
        _lUpdownController.text = "";
      }
    });

    _amountsFocusNode.addListener(() {
      if (_amountsFocusNode.hasFocus == false) {
        if (_amountsController.text.isEmpty) {
          return;
        }
        final amounts = _amountsController.text.decimal;
        if (amounts > Decimal.zero && amounts <= _maxAmounts) return;
        _leverValue = MSXUnitConverter.amountPercent(
            amount: amounts, maximum: _maxAmounts);
        // 转成 double 的值只用于绘制滑杆，不回流到数量和提交参数。
        _slisderStateKey.currentState?.updateValue(
            _leverValue.divideExact(Decimal.fromInt(100)).toDouble());
        _updateSliderAmountsText();
      }
    });

    _amountsController.addListener(() {
      if (mounted) {
        _inputValueChanged(MSXFuturesStopPLInputType.amounts, _amountsController.text);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    /// 最新价格与盘口同源，最近成交变化也触发表单刷新。
    ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.latestTradeOrTickerPriceFor(_symbolM.symbol)));
    ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap))[_symbolM.symbol];
    ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.allIndexPriceMap))[_symbolM.symbol];

    // 未知数量等待行情补齐后重算；已有效的用户输入不随每次 WS 报价跳动。
    ref.listen(futuresStateProvider(type: _coinType).select((state) =>
        '${state.latestTradeOrTickerPriceFor(_symbolM.symbol)}|${futuresDialogPrice(state.allMarkPriceMap, _symbolM.symbol)?.p}'),
        (previous, next) {
      if (!_quantityReady) Future(() { if (mounted) setState(_initMaxAmounts); });
    });
    // 价格类型变更
    ref.listen(_stopPLPriceTypeProvider, (previous, next) {
      if (next == null) {
        return;
      }
      _priceType = next;
      _stateNotifier.update((state) => state.copyWith(priceType: next));
      _inputValueChanged(MSXFuturesStopPLInputType.p_trigger, _pTriggerController.text);
      _inputValueChanged(MSXFuturesStopPLInputType.l_trigger, _lTriggerController.text);
    });
    // 止盈止损类型切换
    ref.listen(stopPLTypeProvider, (previous, next) {
      _pTriggerController.text = "";
      _lTriggerController.text = "";
      _inputValueChanged(MSXFuturesStopPLInputType.p_trigger, _pTriggerController.text);
      _inputValueChanged(MSXFuturesStopPLInputType.l_trigger, _lTriggerController.text);
    });
    // 改单价格变动
    ref.listen(modifyOrderPriceProvider, (previous, next) {
      _inputValueChanged(
          MSXFuturesStopPLInputType.amounts, ref.read(modifyOrderZhangProvider).toString());
    });
    // 改单数量变动
    ref.listen(modifyOrderZhangProvider, (previous, next) {
      _inputValueChanged(MSXFuturesStopPLInputType.amounts, next.toString());
    });
    // ref.listen(_stateProvider, (previous, next) {
    //   // 切换买入卖出清空数据
    //   if (previous != null && next.isBuyLong != previous.isBuyLong) {
    //     setState(() {
    //       _enableStopProfit = true;
    //       _enableStopLoss = true;
    //     });
    //   }
    //  });
    // _inputValueChanged(MSXFuturesStopPLInputType.p_trigger, _pTriggerController.text);
    // _inputValueChanged(MSXFuturesStopPLInputType.l_trigger, _lTriggerController.text);
    // return SingleChildScrollView(child: widget.isAllTab ? _allTabFormBody() : _formBody());
    switch (widget.tabType) {
      case MSXFuturesStopPLSettingsTabType.order:
        return SingleChildScrollView(
            physics: const ClampingScrollPhysics(), child: _orderTabFormBody());
      case MSXFuturesStopPLSettingsTabType.fixed:
        return SingleChildScrollView(
            physics: const ClampingScrollPhysics(), child: _fixedTabFormBody());
      case MSXFuturesStopPLSettingsTabType.all:
        return SingleChildScrollView(
            physics: const ClampingScrollPhysics(), child: _allTabFormBody());
      case MSXFuturesStopPLSettingsTabType.copyTrade:
        return SingleChildScrollView(
            physics: const ClampingScrollPhysics(), child: _allTabFormBody());
      case MSXFuturesStopPLSettingsTabType.modifyOrder:
        return SingleChildScrollView(
            physics: const ClampingScrollPhysics(), child: _modifyOrderFormBody());
    }
  }

  String _mathFloatPL({
    required bool isLong,
    required bool isProfit,
  }) {
    String priceText = "";
    if (isProfit && _pMarketSelected) {
      priceText = _pTriggerController.text;
    } else if (isProfit && !_pMarketSelected) {
      priceText = _pDelegateController.text;
    } else if (!isProfit && _lMarketSelected) {
      priceText = _lTriggerController.text;
    } else if (!isProfit && !_lMarketSelected) {
      priceText = _lDelegateController.text;
    }
    if (priceText.isNullOrEmpty) {
      return "--";
    }
    if (!_quantityReady) return '--';
    final pnl = _stopPLMath(type: MSXStopPLType.pnl)
        .mathTypeValue(triggerPrice: priceText.decimal);
    return pnl?.formatString(digits: _symbolM.coinPrecision) ?? '--';
  }

  /// 各输入和预估盈亏使用同一份原始十进制面值，避免从 double 字段恢复精度。
  MSXFuturesStopPLMath _stopPLMath({MSXStopPLType? type}) => MSXFuturesStopPLMath(
      type: type ?? ref.read(stopPLTypeProvider),
      isUBased: _symbolM.isUBased,
      isLong: _isBuyLong,
      orderPrice: _getOrderPrice(),
      zhang: _getZhang(),
      par: _symbolM.contractSizeString.decimal,
      lever: _getLeverage());

  // 有止盈止损输入时必须有有效反算价；全部清空仍允许取消既有设置。
  bool get _stopCalculationsReady {
    final hasProfit = _pTriggerController.text.isNotEmpty ||
        _pUpdownController.text.isNotEmpty;
    final hasLoss = _lTriggerController.text.isNotEmpty ||
        _lUpdownController.text.isNotEmpty;
    if (!hasProfit && !hasLoss) return true; // 清空止盈止损仍可取消既有设置。
    return _stopPLMath().isReady &&
        (!hasProfit || _pTriggerController.text.decimal > Decimal.zero) &&
        (!hasLoss || _lTriggerController.text.decimal > Decimal.zero);
  }

  void _inputValueChanged(MSXFuturesStopPLInputType inputType, String text) {
    final math = _stopPLMath();
    Decimal? res;
    switch (inputType) {
      case MSXFuturesStopPLInputType.p_trigger:
        if (text.isNullOrEmpty) {
          _pUpdownController.text = "";
          break;
        }
        res = math.mathTypeValue(triggerPrice: text.decimal);
        _pUpdownController.text = res?.scaleString(digits: _typeInputPrecision) ?? '';
        break;
      case MSXFuturesStopPLInputType.p_updown:
        if (text.isNullOrEmpty) {
          _pTriggerController.text = "";
          break;
        }
        res = math.mathTriggerPrice(typeValue: text.decimal);
        _pTriggerController.text = res == null ? '' : _getFinalStepPrice(res.toString());
        break;
      case MSXFuturesStopPLInputType.l_trigger:
        if (text.isNullOrEmpty) {
          _lUpdownController.text = "";
          break;
        }
        res = math.mathTypeValue(triggerPrice: text.decimal);
        _lUpdownController.text = res?.scaleString(digits: _typeInputPrecision) ?? '';
        break;
      case MSXFuturesStopPLInputType.l_updown:
        if (text.isNullOrEmpty) {
          _lTriggerController.text = "";
          break;
        }
        res = math.mathTriggerPrice(typeValue: text.decimal);
        _lTriggerController.text = res == null ? '' : _getFinalStepPrice(res.toString());
        break;
      case MSXFuturesStopPLInputType.amounts:
        final progressValue = MSXUnitConverter.amountPercent(
            amount: text.decimal, maximum: _maxAmounts);
        // 滑杆百分比是系统计算量，按整数张向下取整，不能因最小张数配置而补量。
        final p = widget.positionM!;
        var inputZhang = 0.decimal;
        // 单位为名义价值/成本价值时，平仓张数根据持仓张数*百分比计算，然后向下取整，不能超过持仓张数
        final state = ref.read(futuresStateProvider(type: _coinType));
        if ([MSXUnitType.nominalValue, MSXUnitType.costValue].contains(state.unitType)) {
          inputZhang = MSXUnitConverter.normalizeOrderZhang(
            value: (_maxZhang * progressValue).divideExact(Decimal.fromInt(100)),
            minimum: _symbolM.minQty.decimal,
          );
        } else {
          inputZhang =
              MSXFuturesDataCenter.getZhang(
                  coinType: _coinType, symbol: p.symbol, count: text);
        }
        if (inputZhang > _maxZhang) {
          inputZhang = _maxZhang;
        }
        final zhangStr = inputZhang.toString();
        _stateNotifier.update((state) => state.copyWith(amounts: zhangStr));
        break;
      default:
        break;
    }

    _refreshFloatPL(inputType);
    // 刷新确认按钮状态
    _refreshConfirmButtonState();
  }

  void _refreshFloatPL(MSXFuturesStopPLInputType inputType) {
    var p = _mathFloatPL(isLong: _isBuyLong, isProfit: true);
    var l = _mathFloatPL(isLong: _isBuyLong, isProfit: false);
    // 选择盈亏类型时, 计算的盈亏和输入框一致
    if (ref.read(stopPLTypeProvider) == MSXStopPLType.pnl && _stopPLMath().isReady) {
      if (_pMarketSelected && _pTriggerController.text.isNotEmpty && _pUpdownController.text.isNotEmpty) {
        p = _pUpdownController.text.decimal.formatString(digits: _symbolM.coinPrecision);
      }
      if (_lMarketSelected && _lTriggerController.text.isNotEmpty && _lUpdownController.text.isNotEmpty) {
        l = _lUpdownController.text.decimal.formatString(digits: _symbolM.coinPrecision);
      }
    }
    // setState(() {
    //   _pFloatPLValue = p;
    //   _lFloatPLValue = l;
    // });
    ref.read(_pFloatPLValueProvider.notifier).update((state) => p);
    ref.read(_lFloatPLValueProvider.notifier).update((state) => l);
  }

  /// 刷新确认按钮是否能点击的状态
  void _refreshConfirmButtonState() {
    // if (widget.tabType == MSXFuturesStopPLSettingsTabType.order) {
    //   return;
    // }
    bool isEnable = _quantityReady && _stopCalculationsReady;
    // if (_enableStopProfit) {
    //   if (_pTriggerController.text.isNullOrEmpty) {
    //     isEnable = false;
    //   }
    //   if (!_pMarketSelected && _pDelegateController.text.isNullOrEmpty) {
    //     isEnable = false;
    //   }
    // }
    // if (_enableStopLoss) {
    //   if (_lTriggerController.text.isNullOrEmpty) {
    //     isEnable = false;
    //   }
    //   if (!_lMarketSelected && _lDelegateController.text.isNullOrEmpty) {
    //     isEnable = false;
    //   }
    // }

    //! 优化需求： 当用户删除止盈止损触发价输入框内的价格后点击确认，代表取消当前全部仓位的止盈止损委托
    // bool isEnable = true;
    // if (_pTriggerController.text.isNullOrEmpty && _lTriggerController.text.isNullOrEmpty) {
    //   isEnable = false;
    // }
    if (_amountsController.text.decimal <= 0.decimal) {
      isEnable = false;
    }
    if (!_pMarketSelected &&
        _pDelegateController.text.isNotEmpty &&
        _pTriggerController.text.isNullOrEmpty) {
      isEnable = false;
    }
    if (!_lMarketSelected &&
        _lDelegateController.text.isNotEmpty &&
        _lTriggerController.text.isNullOrEmpty) {
      isEnable = false;
    }
    if (widget.isEnableConfirmBlock != null) {
      widget.isEnableConfirmBlock!(isEnable);
    }
  }

  /// 点击确定按钮
  //! 2023-10-25 需求变更: 确认按钮不置灰，激活对应的输入框弹起键盘
  void _onTapConfirmButton() {
    // 未就绪不能静默忽略确认：数量缺少换算条件时提示，并激活可见输入框。
    // 反算失败则聚焦对应止盈/止损输入，仍不把未知价格写入提交草稿。
    if (!_quantityReady) {
      XCMToast.message(context.l10n().quota_data_load_failed);
      FocusScope.of(context).requestFocus(_amountsFocusNode.context != null
          ? _amountsFocusNode : _pTriggerFocusNode);
      return;
    }
    if (!_stopCalculationsReady) {
      final mathReady = _stopPLMath().isReady;
      final profitPending = (_pTriggerController.text.isNotEmpty ||
          _pUpdownController.text.isNotEmpty) &&
          (!mathReady || _pTriggerController.text.decimal <= Decimal.zero);
      final node = profitPending
          ? (_pUpdownController.text.isNotEmpty ? _pUpdownFocusNode : _pTriggerFocusNode)
          : (_lUpdownController.text.isNotEmpty ? _lUpdownFocusNode : _lTriggerFocusNode);
      if (!mathReady) XCMToast.message(context.l10n().quota_data_load_failed);
      FocusScope.of(context).requestFocus(node);
      return;
    }
    // 提交事件由外层弹窗触发；提交前以输入框为准回写价格，数量由输入监听同步。
    _stateNotifier.update((state) => state.copyWithInputValues(
          pTriggerPrice: _pTriggerController.text,
          pDelegatePrice: _pDelegateController.text,
          lTriggerPrice: _lTriggerController.text,
          lDelegatePrice: _lDelegateController.text,
        ));
    // 非下单区可以不输入
    // if (widget.tabType != MSXFuturesStopPLSettingsTabType.order) {
    //   return;
    // }
    FocusNode? node;
    if (_amountsController.text.decimal <= 0.decimal) {
      node = _amountsFocusNode;
    }
    // if (_enableStopLoss) {
    //   if (!_lMarketSelected && _lDelegateController.text.isNullOrEmpty) {
    //     node = _lDelegateFocusNode;
    //   }
    //   if (_lTriggerController.text.isNullOrEmpty) {
    //     node = _lTriggerFocusNode;
    //   }
    // }
    // if (_enableStopProfit) {
    //   if (!_pMarketSelected && _pDelegateController.text.isNullOrEmpty) {
    //     node = _pDelegateFocusNode;
    //   }
    //   if (_pTriggerController.text.isNullOrEmpty) {
    //     node = _pTriggerFocusNode;
    //   }
    // }
    if (widget.tabType == MSXFuturesStopPLSettingsTabType.order &&
        _pTriggerController.text.isNullOrEmpty &&
        _lTriggerController.text.isNullOrEmpty) {
      node = _pTriggerFocusNode;
    }
    if (widget.isUpdate == false &&
        _pTriggerController.text.isNullOrEmpty &&
        _lTriggerController.text.isNullOrEmpty) {
      node = _pTriggerFocusNode;
    }
    if (_lTriggerController.text.isNullOrEmpty && _lDelegateController.text.isNotEmpty) {
      node = _lTriggerFocusNode;
    }
    if (_pTriggerController.text.isNullOrEmpty && _pDelegateController.text.isNotEmpty) {
      node = _pTriggerFocusNode;
    }
    FocusScope.of(context).requestFocus(node);
  }

  Widget _orderTabFormBody() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // MSXCommonDividerLine(),
        // _checkBarWidget(),
        // MSXFuturesPLPriceTypeWidget(
        //   coinType: _coinType,
        //   priceType: _priceType,
        // ),
        // Container(height: 1, color: context.cvColors().bgStrokePrimaryLine),
        // MSXCommonDividerLine(),
        Container(
          margin: const EdgeInsets.only(left: 20, right: 20),
          child: Column(
            children: [
              _stopProfitBody(),
              // Padding(
              //     padding: EdgeInsets.symmetric(vertical: MSXUIConstants.px_10),
              //     child: MSXCommonDividerLine()),
              _stopLossBody(),
            ],
          ),
        )
      ],
    );
  }

  Widget _modifyOrderFormBody() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(height: 1, color: context.cvColors().bgStrokePrimaryLine),
        // _checkBarWidget(),
        // MSXFuturesPLPriceTypeWidget(
        //   coinType: _coinType,
        //   priceType: _priceType,
        //   paddingLeft: 0,
        // ),
        // Container(
        //     height: 1, color: context.cvColors().bgStrokePrimaryLine),
        _stopProfitBody(),
        _stopLossBody(),
      ],
    );
  }

  Widget _allTabFormBody() {
    return Column(
      children: [
        // _checkBarWidget(),
        // MSXFuturesPLPriceTypeWidget(
        //   coinType: _coinType,
        //   priceType: _priceType,
        // ),
        // Container(
        //     height: 1, color: context.cvColors().bgStrokePrimaryLine),
        Container(
          margin: const EdgeInsets.only(left: 20, right: 20),
          child: Column(
            children: [
              _stopProfitBody(),
              _stopLossBody(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fixedTabFormBody() {
    final symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: widget.positionM?.symbol ?? "");
    final unit = _coinType.amountsUnit(ref: ref, symbolModel: symbolM);
    final maxF = MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolM);
    final maxAmountsText = "${_quantityReady ? _maxAmounts.formatString(digits: maxF) : '--'} $unit";
    final unitType = ref.read(futuresStateProvider(type: _coinType)).unitType;
    return Column(
      children: [
        // _checkBarWidget(),
        // Container(height: 1, color: context.cvColors().bgStrokePrimaryLine),
        // MSXCommonDialogHeaderWidget(),
        const MSXCommonDividerLine(),
        // _postionTipsWidget(),
        // MSXFuturesPLPriceTypeWidget(
        //   coinType: _coinType,
        //   priceType: _priceType,
        // ),
        // MSXCommonDividerLine(),
        Container(
          margin: const EdgeInsets.only(left: 20, right: 20),
          child: Column(
            children: [
              // 止盈
              _stopProfitBody(),
              _stopLossBody(),
              Container(
                margin: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Expanded(
                        child: MSXCommonTradeTextfieldWidget(
                      // enableInput: widget.isUpdate == false,
                      enableInput: true,
                      maxAccuracy: unitType == MSXUnitType.cont ? 0 : maxF,
                      //价格精度
                      hintText: context.l10n().count,
                      topText: '${context.l10n().count}($unit)',
                      rightText: unit,
                      focusNode: _amountsFocusNode,
                      controller: _amountsController,
                    )),
                  ],
                ),
              ),
              _sliderWidget(),
              Container(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    /// 最大数量
                    Text("${context.l10n().futures_max_count} $maxAmountsText",
                        style: context
                            .font12()
                            .regular()
                            .copyWith(color: context.cvColors().textFirst))
                  ],
                ),
              ),
            ],
          ),
        )
      ],
    );
  }

  // Widget _postionTipsWidget() {
  //   return Visibility(
  //     visible: !ref.read(stopPLIsCloseFixedTipsProvider),
  //     child: Container(
  //       width: double.infinity,
  //       margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
  //       padding: const EdgeInsets.only(left: 12, right: 12, top: 8, bottom: 8),
  //       decoration: BoxDecoration(
  //         borderRadius: BorderRadius.circular(MSXUIConstants.px_8), // 圆角半径
  //         // border: Border.all(color: context.cvColors().buttonBorder),
  //         color: context.cvColors().orange.withOpacity(0.3),
  //       ),
  //       alignment: Alignment.topCenter,
  //       child: Row(
  //         crossAxisAlignment: CrossAxisAlignment.start,
  //         children: [
  //           Expanded(
  //             child: Text(
  //               context.l10n().futures_mark_force_tips,
  //               style: context.font12().regular().copyWith(
  //                   color: context.cvColors().textFirst, height: 1.5),
  //             ),
  //           ),
  //           Container(
  //             alignment: Alignment.topRight,
  //             margin: const EdgeInsets.only(
  //               left: 11,
  //             ),
  //             child: InkWell(
  //               onTap: () {
  //                 ref
  //                     .read(stopPLIsCloseFixedTipsProvider.notifier)
  //                     .update((state) => !state);
  //                 setState(() {});
  //               },
  //               child: Padding(
  //                 padding: const EdgeInsets.fromLTRB(
  //                     MSXUIConstants.px_10, MSXUIConstants.px_2, 0, 0),
  //                 child: SvgPicture.asset(
  //                   context.asset(MsximageAsset.assetSvgMsxIconsColoseIcon, noDark: true),
  //                   width: MSXUIConstants.px_16,
  //                   height: MSXUIConstants.px_16,
  //                   colorFilter: ColorFilter.mode(
  //                       context.cvColors().iconFillColor, BlendMode.srcIn),
  //                 ),
  //               ),
  //             ),
  //           )
  //         ],
  //       ),
  //     ),
  //   );
  // }

  // ignore: unused_element
  Widget _checkBarWidget() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          MSXCheckboxView(
            size: 14,
            value: _enableStopProfit,
            title: context.l10n().futures_take_profit,
            textStyle: context
                .h4()
                .copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
            onChanged: (value) {
              if (_enableStopProfit && !_enableStopLoss) {
                return;
              }
              setState(() {
                _enableStopProfit = !_enableStopProfit;
                _stateNotifier.update((s) => s.copyWith(isEnableP: _enableStopProfit));
              });
              _refreshConfirmButtonState();
            },
          ),
          const SizedBox(
            width: 20,
          ),
          MSXCheckboxView(
            size: 14,
            value: _enableStopLoss,
            title: context.l10n().futures_stop_loss,
            textStyle: context
                .h4()
                .copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
            onChanged: (value) {
              if (!_enableStopProfit && _enableStopLoss) {
                return;
              }
              setState(() {
                _enableStopLoss = !_enableStopLoss;
                _stateNotifier.update((s) => s.copyWith(isEnableL: _enableStopLoss));
              });
              _refreshConfirmButtonState();
            },
          ),
          const Expanded(child: Text("")),
          // _priceTypeWidget(),
        ],
      ),
    );
  }

  // 止盈
  Widget _stopProfitBody() {
    final isLeader = isLeaderFromleaderApplyState();
    return Visibility(
      visible: _enableStopProfit,
      child: Column(
        children: [
          Container(
            margin:
                EdgeInsets.only(top: widget.tabType == MSXFuturesStopPLSettingsTabType.order ? 4 : 16),
            child: Row(
              children: [
                Text(context.l10n().futures_take_profit,
                    style: context.cvColors().textFirst.s14W500),
                const Spacer(),
                Visibility(
                    visible: _showClearP,
                    child: InkWell(
                        onTap: () {
                          _pDelegateController.text = "";
                          _pTriggerController.text = "";
                          _pUpdownController.text = "";
                        },
                        child: SvgPicture.asset(
                          width: 14,
                          height: 14,
                          context.assetNoDark(MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete),
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcATop,
                          ),
                        ))),
                Visibility(
                    visible: _isHideDelegate,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: _limitOrderToggle(
                        isSelected: !_pMarketSelected,
                        onTap: () {
                          if (_limitOnly) return;
                          // 带单员不支持限价止盈止损！（只有下单区）
                          if (widget.tabType == MSXFuturesStopPLSettingsTabType.order && isLeader) {
                            XCMToast.message(context.l10n().futures_leader_not_support_limit_stop_pl);
                            return;
                          }
                          setState(() {
                            _pMarketSelected = !_pMarketSelected;
                            _stateNotifier.update(
                                (s) => s.copyWith(isProfitDelegateMarket: _pMarketSelected));
                            if (_pMarketSelected) {
                              _pDelegateController.text = "";
                            }
                          });
                          _inputValueChanged(
                              MSXFuturesStopPLInputType.p_delegate, _pDelegateController.text);
                        },
                      ),
                    )),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                    child: MSXCommonTradeTextfieldWidget(
                  maxAccuracy: _pricePrecision,
                  //价格精度
                  hintText: context.l10n().futures_profit_trigger_price,
                  topText:
                      '${context.l10n().futures_profit_trigger_price}(${_symbolM.baseCoin.toUpperCase()})',
                  rightText: _priceType.title(context),
                  focusNode: _pTriggerFocusNode,
                  controller: _pTriggerController,
                  isRightCanClick: true,
                  rightClickCallBack: () {
                    _showCoinSelectedPrice(_priceType);
                  },
                  onChanged: (value) {
                    _inputValueChanged(MSXFuturesStopPLInputType.p_trigger, value);
                  },
                )),
                const SizedBox(width: MSXUIConstants.px_12),
                SizedBox(
                  width: 123,
                  child: _inputWidget(
                    inputType: MSXFuturesStopPLInputType.p_updown,
                    hintText: ref
                        .read(stopPLTypeProvider)
                        .getHintText(context, isBuyLong: _isBuyLong, isProfit: true),
                    suffixText: "",
                    rightWidget: _stopPLTypeWidget(
                        title: ref.read(stopPLTypeProvider).getTypeUnit(_symbolM.coinUnit)),
                    color: context.cvColors().bgInput,
                    digits: _typeInputPrecision,
                    controller: _pUpdownController,
                    focusNode: _pUpdownFocusNode,
                  ),
                ),
              ],
            ),
          ),
          Offstage(
              offstage: ref.read(stopPLTypeProvider) == MSXStopPLType.pnl,
              child: Container(
                  margin: const EdgeInsets.only(top: 2),
                  child: MSXFuturesLeverSliderWidget(
                    key: ValueKey(_maxPresent),
                    minLever: 0,
                    bubbleUnit: "%",
                    isInsideText: true,
                    isShowBubble: true,
                    maxLever: _maxPresent.toBigInt().toInt(),
                    currentLever: _currentPLever,
                    valueChanged: (change) {
                      _currentPLever = change;
                      var text = change.toString();
                      if (_isBuyLong == false &&
                          ref.read(stopPLTypeProvider) == MSXStopPLType.updown &&
                          change > 0) {
                        text = "-$text";
                      }
                      _pUpdownController.text = text;
                      _inputValueChanged(MSXFuturesStopPLInputType.p_updown, _pUpdownController.text);
                      // 滑竿反算触发价后显式同步 Provider，确保提交时读取到最新止盈价。
                      _stateNotifier.update((state) => state.copyWith(pTriggerPrice: _pTriggerController.text));
                    },
                  ))),
          Offstage(
              offstage: _pMarketSelected,
              child: Visibility(
                visible: _isHideDelegate,
                child: Container(
                  margin: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      Expanded(
                          child: MSXCommonTradeTextfieldWidget(
                        maxAccuracy: _pricePrecision,
                        //价格精度
                        hintText: _pMarketSelected
                            ? context.l10n().jc_market_profit
                            : context.l10n().futures_stop_profit_entrust_price,
                        topText:
                            '${_pMarketSelected ? context.l10n().jc_market_profit : context.l10n().futures_stop_profit_entrust_price}(${_symbolM.baseCoin.toUpperCase()})',
                        rightText: _pMarketSelected ? "" : _symbolM.priceUnit,
                        focusNode: _pDelegateFocusNode,
                        controller: _pDelegateController,
                        onChanged: (value) {
                          _inputValueChanged(MSXFuturesStopPLInputType.p_delegate, value);
                        },
                      )),
                    ],
                  ),
                ),
              )),
          Consumer(
            builder: (context, ref, child) {
              ref.watch(_stateProvider);
              final pFloatPLValue = ref.watch(_pFloatPLValueProvider);
              if (_pTriggerController.text.isEmpty) {
                return const SizedBox();
              }
              var floatColor = pFloatPLValue.contains("-")
                  ? context.cvColors().negative
                  : context.cvColors().positive;
              if (pFloatPLValue == "--") {
                floatColor = context.cvColors().textDisable;
              }
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 12, bottom: 16),
                child: Text.rich(TextSpan(
                  children: [
                    _getFooterTextV2(isProfit: true),
                    // TextSpan(
                    //     text: _getFooterText(isProfit: true),
                    //     // style: TextStyle(
                    //     //   fontSize: 11,
                    //     //   color: context.cvColors().textDisable,
                    //     // ),
                    //     style: context.font12().regular().copyWith(
                    //         color: context.cvColors().textThird)),
                    TextSpan(
                      text: " $pFloatPLValue ",
                      // style: TextStyle(
                      //   fontSize: 12,
                      //   color: floatColor,
                      // ),
                      style: context.font12().medium().copyWith(color: floatColor),
                    ),
                    TextSpan(
                      text: _symbolM.coinUnit,
                      style: context.font12().medium().copyWith(color: floatColor),
                    ),
                  ],
                )),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _stopLossBody() {
    final isLeader = isLeaderFromleaderApplyState();
    return Visibility(
      visible: _enableStopLoss,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 16),
            child: Row(
              children: [
                Text(context.l10n().futures_stop_loss,
                    style: context.cvColors().textFirst.s14W500),
                const Spacer(),
                Visibility(
                    visible: _showClearL,
                    child: InkWell(
                        onTap: () {
                          _lDelegateController.text = "";
                          _lTriggerController.text = "";
                          _lUpdownController.text = "";
                        },
                        child: SvgPicture.asset(
                          width: 14,
                          height: 14,
                          context.assetNoDark(MsximageAsset.assetSvgMsxQuotaSearchHistoryDelete),
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcATop,
                          ),
                        ))),
                Visibility(
                    visible: _isHideDelegate,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: _limitOrderToggle(
                        isSelected: !_lMarketSelected,
                        onTap: () {
                          if (_limitOnly) return;
                          // 带单员不支持限价止盈止损！（只有下单区）
                          if (widget.tabType == MSXFuturesStopPLSettingsTabType.order && isLeader) {
                            XCMToast.message(context.l10n().futures_leader_not_support_limit_stop_pl);
                            return;
                          }
                          setState(() {
                            _lMarketSelected = !_lMarketSelected;
                            _stateNotifier.update(
                                (s) => s.copyWith(isLossDelegateMarket: _lMarketSelected));
                            if (_lMarketSelected) {
                              _lDelegateController.text = "";
                            }
                          });
                          _inputValueChanged(
                              MSXFuturesStopPLInputType.l_delegate, _lDelegateController.text);
                        },
                      ),
                    )),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                    child: MSXCommonTradeTextfieldWidget(
                  maxAccuracy: _pricePrecision,
                  //价格精度
                  hintText: context.l10n().futures_stop_trigger_price,
                  topText:
                      '${context.l10n().futures_stop_trigger_price}(${_symbolM.baseCoin.toUpperCase()})',
                  rightText: _priceType.title(context),
                  focusNode: _lTriggerFocusNode,
                  controller: _lTriggerController,
                  isRightCanClick: true,
                  rightClickCallBack: () {
                    _showCoinSelectedPrice(_priceType);
                  },
                  onChanged: (value) {
                    _inputValueChanged(MSXFuturesStopPLInputType.l_trigger, value);
                  },
                )),
                const SizedBox(width: 12),
                SizedBox(
                  width: 123,
                  child: _inputWidget(
                    inputType: MSXFuturesStopPLInputType.l_updown,
                    hintText: ref
                        .read(stopPLTypeProvider)
                        .getHintText(context, isBuyLong: _isBuyLong, isProfit: false),
                    suffixText: "",
                    rightWidget: _stopPLTypeWidget(
                        title: ref.read(stopPLTypeProvider).getTypeUnit(_symbolM.coinUnit)),
                    color: context.cvColors().bgInput,
                    digits: _typeInputPrecision,
                    controller: _lUpdownController,
                    focusNode: _lUpdownFocusNode,
                  ),
                ),
              ],
            ),
          ),
          Offstage(
              offstage: ref.read(stopPLTypeProvider) == MSXStopPLType.pnl,
              child: Container(
                  margin: const EdgeInsets.only(top: 2),
                  child: MSXFuturesLeverSliderWidget(
                    key: ValueKey(_maxPresent),
                    minLever: 0,
                    bubbleUnit: "%",
                    isInsideText: true,
                    isShowBubble: true,
                    maxLever: _maxPresent.toBigInt().toInt(),
                    currentLever: _currentLLever,
                    valueChanged: (change) {
                      _currentLLever = change;
                      var text = change.toString();
                      if (!(_isBuyLong == false &&
                          ref.read(stopPLTypeProvider) == MSXStopPLType.updown)) {
                        if (change > 0) {
                          text = "-$text";
                        }
                      }
                      _lUpdownController.text = text;
                      _inputValueChanged(MSXFuturesStopPLInputType.l_updown, _lUpdownController.text);
                      // 滑竿反算触发价后显式同步 Provider，确保提交时读取到最新止损价。
                      _stateNotifier.update((state) => state.copyWith(lTriggerPrice: _lTriggerController.text));
                    },
                  ))),
          Visibility(
            visible: _isHideDelegate,
            child: Offstage(
                offstage: _lMarketSelected,
                child: Container(
                  margin: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      Expanded(
                          child: MSXCommonTradeTextfieldWidget(
                        maxAccuracy: _pricePrecision,
                        //价格精度
                        hintText: _lMarketSelected
                            ? context.l10n().jc_market_stop
                            : context.l10n().futures_sl_order,
                        topText:
                            '${_lMarketSelected ? context.l10n().jc_market_stop : context.l10n().futures_sl_order}(${_symbolM.baseCoin.toUpperCase()})',
                        rightText: _lMarketSelected ? "" : _symbolM.priceUnit,
                        focusNode: _lDelegateFocusNode,
                        controller: _lDelegateController,
                        onChanged: (value) {
                          _inputValueChanged(MSXFuturesStopPLInputType.l_delegate, value);
                        },
                      )),
                    ],
                  ),
                )),
          ),
          Consumer(
            builder: (context, ref, child) {
              final lFloatPLValue = ref.watch(_lFloatPLValueProvider);
              if (_lTriggerController.text.isEmpty) {
                return const SizedBox();
              }
              var floatColor = lFloatPLValue.contains("-")
                  ? context.cvColors().negative
                  : context.cvColors().positive;
              if (lFloatPLValue == "--") {
                floatColor = context.cvColors().textDisable;
              }
              return Container(
                width: double.infinity,
                // padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                padding: const EdgeInsets.only(top: 12, bottom: 16),
                child: Text.rich(TextSpan(
                  children: [
                    _getFooterTextV2(isProfit: false),
                    TextSpan(
                      text: " $lFloatPLValue ",
                      style: context.font12().medium().copyWith(color: floatColor),
                    ),
                    TextSpan(
                      text: _symbolM.coinUnit,
                      style: context.font12().medium().copyWith(color: floatColor),
                    ),
                  ],
                )),
              );
            },
          )
        ],
      ),
    );
  }

  String get regexPart {
    return r'^-?\d*[\.\,]?\d{0,';
  }

  String getDigitsPart({required int digits}) {
    return "$digits}";
  }

  String getRegexString({required int digits}) {
    final digitsPart = getDigitsPart(digits: digits);
    return "$regexPart$digitsPart";
  }

  Widget _inputWidget({
    required MSXFuturesStopPLInputType inputType,
    required String hintText,
    required int digits,
    TextStyle? style,
    String suffixText = "",
    Widget? rightWidget,
    Color? color,
    Color? textColor,
    bool? enabled,
    TextEditingController? controller,
    required FocusNode focusNode,
  }) {
    // final border = OutlineInputBorder(borderSide: BorderSide(color: context.cvColors().blackWhiteA8, width: 1));
    const border = InputBorder.none;
    // const regexPart = r'^-?\d*[\.\,]?\d{0,';
    // final digitsPart = "$digits}";
    // final regexString = "$regexPart$digitsPart";

    return Container(
      decoration: BoxDecoration(
        color: color ?? context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(6),
        // border: Border.all(
        //   // color: context.cvColors().textFirst,
        //   width: 1,
        // ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              alignment: Alignment.center,
              child: KeyboardActions(
                config: buildConfig(context: context, focusNode: focusNode),
                disableScroll: true,
                child: Center(
                  child: TextField(
                    enabled: enabled,
                    controller: controller,
                    focusNode: focusNode,
                    style: style ??
                        context.font14().medium().copyWith(color: context.cvColors().textFirst),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.start,
                    cursorColor: context.cvColors().main,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(getRegexString(digits: digits))),
                    ],
                    onChanged: (value) {
                      _inputValueChanged(inputType, value);
                    },
                    decoration: InputDecoration(
                      isCollapsed: true,
                      alignLabelWithHint: true,
                      hintText: hintText,
                      hintStyle: textColor == null
                          ? orderHintStyleStyle(context)
                          : orderHintStyleStyle(context).copyWith(color: textColor),
                      prefixIcon: Text(
                        "",
                        style: orderInputStyle(context),
                      ),

                      /// 输入框右边的单位
                      suffixIcon: rightWidget != null
                          ? null
                          : Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: Text(
                                suffixText,
                                style: orderInputRightStyle(context),
                              ),
                            ),
                      prefixIconConstraints: const BoxConstraints(minWidth: 10),
                      suffixIconConstraints: const BoxConstraints(minWidth: 10),
                      border: border,
                      enabledBorder: border,
                      focusedBorder: border,
                      disabledBorder: border,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (rightWidget != null) rightWidget,
        ],
      ),
    );
  }

  // 限价单控件将标签放在方框左侧，供止盈和止损标题行共用。
  Widget _limitOrderToggle({
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final icon = isSelected
        ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
        : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon;
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l10n().limit_order,
              style: context.cvColors().textFirst.s12W400),
          const SizedBox(width: 4),
          SvgPicture.asset(
            context.asset(icon, noDark: true),
            width: 14,
            height: 14,
            colorFilter: ColorFilter.mode(
              isSelected
                  ? context.cvColors().textFirst
                  : context.cvColors().borderStrong,
              BlendMode.srcIn,
            ),
          ),
        ],
      ),
    );
  }

  // 止盈止损类型：涨跌幅，回报率，盈亏金额
  Widget _stopPLTypeWidget({
    required String title,
  }) {
    return InkWell(
      onTap: () {
        showStopPLTypeDialog(context: context, dialog: const MSXFuturesStopPLTypeDialog());
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Container(
          //   width: 1,
          //   height: 16,
          //   margin: const EdgeInsets.only(right: 6),
          //   color: context.cvColors().blackWhiteA20,
          // ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 36),
            child: FittedBox(
              child: Text(
                title,
                style: context.font13().copyWith(color: context.cvColors().textFirst),
              ),
            ),
          ),
          const SizedBox(width: 2),
          context.walletDropDownImage(),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _sliderWidget() {
    return Container(
        margin: const EdgeInsets.only(top: 2),
        child: MSXFuturesLeverSliderWidget(
          key: _slisderStateKey,
          minLever: 0,
          bubbleUnit: "%",
          maxLever: 100,
          isShowBubble: true,
          isInsideText: true,
          currentLever: _leverValue.toBigInt().toInt(),
          valueChanged: (value) {
            final lever = MSXDecimalEx.max(0.decimal, value.decimal);
            _leverValue = lever;
            _updateSliderAmountsText();
            _refreshConfirmButtonState();
            _inputValueChanged(MSXFuturesStopPLInputType.p_trigger, _pTriggerController.text);
            _inputValueChanged(MSXFuturesStopPLInputType.l_trigger, _lTriggerController.text);
            if (value <= 0) {
              _slisderStateKey.currentState?.updateValue(0);
            }
          },
        ));

    // double sliderWidth = MediaQuery.of(context).size.width - 40;
    // return MSXJCDiamondNodeSlisder(
    //   bubbleUnit: "%",
    //   key: _slisderStateKey,
    //   value: 1,
    //   width: sliderWidth.toDouble(),
    //   isShowBubble: false,
    //   valueChanged: (value) {
    //     final lever = MSXDecimalEx.max(0.decimal, value.decimal);
    //     setState(() {
    //       _leverValue = lever;
    //     });
    //     _updateSliderAmountsText();
    //     _refreshConfirmButtonState();
    //     _inputValueChanged(
    //         MSXFuturesStopPLInputType.p_trigger, _pTriggerController.text);
    //     _inputValueChanged(
    //         MSXFuturesStopPLInputType.l_trigger, _lTriggerController.text);
    //     if (value <= 0) {
    //       _slisderStateKey.currentState?.updateValue(0);
    //     }
    //   },
    // );
  }

  /// 选择最新价格、标记价格和指数价格
  /// 选择最新价格和标记价格
  void _showCoinSelectedPrice(MSXJCCoinSelectedPrice? priceType) async {
    // LocalDataStore localDataStore = LocalDataStore();
    // localDataStore.getInt(kJCCoinSelectedPrice).then((value) {
    //   _priceType = priceType ?? MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.NEW;
    //   showFuturesSelectTriggerTypeDialog(
    //       context: context,
    //       selectedPrice: _priceType,
    //       onClick: (value) {
    //         setState(() {
    //           _priceType = value;
    //           localDataStore.setInt(kJCCoinSelectedPrice, _priceType.value);
    //         });
    //         ref.read(_stopPLPriceTypeProvider.notifier).update((state) => _priceType);
    //       });
    // });

    final value = MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
    _priceType = priceType ?? MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.NEW;
    showFuturesSelectTriggerTypeDialog(
        context: context,
        selectedPrice: _priceType,
        onClick: (value) {
          setState(() {
            _priceType = value;
            MSXMMKVUtil.setInt(kJCCoinSelectedPrice, _priceType.value);
            ref.read(priceTypeProvider.notifier).state = _priceType;
          });
          ref.read(_stopPLPriceTypeProvider.notifier).update((state) => _priceType);
        });
  }
}

/// 价格类型选择
final _stopPLPriceTypeProvider = StateProvider<MSXJCCoinSelectedPrice?>((ref) => null);

// class MSXFuturesPLPriceTypeWidget extends ConsumerStatefulWidget {
//   const MSXFuturesPLPriceTypeWidget({
//     super.key,
//     required this.coinType,
//     required this.priceType,
//     this.paddingLeft = 20,
//   });
//
//   final MSXKlineMarketType coinType;
//   final MSXJCCoinSelectedPrice priceType;
//   final double paddingLeft;
//
//   @override
//   ConsumerState<MSXFuturesPLPriceTypeWidget> createState() =>
//       MSX_FuturesPLPriceTypeWidgetState();
// }
//
// class MSX_FuturesPLPriceTypeWidgetState
//     extends ConsumerState<MSXFuturesPLPriceTypeWidget> {
//   /// 缓存
//   final _localDataStore = LocalDataStore();
//   late MSXJCCoinSelectedPrice _priceType = MSXJCCoinSelectedPrice.NEW;
//
//   // /// 获取本地缓存
//   // void _initLocalDataStore() {
//   //   _localDataStore.getInt(kJCCoinSelectedPrice).then((value) {
//   //     final priceType = MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.NEW;
//   //     ref.invalidate(_stopPLPriceTypeProvider);
//   //     ref.read(_stopPLPriceTypeProvider.notifier).update((state) => priceType);
//   //     setState(() {
//   //       _priceType = priceType;
//   //     });
//   //   });
//   // }
//
//   @override
//   void initState() {
//     super.initState();
//     // _initLocalDataStore();
//     _priceType = widget.priceType;
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       height: 40,
//       alignment: Alignment.centerLeft,
//       padding: EdgeInsets.only(left: widget.paddingLeft),
//       child: _priceTypeWidget(),
//     );
//   }
//
//   // 价格类型选择
//   Widget _priceTypeWidget() {
//     return InkWell(
//       onTap: () {
//         setState(() {
//           _showCoinSelectedPrice(_priceType);
//         });
//       },
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text(
//             _priceType.title(context),
//             style: context.font12().copyWith(
//                   color: context.cvColors().textSecond,
//                   fontWeight: FontWeight.w400,
//                 ),
//           ),
//           const SizedBox(
//             width: 4,
//           ),
//           SvgPicture.asset(
//               context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowDown,
//                   noDark: true),
//               colorFilter: ColorFilter.mode(
//                   context.cvColors().iconFillColor, BlendMode.srcIn))
//         ],
//       ),
//     );
//   }
//
//   /// 选择最新价格、标记价格和指数价格
//   /// 选择最新价格和标记价格
//   void _showCoinSelectedPrice(MSXJCCoinSelectedPrice? priceType) async {
//     _localDataStore.getInt(kJCCoinSelectedPrice).then((value) {
//       _priceType = priceType ??
//           MSXJCCoinSelectedPrice.fromInt(value) ??
//           MSXJCCoinSelectedPrice.NEW;
//       showFuturesSelectTriggerTypeDialog(
//           context: context,
//           selectedPrice: _priceType,
//           onClick: (value) {
//             setState(() {
//               _priceType = value;
//               _localDataStore.setInt(
//                   kJCCoinSelectedPrice, _priceType.value);
//             });
//             ref
//                 .read(_stopPLPriceTypeProvider.notifier)
//                 .update((state) => _priceType);
//           });
//     });
//   }
// }
