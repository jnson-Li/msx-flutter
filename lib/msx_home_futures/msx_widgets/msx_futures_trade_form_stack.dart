import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_futures/msx_dialogs/msx_futures_get_sim_bonus_dialog.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_futures/msx_coupons/msx_futures_select_coupon_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_select_order_type_dialog.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_margin_type_dialog.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_buy_sell_button.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_stop_profit_loss.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_margin_format.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_activate_price.dart';

/// 当前交易对的首次概览返回之前，正式表单保持未挂载。
class MSXFuturesOrderFormGate extends StatelessWidget {
  const MSXFuturesOrderFormGate({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.child,
  });

  final MSXFeeDeductionController controller;
  final Widget placeholder;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      child: child,
      builder: (context, child) =>
          controller.waitingForInitialOverview ? placeholder : child!,
    );
  }
}

/// 合约交易左侧面板
class MSXJCFuturesTradeFormStackWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesTradeFormStackWidget({
    super.key,
    required this.width,
    this.feeDeductionController,
    required this.coinType,
    required this.tpSlCallBack,
    required this.activatePriceBack,
    required this.addOrderCallback,
    required this.isShowValidCoupons,
    required this.orderLayoutType,
    this.isShowForbid = false,
    this.longShortCallBack,
    this.openCloseCallBack,
    this.unitCallBack,
    this.seniorCallBack,
    this.orderTypeCallback,
  });

  /// 当前合约的服务端偏好与方向费率。
  final MSXFeeDeductionController? feeDeductionController;

  /// 容器宽度
  final double width;

  /// 币种
  final MSXKlineMarketType coinType;

  /// 多仓和空仓回调
  final Function(MSXJCStoreType)? longShortCallBack;

  /// 开仓和平仓回调
  final Function(MSXPositionDirection)? openCloseCallBack;

  /// 单位弹窗
  final Function()? unitCallBack;

  // 止盈止损
  final Function(bool) tpSlCallBack;

  // 激活价格
  final Function(bool) activatePriceBack;

  /// 高级
  final Function()? seniorCallBack;

  /// 下单事件
  final Function(bool isBuy) addOrderCallback;

  /// 委托类型的改变
  final Function(MSXFuturesOrderType orderType)? orderTypeCallback;


  /// 显示/隐藏禁止开仓提示 (交割) 交割时间小于<=10分钟
  final bool isShowForbid;

  /// 是否显示可用体验金券
  final bool isShowValidCoupons;

  /// 布局类型
  final MSXJCOrderLayoutType orderLayoutType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesTradeFormStackWidgetState();
  }
}

class MSXJCFuturesTradeFormStackWidgetState
    extends ConsumerState<MSXJCFuturesTradeFormStackWidget>
    with TickerProviderStateMixin {
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: widget.coinType));
  }

  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: widget.coinType).notifier);
  }

  MSXFuturesSymbolModel get _symbolM {
    return _futuresState.symbolM;
  }

  /// 计划委托的市价框，不可输入
  TextEditingController? _controllerMarketPriceTrigger;

  /// 市单价的市价，不可输入
  TextEditingController? _controllerMarketPrice;

  /// 价格的VC
  TextEditingController? _controllerPrice;

  /// 数量 单位 张 单位 成本价值 名义价值
  TextEditingController? _controllerCount;

  /// 跟踪委托的回调幅度（比例、价距）
  TextEditingController? _controllerTrigger;

  /// 跟踪委托的回调幅度（比例、价距）
  TextEditingController? _controllerTracking;

  ///
  FocusNode? _focusNodePrice;

  // 计划委托的最新按钮
  late FocusNode _triggerPriceFocusNode;

  // 计划委托的市价框
  late FocusNode _marketPriceFocusNode;

  ///
  FocusNode? _focusNodeCount;

  /// 跟踪委托的回调幅度（比例、价距）
  FocusNode? _focusNodeTracking;

  ///
  final _slisderStateKey = GlobalKey<MSXJCDiamondNodeSlisderState>();

  /// 下单成功事件需要清空止盈止损输入框。
  final _stopProfitLossKey =
      GlobalKey<MSXJCFuturesStopProfitLossWidgetState>();

  /// 计划委托的最新按钮
  final _marketPriceGlobalKey = GlobalKey();
  final _marketTextFieldGlobalKey = GlobalKey();

  // 开仓和平仓的选中状态
  late MSXPositionDirection _selectedTradeState = MSXPositionDirection.OPEN;

  // 计划委托中的市价是否选择了
  late bool _marketPriceIsSelected = true;

  // 计划委托 最新价格和标记价格的切换
  late MSXJCCoinSelectedPrice _coinSelectedPrice;

  // 跟踪委托比例 回到幅度 5%和10%的选择
  late String _amplitudeType = "";

  // 限价单和只做Maker
  late AnimationController _limitPostOnlyAnimationController;

  // 计划委托 TRIGGER
  late AnimationController _triggerAnimationController;

  // 点击盘口带入数量
  late AnimationController _deepCountAnimationController;

  ///用于领取模拟金使用
  final GlobalKey _one = GlobalKey();
  BuildContext? myContext;

  @override
  void initState() {
    super.initState();
    _initData();
    _initListener();
  }

  @override
  void dispose() {
    _controllerPrice?.dispose();
    _controllerCount?.dispose();
    _controllerTrigger?.dispose();
    _limitPostOnlyAnimationController.dispose();
    _triggerAnimationController.dispose();
    _deepCountAnimationController.dispose();
    super.dispose();
  }

  void _initData() {
    // _localDataStore = LocalDataStore();
    _controllerMarketPriceTrigger = TextEditingController();
    _controllerMarketPrice = TextEditingController();
    _controllerPrice = TextEditingController();
    _controllerCount = TextEditingController();
    _controllerTrigger = TextEditingController();
    _controllerTracking = TextEditingController();
    _focusNodeCount = FocusNode();
    _focusNodeTracking = FocusNode();
    _focusNodePrice = FocusNode();
    _triggerPriceFocusNode = FocusNode();
    _marketPriceFocusNode = FocusNode();
    _limitPostOnlyAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _triggerAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _deepCountAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _coinSelectedPrice = _futuresState.priceType;
    _marketPriceIsSelected = _futuresState.isPlanMarketPrice;
  }

  void _initBuildContextData() {
    // 市价单的市价
    _controllerMarketPrice?.text = context.l10n().market_price;
    //
    _selectedTradeState = _futuresState.orderSide;
    // 计划委托选择市价的输入框
    _controllerMarketPriceTrigger?.text = context.l10n().market_price;
  }

  void _initListener() {
    // 监听数量输入框焦点变化
    _focusNodeCount!.addListener(() {
      if (_focusNodeCount!.hasFocus && _controllerCount!.text.contains("%")) {
        _controllerCount!.text = "";
        _slisderStateKey.currentState?.updateValue(0);
        ref
            .read(futuresStateProvider(type: widget.coinType).notifier)
            .updateSliderValue(0);
      }
    });
    // 监听跟踪委托输入框焦点变化
    _controllerPrice!.addListener(() {
      // 计划委托&市价状态不更新价格
      if (_futuresState.orderType == MSXFuturesOrderType.TRIGGER &&
          _marketPriceIsSelected) {
        return;
      }
      _stateNotifier.updatePriceInputValue(_controllerPrice!.text);
    });
    // 监听数量输入框变化
    _controllerCount!.addListener(() {
      final value = _controllerCount!.text;
      if (value.contains("%")) {
        return;
      }
      _stateNotifier.updateCountInputValue(_controllerCount!.text);
    });
    // 监听跟踪委托输入框变化
    _controllerTrigger!.addListener(() {
      ref
          .read(futuresStateProvider(type: widget.coinType).notifier)
          .updateTriggerPriceInputValue(_controllerTrigger!.text);
    });
    // 监听价格输入框焦点变化
    _focusNodePrice!.addListener(() {
      if (_focusNodePrice!.hasFocus == false) {
        if (_controllerPrice!.text.isNullOrBlank) {
          _controllerPrice!.text = '';
          return;
        }
        _alignManualPriceAfterEditing();
      }
    });
    // 监听计划委托价格输入框焦点变化
    _marketPriceFocusNode.addListener(() {
      if (_marketPriceFocusNode.hasFocus == false) {
        if (_controllerPrice!.text.isNullOrBlank) {
          _controllerPrice!.text = '';
          return;
        }
        _alignManualPriceAfterEditing();
      }
    });

    // 监听下单成功的回调
    eventBus.on<MSXJCFuturesOrderNotification>().listen((event) {
      if (event.isSuccess) {
        if (event.clearOrderStopPL) {
          _stopProfitLossKey.currentState?.clearOrderInputs();
        }
        // _localDataStore!.getBool(kContinuouslyPlacingOrdersIsOn).then((value) {
        //   bool isPlaceOrder = value ?? false;
        //   if (!isPlaceOrder) {
        //     // 不是连续下单，清空数量
        //     _slisderStateKey.currentState?.updateValue(0);
        //     ref.read(futuresStateProvider(type: widget.coinType).notifier).updateSliderValue(0);
        //     _controllerCount!.text = "";
        //   }
        // });

        final value = MSXMMKVUtil.getBool(kContinuouslyPlacingOrdersIsOn);
        bool isPlaceOrder = value ?? false;
        if (!isPlaceOrder) {
          // 不是连续下单，清空数量
          _slisderStateKey.currentState?.updateValue(0);
          ref
              .read(futuresStateProvider(type: widget.coinType).notifier)
              .updateSliderValue(0);
          _controllerCount!.text = "";
        }
      }
    });
    // 点击了盘口区的cell
    eventBus.on<MSXJCFuturesFillValue>().listen((event) {
      // _localDataStore!.getBool(kClickDepthBringNumberIsOn).then((value) {
      // 点击深度带入数量：默认开启；开启时点击深度图，带入数量（累计数量）到输入框，若点击的数量超出用户可买/可卖最大数量的，数量输入框填充用户可买/可卖最大数量；
      // bool bringNumberIsOn = value ?? false;
      // MSXUnitType unitType =
      //     ref.read(futuresStateProvider(type: _coinType)).unitType;
      // 如果是成本价值点击不需要带入数量
      // if (bringNumberIsOn && unitType != MSXUnitType.costValue) {
      //   Decimal amountDecimal = event.amountDecimal;
      //   final maxF = MSXFuturesDataCenter.getCountPrecision(
      //       coinType: _coinType, symbolM: _symbolM);
      //   String amountDecimalString = amountDecimal.formatString(
      //       digits: maxF, mode: MSXRoundingMode.floor);
      //   final state = ref.read(futuresStateProvider(type: _coinType));
      //   if (event.isSell) {
      //     final longMath = kGlobalRef
      //         .read(futuresStateProvider(type: _coinType))
      //         .getMath(MSXLongShortDirection.LONG);
      //     final longMax = state
      //         .getShowAmounts(longMath.openLongAmounts().toBigInt(),
      //             isLong: true)
      //         .decimal;
      //     if (longMax == 0.decimal) {
      //       amountDecimalString = "";
      //     } else if (amountDecimal > longMax) {
      //       // 选择的累计数量超过最大值了
      //       amountDecimalString =
      //           longMax.formatString(digits: maxF, mode: MSXRoundingMode.floor);
      //     }
      //   } else {
      //     final shortMath = kGlobalRef
      //         .read(futuresStateProvider(type: _coinType))
      //         .getMath(MSXLongShortDirection.SHORT);
      //     final shortMax = state
      //         .getShowAmounts(shortMath.openShortAmounts().toBigInt(),
      //             isLong: false)
      //         .decimal;
      //     if (shortMax == 0.decimal) {
      //       amountDecimalString = "";
      //     } else if (amountDecimal > shortMax) {
      //       // 选择的累计数量超过最大值了
      //       amountDecimalString =
      //           shortMax.formatString(digits: maxF, mode: MSXRoundingMode.floor);
      //     }
      //   }
      //   _controllerCount!.text =
      //       amountDecimalString.removeGroupingSeparator() ?? "";
      //   _deepCountAnimationController.forward();
      // } else {
      //   _controllerCount!.text = "";
      // }
      // });
    });

    /// 跟踪委托的输入框（比例、价距）
    _focusNodeTracking!.addListener(() {
      if (_focusNodeTracking!.hasFocus == false) {
        String callbackVal = _controllerTracking!.text;
        if (callbackVal.isEmpty) {
          return;
        }
        _setTrackingController(callbackVal);
      }
    });
  }

  // 只在手工价格偏离 tick 网格时改为向上档位，并通过 Toast 明示最终值。
  void _alignManualPriceAfterEditing() {
    final rawPrice = _controllerPrice!.text;
    final price = rawPrice.decimal;
    final tickSize = _futuresState.symbolM.minStepPrice.decimal;
    if (price <= Decimal.zero ||
        MSXFuturesPriceRule.isOnTick(price: price, tickSize: tickSize)) {
      return;
    }
    final alignedPrice = _futuresState.getFinalStepPrice(rawPrice);
    _controllerPrice!.text = alignedPrice;
    XCMToast.message(context.l10n().jc_price_tick_aligned.format([
      tickSize.toString(),
      alignedPrice,
    ]));
  }

  void _addRefListen() {
    // 监听交易对Model的变化
    ref.listen(
        futuresStateProvider(type: _coinType).select((value) => value.symbolM),
        (previous, next) {
      if (next.symbol.isNullOrEmpty) {
        return;
      }
      String prevSymbol = previous?.symbol ?? "";
      String nextSymbol = next.symbol;
      if (prevSymbol.isNotNullOrEmpty && prevSymbol != nextSymbol) {
        _controllerPrice!.text = "";
        _controllerCount!.text = "";
        _slisderStateKey.currentState?.updateValue(0);
        _stateNotifier.updateSliderValue(0);
        _amplitudeType = "";
        _setTrackingController("");
      }
    });
    // 监听数量单位类型
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.unitType),
        (previous, next) {
      _controllerCount!.text = "";
      _slisderStateKey.currentState?.updateValue(0);
      _stateNotifier.updateSliderValue(0);
    });
    // 监听订单类型
    ref.listen(
        futuresStateProvider(type: widget.coinType).select((v) => v.orderType),
        (previous, next) {
      if (next == MSXFuturesOrderType.TRIGGER) {
        _controllerPrice!.text =
            _marketPriceIsSelected ? "" : _futuresState.priceInputValue;
      }
    });
    // 监听更新价格输入框的值
    ref.listen<String>(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.priceInputFillValue), (previous, next) {
      // 计划委托&市价状态不更新价格
      if (_futuresState.orderType == MSXFuturesOrderType.TRIGGER &&
          _marketPriceIsSelected) {
        return;
      }
      if (next.isNullOrEmpty) {
        return;
      }
      final digits = _futuresState.symbolM.pricePrecision;
      final price = next.removeGroupingSeparator() ?? "";
      String controllerPriceText = price.decimal
          .formatString(digits: digits)
          .removeGroupingSeparator()
          .toString();
      _controllerPrice!.text = controllerPriceText;
      bool isUserClick =
          ref.read(futuresStateProvider(type: _coinType)).isUserClick;
      if (isUserClick) {
        final MSXFuturesOrderType orderType = ref.watch(
            futuresStateProvider(type: widget.coinType)
                .select((value) => value.orderType));
        if (orderType == MSXFuturesOrderType.LIMIT ||
            orderType == MSXFuturesOrderType.POST_ONLY) {
          // 限价单 只做Maker
          _limitPostOnlyAnimationController.forward();
          // 触发点击按钮的振动反馈
          HapticFeedback.lightImpact();
        } else if (orderType == MSXFuturesOrderType.TRIGGER) {
          // 计划委托
          if (_marketPriceIsSelected == false) {
            _triggerAnimationController.forward();
            // 触发点击按钮的振动反馈
            HapticFeedback.lightImpact();
          }
        }
      }
    });
    // 监听滑动条的值
    ref.listen(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.sliderValue), (previous, next) {
      if (next > 0 && next <= 100) {
        _controllerCount!.text = "$next%";
      } else {
        _controllerCount!.text = "";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    myContext = context;
    _addRefListen();
    _initBuildContextData();
    return _getHeadMarketWidget();
  }

  Widget _getHeadMarketWidget() {
    final orderType = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.orderType));
    List<Widget> children = [
      // 全仓 调整杠杆
      _adjustingTheLever(),
      // 开仓 平仓
      Container(
        margin: const EdgeInsets.only(top: 8),
        child: _getBuySellTypeWidget(),
      ),
      //  输入框相关
      _inputAndSelectInputWidget(),
    ];
    // 移除赠金入口
    if (widget.isShowValidCoupons && MSXUserInfoManager().isLogin()) {
      children.add(_experienceGold());
    }
    if (orderType != MSXFuturesOrderType.TRACKING &&
        _selectedTradeState != MSXPositionDirection.CLOSE) {
      children.add(
        // 止盈止损
        _stopProfitLoss(),
      );
    } else if (orderType == MSXFuturesOrderType.TRACKING) {
      children.add(
        // 激活价格
        _activatePrice(),
      );
    }

    children.add(
      // 买入开多 卖出开空
      _buySellButtonWidget(orderType),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  // 全仓 调整杠杆
  Widget _adjustingTheLever() {
    ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.symbolM));
    ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.allPositionList));
    ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.symbolLeverList));
    // 空仓时顶部类型来自账户模式；持仓先刷新、模式后返回时也要更新文案。
    ref.watch(leverModelProvider(widget.coinType)
        .select((value) => value.positionType));

    final longLever = _futuresState.getLeverage(MSXLongShortDirection.LONG);
    final shortLever = _futuresState.getLeverage(MSXLongShortDirection.SHORT);
    final longType = _futuresState.getLeverType(MSXLongShortDirection.LONG);
    final shortType = _futuresState.getLeverType(MSXLongShortDirection.SHORT);
    final bothType = _futuresState.getLeverType(MSXLongShortDirection.LONG);

    final longTypeText = longType == MSXLeverageType.CROSS
        ? context.l10n().full_warehouse
        : context.l10n().futures_isolated;
    final shortTypeText = shortType == MSXLeverageType.CROSS
        ? context.l10n().full_warehouse
        : context.l10n().futures_isolated;

    // 是否为简约模式
    bool isSimpleMode = ref.watch(leverModelProvider(widget.coinType)
        .select((value) => value.isSimpleMode));

    List<Widget> rowChildren = [];
    if (widget.orderLayoutType == MSXJCOrderLayoutType.left) {
      if (isSimpleMode) {
        final isCross = bothType == MSXLeverageType.CROSS;
        final bothMarginTypeText = isCross
            ? context.l10n().full_warehouse
            : context.l10n().futures_isolated;
        rowChildren = [
          // 先注释展示多空合并的UI
          _marginTypeWidget(bothMarginTypeText, isCross),
          const SizedBox(width: 8),
          _leverWidget(longLever.decimal, isCross),
        ];
      } else {
        rowChildren = [
          _fullWarehouseWidget(
              MSXJCStoreType.longStore, longTypeText, "${longLever}X"),
          const SizedBox(width: 8),
          _fullWarehouseWidget(
              MSXJCStoreType.shortStore, shortTypeText, "${shortLever}X"),
        ];
      }
    } else {
      if (isSimpleMode) {
        final isCross = bothType == MSXLeverageType.CROSS;
        final bothMarginTypeText = isCross
            ? context.l10n().full_warehouse
            : context.l10n().futures_isolated;
        rowChildren = [
          const Expanded(child: SizedBox()),
          _marginTypeWidget(bothMarginTypeText, isCross),
          const SizedBox(width: 8),
          _leverWidget(longLever.decimal, isCross),
        ];
      } else {
        rowChildren = [
          const Expanded(child: SizedBox()),
          _fullWarehouseWidget(
              MSXJCStoreType.longStore, longTypeText, "${longLever}X"),
          const SizedBox(width: 8),
          _fullWarehouseWidget(
              MSXJCStoreType.shortStore, shortTypeText, "${shortLever}X"),
        ];
      }
    }
    return Container(
      alignment: Alignment.center,
      // padding: EdgeInsets.only(top: 10),
      child: Row(
        children: rowChildren,
      ),
    );
  }

  Widget _marginTypeWidget(String text, bool isCross) {
    return InkWell(
      onTap: () {
        MSXUserBehaviorTracker().trackButtonClick('全逐仓切换按钮',
            screenName: '合约主页面', extraData: {'isCross': isCross});
        showMarginTypeDialog(context,
            dialog: MSXFuturesMarginTypeDialog(
              coinType: widget.coinType,
              symbolM: _futuresState.symbolM,
              isCross: isCross,
            ));
      },
      child: Container(
        height: 24,
        // width: 70,
        alignment: Alignment.center,
        padding: const EdgeInsets.only(left: 8, right: 8),
        decoration: BoxDecoration(
          border:
              Border.all(color: context.cvColors().borderStrong, width: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text, style: context.cvColors().textFirst.s12W400),
      ),
    );
  }

  Widget _leverWidget(Decimal lever, bool isCross) {
    final text = "${lever}X";
    return InkWell(
      onTap: () {
        final positionM = MSXFuturesDataCenter.getPositionModel(
            coinType: widget.coinType,
            longshortType: MSXLongShortDirection.LONG,
            symbol: _futuresState.symbolM.symbol);
        MSXUserBehaviorTracker().trackPageView('调整杠杆弹出框', isDialog: true);
        showFuturesAdjustLeverDialog(context,
            dialog: MSXFuturesAdjustLeverDialog(
              coinType: widget.coinType,
              longShortType: MSXLongShortDirection.LONG,
              symbolM: _futuresState.symbolM,
              positionM: positionM,
              isSimpleMode: true,
            ));
      },
      child: Container(
        height: 24,
        padding: const EdgeInsets.only(left: 8, right: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border:
              Border.all(color: context.cvColors().borderStrong, width: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text, style: context.cvColors().textFirst.s12W400),
      ),
    );
  }

  /// 开平仓切换与现货买卖切换共用配色：容器底轨、激活层滑块及主／次文字色。
  Widget _getBuySellTypeWidget() {
    final colors = context.cvColors();
    return CustomSlidingSegmentedControl<int>(
      height: 28,
      isStretch: true,
      initialValue: _selectedTradeState == MSXPositionDirection.OPEN ? 0 : 1,
      children: {
        0: Padding(
          padding: const EdgeInsetsGeometry.all(2),
          child: AutoSizeText(context.l10n().flutter_futures_open_position,
              minFontSize: 8,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: (_selectedTradeState == MSXPositionDirection.OPEN
                      ? colors.textFirst : colors.textSecond).s14W500),
        ),
        1: Padding(
          padding: const EdgeInsetsGeometry.all(2),
          child: AutoSizeText(context.l10n().flutter_futures_close_position,
              minFontSize: 8,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: (_selectedTradeState == MSXPositionDirection.OPEN
                      ? colors.textSecond : colors.textFirst).s14W500),
        ),
      },
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: colors.container,
      ),
      thumbDecoration: BoxDecoration(
        color: colors.layerActive,
        borderRadius: BorderRadius.circular(4),
      ),
      onValueChanged: (v) {
        final tradeState =
            v == 0 ? MSXPositionDirection.OPEN : MSXPositionDirection.CLOSE;
        MSXUserBehaviorTracker()
            .trackButtonClick('合约页面开平仓切换点击', screenName: '合约主页面', extraData: {
          'tradeType': v == 0 ? 'buy' : 'sell',
        });
        if (_selectedTradeState != tradeState) {
          _slisderStateKey.currentState?.updateValue(0);
          _stateNotifier.updateSliderValue(0);
          setState(() {
            _selectedTradeState = tradeState;
          });
          _updateUIValue();
          _controllerCount!.text = "";
          widget.openCloseCallBack!(tradeState);
        }
      },
    );
  }

  // 全仓 开多 开空 MSXJCStoreType
  Widget _fullWarehouseWidget(MSXJCStoreType storeType, String typeText, value) {
    Color textColor;
    if (storeType == MSXJCStoreType.longStore) {
      textColor = context.cvColors().tradeBuy;
    } else {
      textColor = context.cvColors().tradeSell;
    }
    return Container(
      height: 24,
      alignment: Alignment.center,
      padding: const EdgeInsets.only(left: 8, right: 8),
      decoration: BoxDecoration(
          border: Border.all(color: context.cvColors().borderStrong, width: 1),
          borderRadius: BorderRadius.circular(4)),
      child: InkWell(
        onTap: () {
          final lsType = storeType == MSXJCStoreType.longStore
              ? MSXLongShortDirection.LONG
              : MSXLongShortDirection.SHORT;
          final positionM = MSXFuturesDataCenter.getPositionModel(
              coinType: widget.coinType,
              longshortType: lsType,
              symbol: _futuresState.symbolM.symbol);
          showFuturesAdjustLeverDialog(context,
              dialog: MSXFuturesAdjustLeverDialog(
                coinType: widget.coinType,
                longShortType: lsType,
                symbolM: _futuresState.symbolM,
                isShowMarginType: true,
                positionM: positionM,
              ));
        },
        child: Row(
          children: [
            Text(typeText,
                style: context.font10().copyWith(
                      color: context.cvColors().blackWhiteA80,
                      fontWeight: FontWeight.w400,
                    )),
            Container(
              margin: const EdgeInsets.only(left: 5),
              // padding: const EdgeInsets.only(top: 2),
              child: Text(value,
                  style: context.font10().copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w400,
                      )),
            ),
          ],
        ),
      ),
    );
  }

  // 下拉输入框和输入框相关
  Widget _inputAndSelectInputWidget() {
    return Column(
      children: [
        // 现单价
        _getOrderType(),
        // 价格
        _priceInput(),
        // 数量
        _countInput(),
        // 滑杆
        _customSlider(),
        // 可用金额
        _availableAmount(),
        // 普通合约与 RWA 合约共用此入口：开关放在可用金额下方、止盈止损区域之前。
        MSXTradeFeeDeduction(controller: widget.feeDeductionController),
      ],
    );
  }

  // 可用金额
  Widget _availableAmount() {
    return Consumer(
      builder: (context, ref, child) {
        final isSimType = (_coinType == MSXKlineMarketType.simUType ||
            _coinType == MSXKlineMarketType.simCType);
        final symbolM = ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.symbolM));
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.balanceM));
        // 可用金额优先使用余额列表，监听列表提交以覆盖 HTTP 和 WS 的余额更新。
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.balanceModelList));
        // 可用余额还依赖全仓盈亏和维持保证金；持仓、行情或风险档位就绪后立即重算。
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.allPositionList));
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.allMarkPriceMap));
        // 全仓可用依赖所有持仓行情，其他币对价格变化也必须触发重算。
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.allCoinTickersMap));
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.allLeverList));
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.allSymbolList));
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.allSymbolListComplete));
        final peer = widget.coinType.unifiedFuturesPeer;
        if (peer != null) {
          final quotes = futuresStateProvider(type: peer);
          ref.watch(quotes.select((state) => state.allMarkPriceMap));
          ref.watch(quotes.select((state) => state.allLeverList));
          ref.watch(quotes.select((state) => state.allSymbolList));
        }
        ref.watch(leverModelProvider(widget.coinType));
        ref.watch(futuresStateProvider(type: widget.coinType)
            .select((value) => value.markPriceM));
        // 按结算币精度固定小数位，保证可用余额显示对齐。
        final availableBalance = MSXUserInfoManager().isLogin()
            ? formatFuturesAvailableBalance(
                _futuresState.getRealAvailableBalance(
                    scale: symbolM.coinPrecision),
                precision: symbolM.coinPrecision,
              )
            : "--";
        final unit =
            widget.coinType.isUBased ? symbolM.quoteCoin : symbolM.baseCoin;
        final balanceRefreshFailed = ref.watch(
          futuresStateProvider(type: widget.coinType).select(
            (state) =>
                state.failedTradingBalanceCoins.contains(unit.toLowerCase()),
          ),
        );
        final balanceText = "$availableBalance ${unit.toUpperCase()}";
        final showTransfer = Global.channelConfigModel?.appConfig?.showTransfer == true;
        return Row(
          children: [
            Text(

                /// 可用
                context.l10n().available,
                style: context.cvColors().textThird.s12W400,
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
            // Spacer(),
            Expanded(
              child: InkWell(
                onTap: showTransfer && !isSimType
                    ? () {
                        pushToTransferWithCoinType(
                            coinType: widget.coinType, symbolM: symbolM);
                      }
                    : null,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(),
                            child: Text(balanceText,
                                style: context.cvColors().textFirst.s12W400,
                                strutStyle: const StrutStyle(
                                  forceStrutHeight: true,
                                )),
                          ),
                          // 刷新失败时在上次余额旁显示提示，不占用主金额的文案。
                          if (balanceRefreshFailed &&
                              MSXUserInfoManager().isLogin())
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Tooltip(
                                message: context.l10n().quota_data_load_failed,
                                child: Icon(
                                  Icons.error_outline,
                                  size: 14,
                                  color: context.cvColors().textThird,
                                ),
                              ),
                            ),
                          Visibility(
                              visible:
                                  isSimType && MSXUserInfoManager().isLogin(),
                              child: InkWell(
                                onTap: () {
                                  showSimulatorBounesAlert(
                                      context, widget.coinType);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: SvgPicture.asset(context.assetNoDark(
                                      MsximageAsset.assetSvgMsxUserHelp)),
                                ),
                              ))
                        ],
                      ),
                    ),
                    Visibility(
                      visible: !isSimType && showTransfer,
                      child: Container(
                        margin: const EdgeInsets.only(left: 4, right: 0),
                        child: SvgPicture.asset(
                          context.asset(
                              MsximageAsset.assetSvgMsxFuturesBtnTransfer,
                              noDark: true),
                          width: 14,
                          height: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // 下单类型的组件
  Widget _getOrderType() {
    final orderType = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.orderType));
    return InkWell(
      onTap: () {
        MSXUserBehaviorTracker()
            .trackButtonClick('合约切换委托类型点击事件', screenName: '合约主页面', extraData: {
          'orderType': orderType.value,
        });
        showFuturesSelectOrderTypeDialog(
          context: context,
          selectedOrderType: orderType,
          onClick: (value) {
            /// 下单类型变化了
            if (value != orderType) {
              setState(() {
                _stateNotifier.updateOrderType(value);
                _stateNotifier.updateIsSelectedActivatePrice(false);
                _amplitudeType = "";
                _setTrackingController("");
              });
              _updateUIValue();
              widget.orderTypeCallback!(value);
            }
          },
        );
      },
      child: Container(
        height: 28,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: context.cvColors().bgInput,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
        ),
        child: Row(
          children: [
            const SizedBox(width: 8),
            Text(
              orderType.showText(context),
              style: context.cvColors().textFirst.s12W500,
            ),
            Visibility(
              visible: orderType == MSXFuturesOrderType.TRACKING,
              child: InkWell(
                onTap: () {
                  showCommonTipsBottomSheetDialog(context,
                      title: context.l10n().futures_tracking,
                      content: context.l10n().futures_tracking_tips,
                      useInverseButtonStyle: true);
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: SvgPicture.asset(
                    context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonTips),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird, BlendMode.srcATop),
                  ),
                ),
              ),
            ),
            const Spacer(),
            context.walletDropDownImage(),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  // 金额输入框
  Widget _priceInput() {
    final symbolM = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.symbolM));
    final orderType = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.orderType));
    if (orderType == MSXFuturesOrderType.LIMIT ||
        orderType == MSXFuturesOrderType.POST_ONLY) {
      // 限价单 和 只做Maker
      return Container(
          margin: const EdgeInsets.only(top: 8),
          child: MSXCommonTradeTextfieldWidget(
            height: 36,
            textSize: 12,
            rightTextSize: 12,
            focusNode: _focusNodePrice!,
            controller: _controllerPrice!,
            maxAccuracy: symbolM.pricePrecision,
            hintText: context.l10n().price,
            topText:
                '${context.l10n().price}(${_symbolM.quoteCoin.toUpperCase()})',
            rightText: _symbolM.quoteCoin.toUpperCase(),
            bounceAnimationController: _limitPostOnlyAnimationController,
          ));
    } else if (orderType == MSXFuturesOrderType.MARKET) {
      // 市价单
      return Container(
          height: 36,
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.only(left: 8, right: 8),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: context.cvColors().bgInput,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            context.l10n().market_price,
            style: context.cvColors().textDisable.s12W500,
          ));
    } else if (orderType == MSXFuturesOrderType.TRIGGER) {
      // 计划委托
      return _triggerInput();
    } else if (orderType == MSXFuturesOrderType.TRACKING) {
      // 跟踪委托
      return _trackingWidget();
    } else {
      return const SizedBox();
    }
  }

  /// 计划委托的输入框
  Widget _triggerInput() {
    if (_futuresState.triggerPriceInputValue.isEmpty) {
      _controllerTrigger!.text = _futuresState.triggerPriceInputValue;
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          _leftInputRightButton(
              triggerType: MSXJCTriggerType.triggerPrice,
              controller: _controllerTrigger!,
              focusNode: _triggerPriceFocusNode),
          _leftInputRightButton(
              triggerType: MSXJCTriggerType.marketPrice,
              controller: _controllerPrice!,
              focusNode: _marketPriceFocusNode),
        ],
      ),
    );
  }

  /// 左边是输入框，右边是按钮
  Widget _leftInputRightButton({
    required MSXJCTriggerType triggerType,
    required TextEditingController controller,
    required FocusNode focusNode,
  }) {
    final symbolM = ref.watch(futuresStateProvider(type: widget.coinType)
        .select((value) => value.symbolM));
    String hintText = triggerType == MSXJCTriggerType.triggerPrice
        ? context.l10n().futures_trigger_price
        : context.l10n().market_price;
    String rightText = "";
    if (triggerType == MSXJCTriggerType.triggerPrice) {
      //
      rightText = _coinSelectedPrice.shortTitle(context);
    } else if (triggerType == MSXJCTriggerType.marketPrice) {
      // 市价
      rightText = context.l10n().futures_trigger_market_price;
    } else {
      rightText = "";
    }
    Color rightTextColor = context.cvColors().textFirst;
    if (triggerType == MSXJCTriggerType.marketPrice && _marketPriceIsSelected) {
      rightTextColor = context.cvColors().main;
    } else {
      rightTextColor = context.cvColors().textFirst;
    }

    return Container(
      margin: EdgeInsets.only(
          top: triggerType == MSXJCTriggerType.triggerPrice ? 0 : 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: !_marketPriceIsSelected &&
                    triggerType == MSXJCTriggerType.marketPrice
                ? MSXCommonTradeTextfieldWidget(
                    height: 36,
                    textSize: 12,
                    rightTextSize: 12,
                    key: _marketTextFieldGlobalKey,
                    maxAccuracy: symbolM.pricePrecision,
                    // 价格精度：数量精度
                    focusNode: _focusNodePrice!,
                    controller: controller,
                    hintText: context.l10n().price,
                    topText:
                        '${context.l10n().price}(${symbolM.quoteCoin.toUpperCase()})',
                    bounceAnimationController: _triggerAnimationController,
                  )
                : MSXCommonTradeTextfieldWidget(
                    height: 36,
                    textSize: 12,
                    rightTextSize: 12,
                    controller: triggerType == MSXJCTriggerType.triggerPrice
                        ? controller
                        : _controllerMarketPriceTrigger!,
                    focusNode: focusNode,
                    enableInput: triggerType == MSXJCTriggerType.triggerPrice,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      MSXNumberTextInputFormatter(
                        decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                        groupSeparator: MSXAppInfoManager().groupSeparator(),
                        decimalDigits: symbolM.pricePrecision,
                      ),
                    ],
                    hintText: hintText,
                    topText: hintText,
                  ),
          ),
          // 右边的按钮
          InkWell(
            onTap: triggerType == MSXJCTriggerType.triggerPrice
                ? () {
                    /// 选择最新和标记
                    _selectedTriggerType();
                  }
                : () {
                    /// 市价切换
                    final flag = !_marketPriceIsSelected;
                    _stateNotifier.updateIsPlanMarketPrice(flag);
                    setState(() {
                      _marketPriceIsSelected = flag;
                    });
                    _controllerPrice!.text =
                        flag ? "" : _futuresState.priceInputValue;
                  },
            child: Container(
              width: 60,
              height: 36,
              margin: const EdgeInsets.only(left: 8, right: 0),
              alignment: Alignment.center,
              key: triggerType == MSXJCTriggerType.triggerPrice
                  ? _marketPriceGlobalKey
                  : null,
              decoration: BoxDecoration(
                color: context.cvColors().bgInput,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                rightText,
                textAlign: TextAlign.center,
                style: rightTextColor.s12W500,
              ),
            ),
          )
        ],
      ),
    );
  }

  // 数量
  Widget _countInput() {
    final unitType = ref.watch(futuresStateProvider(type: _coinType)
        .select((value) => value.unitType));
    final maxF = _futuresState.getOrderCountPrecision();
    var hintText = unitType.getName(context);
    final unitText =
        _coinType.amountsUnit(ref: context as WidgetRef, unitType: unitType);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      // 数量输入与合约规则说明放在同一区域，提交数量不再二次取整。
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXCommonTradeTextfieldWidget(
            height: 36,
            textSize: 12,
            rightTextSize: 12,
            // 张单位允许录入待校验小数，由底部提示说明整张规则；币数量单位仍按面值精度限制输入。
            maxAccuracy: maxF,
            inputFormatters: [
              MSXFuturesQuantityFormatter(
                digits: maxF,
                allowFractionalInput: unitType == MSXUnitType.cont,
                onRejected: unitType == MSXUnitType.cont
                    ? null
                    : () => XCMToast.error(context
                        .l10n()
                        .futures_quantity_precision_error
                        .format(['$maxF'])),
              )
            ],
            focusNode: _focusNodeCount!,
            controller: _controllerCount!,
            hintText: hintText,
            rightText: unitText,
            topText: '$hintText($unitText)',
            isRightCanClick: true,
            rightClickCallBack: () {
              MSXUserBehaviorTracker().trackButtonClick('合约切换单位点击事件',
                  screenName: '合约主页面',
                  extraData: {
                    'unitType': unitType.value,
                  });
              widget.unitCallBack!();
            },
          ),
          // 数量和滑竿状态异步变化时重算校验文案，并在可提交数量恢复后还原普通颜色。
          Consumer(
            builder: (context, ref, child) {
              final state = ref.watch(futuresStateProvider(type: _coinType));
              final inputQuantities = [
                state.getZhang(MSXLongShortDirection.LONG),
                state.getZhang(MSXLongShortDirection.SHORT),
              ];
              // 输入框共用多空状态，取两侧各自的较高最低价值，确保提示对买卖方向都成立。
              Decimal? minimumCostValue;
              Decimal? minimumNominalValue;
              if (state.unitType == MSXUnitType.costValue ||
                  state.unitType == MSXUnitType.nominalValue) {
                for (final direction in [
                  MSXLongShortDirection.LONG,
                  MSXLongShortDirection.SHORT,
                ]) {
                  final price = state.getMathPrice(direction).decimal;
                  if (price <= Decimal.zero) continue;
                  if (state.unitType == MSXUnitType.nominalValue) {
                    final sideValue =
                        MSXFuturesQuantityText.minimumNominalValue(
                      symbol: state.symbolM,
                      price: price,
                    );
                    if (minimumNominalValue == null ||
                        sideValue > minimumNominalValue) {
                      minimumNominalValue = sideValue;
                    }
                    continue;
                  }
                  final leverage = state.getLeverage(direction);
                  if (leverage <= BigInt.zero) {
                    continue;
                  }
                  final sideCost = MSXFuturesQuantityText.minimumCostValue(
                    symbol: state.symbolM,
                    price: price,
                    leverage: leverage,
                  );
                  if (minimumCostValue == null ||
                      sideCost > minimumCostValue) {
                    minimumCostValue = sideCost;
                  }
                }
              }
              final hasInvalidInput = MSXFuturesQuantityText.hasInvalidInput(
                input: state.countInputValue,
                sliderActive: state.sliderValue > 0,
                quantities: inputQuantities,
                minQty: state.symbolM.minQty.decimal,
                unitType: state.unitType,
              );
              if (!hasInvalidInput) {
                return const SizedBox.shrink();
              }
              final invalidQuantity = inputQuantities.firstWhere(
                (quantity) => !MSXFuturesOrderQuantity.isValid(
                  quantity,
                  minQty: state.symbolM.minQty.decimal,
                ),
                orElse: () => inputQuantities.first,
              );
              return Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  MSXFuturesQuantityText.inputError(
                    context,
                    state.symbolM,
                    input: state.countInputValue,
                    quantity: invalidQuantity,
                    unitType: state.unitType,
                    minimumCostValue: minimumCostValue,
                    minimumNominalValue: minimumNominalValue,
                  ),
                  style: context.cvColors().textError.s10W400,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // 滑竿
  Widget _customSlider() {
    var sliderWidth = (widget.width - 14);
    List<Widget> columnChildren = [];
    columnChildren.add(SizedBox(
      height: 50,
      // margin: const EdgeInsets.symmetric(vertical: 12),
      child: MSXJCDiamondNodeSlisder(
        bubbleUnit: "%",
        key: _slisderStateKey,
        width: sliderWidth,
        isShowBubble: true,
        valueChanged: (value) {
          _stateNotifier.updateSliderValue(value);
        },
      ),
    ));
    return Column(
      children: columnChildren,
    );
  }

  /// 体验金
  /// futures_tips
  /// futures_tips_dark
  Widget _experienceGold() {
    final couponsCount = _futuresState.validCouponList.length;
    return Container(
      width: widget.width,
      height: 32,
      padding: const EdgeInsets.only(left: 8, right: 8),
      margin: const EdgeInsets.only(bottom: 10, top: 10),
      decoration: BoxDecoration(
        color: context.cvColors().bgCommonQuaternary,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Text(context.l10n().bonuses,
              softWrap: false,
              textAlign: TextAlign.right,
              style: context.cvColors().textFirst.s12W500,
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )),
          const Spacer(),
          InkWell(
            onTap: () {
              if (widget.coinType.isOpenFuture ?? false) {
                /// 点击展示体验金
                MSXUserBehaviorTracker().trackButtonClick(
                  '合约主页面体验金点击',
                  screenName: '合约主页面',
                );
                showSelectCouponDialog(context, coinType: widget.coinType);
              } else {
                // 弹窗开通合约
                showOpenFuturesAlert(
                  context,
                  coinType: MSXKlineMarketType.uType,
                  fromFuturesPage: false,
                );
              }
            },
            child: Row(
              children: [
                Text('$couponsCount',
                    softWrap: false,
                    textAlign: TextAlign.right,
                    style: context.cvColors().textFirst.s12W500,
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )),
                Text(
                  ' ${context.l10n().futures_cont}',
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: context.cvColors().textFirst.s12W400,
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ),
                ),
                const SizedBox(
                  width: 4,
                ),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon,
                      noDark: true),
                  width: 10,
                  height: 10,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcATop),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  // 止盈止损
  Widget _stopProfitLoss() {
    return MSXJCFuturesStopProfitLossWidget(
      key: _stopProfitLossKey,
      width: widget.width,
      coinType: widget.coinType,
      seniorCallBack: () {
        widget.seniorCallBack!();
      },
      tpSlCallBack: (isSelected) {
        widget.tpSlCallBack(isSelected);
      },
    );
  }

  // 买入开多 卖出开空
  Widget _buySellButtonWidget(MSXFuturesOrderType orderType) {
    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 16),
      child: MSXJCFuturesBuySellButtonWidget(
        addOrderCallback: widget.addOrderCallback,
      ),
    );
  }

  /// 当下单类型改变了，或者开平仓改变了，更新最新价
  void _updateUIValue() {
    final latestPrice = ref.read(
        futuresStateProvider(type: _coinType)
            .select((value) => value.latestTradeOrTickerPrice));
    final symbolM = ref.read(futuresStateProvider(type: widget.coinType)
        .select((value) => value.symbolM));
    String newestPriceText = "";
    if (latestPrice.decimal != 0.decimal) {
      newestPriceText = latestPrice.decimal
              .formatString(digits: symbolM.pricePrecision)
              .removeGroupingSeparator() ??
          "";
    }
    if (newestPriceText.isNullOrBlank) {
      _controllerPrice!.text = '';
      return;
    }
    _controllerPrice!.text = _futuresState.getFinalStepPrice(newestPriceText);
  }

  /// 跟踪委托的输入框【比例、回调幅度】
  Widget _trackingWidget() {
    final trackType = ref.watch(futuresStateProvider(type: _coinType)
        .select((value) => value.trackType));
    // 跟踪委托-快捷回调率1
    late String fastTrackCallbackRate1 =
        "${_symbolM.fastTrackCallbackRate1.decimal * 100.decimal}";
    if (fastTrackCallbackRate1.decimal <= 0.decimal) {
      fastTrackCallbackRate1 = "1";
    }
    // 跟踪委托-快捷回调率2
    late String fastTrackCallbackRate2 =
        "${_symbolM.fastTrackCallbackRate2.decimal * 100.decimal}";
    if (fastTrackCallbackRate2.decimal <= 0.decimal) {
      fastTrackCallbackRate2 = "2";
    }

    return Container(
      width: widget.width,
      // height: 36 * 2 + 8,
      margin: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          /// 比例/价距
          InkWell(
            onTap: () {
              _selectedTrackType(trackType);
            },
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                  color: context.cvColors().bgInput,
                  borderRadius: BorderRadius.circular(MSXUIConstants.px_4)),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Text(
                    trackType.title(context),
                    style: context.cvColors().textFirst.s12W500,
                  ),
                  const Spacer(),
                  context.walletDropDownImage(),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),

          /// 回调幅度
          if (trackType == MSXJCFuturesTrackType.ratio)
            Container(
              height: 36,
              margin: const EdgeInsets.only(top: 8),
              child: Row(
                // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: MSXCommonTradeTextfieldWidget(
                      height: 36,
                      textSize: 12,
                      rightTextSize: 12,
                      rightText: "%",
                      isAlwaysShowRightText: true,
                      hintText: context.l10n().futures_callback_amplitude,
                      // 回调幅度
                      focusNode: _focusNodeTracking!,
                      controller: _controllerTracking!,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        // 禁止负号输入
                        FilteringTextInputFormatter.deny('-'),
                        // 限制小数位数为2位
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}'),
                        ),
                      ],
                    ),
                  ),
                  _trackingPartBtn(
                      value: "$fastTrackCallbackRate1%",
                      isSelected: _amplitudeType == fastTrackCallbackRate1,
                      onTap: () {
                        _trackingPartBtnOnTap(type: fastTrackCallbackRate1);
                      }),
                  _trackingPartBtn(
                      value: "$fastTrackCallbackRate2%",
                      isSelected: _amplitudeType == fastTrackCallbackRate2,
                      onTap: () {
                        _trackingPartBtnOnTap(type: fastTrackCallbackRate2);
                      }),
                ],
              ),
            )
          else
            Container(
              // 价距地输入框
              margin: const EdgeInsets.only(top: 8),
              child: MSXCommonTradeTextfieldWidget(
                height: 36,
                textSize: 12,
                rightTextSize: 12,
                rightText: _coinType.isUBased ? "USDT" : "USD",
                topText:
                    '${context.l10n().futures_callback_amplitude}(${_coinType.isUBased ? "USDT" : "USD"})',
                hintText: context.l10n().futures_callback_amplitude,
                // 回调幅度
                focusNode: _focusNodeTracking!,
                controller: _controllerTracking!,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  // 禁止负号输入
                  FilteringTextInputFormatter.deny('-'),
                  MSXNumberTextInputFormatter(
                      decimalDigits: _symbolM.pricePrecision,
                      decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                      groupSeparator: MSXAppInfoManager().groupSeparator()),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// 选择比例/价距
  void _selectedTrackType(MSXJCFuturesTrackType trackType) {
    final trackTypeList = [
      MSXJCFuturesTrackType.ratio,
      MSXJCFuturesTrackType.distance,
    ];
    final titles = trackTypeList.map((value) {
      return value.title(context);
    }).toList();
    showItemChooseDialog(context,
            list: titles, selectedText: trackType.title(context))
        .then((value) {
      setState(() {
        int index = value["index"];
        final thisTrackType =
            MSXJCFuturesTrackType.fromInt(index) ?? MSXJCFuturesTrackType.ratio;
        if (trackType != thisTrackType) {
          setState(() {
            _stateNotifier.updateTrackType(thisTrackType);
            _amplitudeType = "";
            _setTrackingController("");
          });
        }
      });
    });
  }

  /// 5% 和 10% 按钮的点击事件
  void _trackingPartBtnOnTap({required String type}) {
    if (_amplitudeType == type) {
      setState(() {
        _amplitudeType = "";
        _setTrackingController("");
      });
      return;
    }
    setState(() {
      _amplitudeType = type;
      _setTrackingController(_amplitudeType);
    });
  }

  Widget _trackingPartBtn(
      {required String value,
      bool isSelected = false,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 32,
        height: double.infinity,
        margin: const EdgeInsets.only(left: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().bgInput,
          borderRadius: BorderRadius.circular(4),
          border: null,
        ),
        child: Text(
          value,
          textAlign: TextAlign.center,
          style: context.cvColors().textFirst.s12W500.copyWith(
                color: isSelected
                    ? context.cvColors().main
                    : context.cvColors().textFirst,
              ),
        ),
      ),
    );
  }

  /// 激活价格
  Widget _activatePrice() {
    return MSXJCFuturesActivatePriceView(
      width: widget.width,
      coinType: widget.coinType,
      activatePriceBack: (isSelected) {
        widget.activatePriceBack(isSelected);
      },
    );
  }

  /// 计划委托，选择触发价类型
  _selectedTriggerType() {
    final coinTypeList = [
      MSXJCCoinSelectedPrice.NEW,
      MSXJCCoinSelectedPrice.MARK,
    ];
    final titles = coinTypeList.map((value) {
      return value.title(context);
    }).toList();
    showItemChooseDialog(context,
            title: context.l10n().future_trigger_type,
            list: titles,
            selectedText: _coinSelectedPrice.title(context))
        .then((value) {
      setState(() {
        int index = value["index"];
        MSXJCCoinSelectedPrice type = coinTypeList[index];
        _stateNotifier.updatePriceType(type);
        setState(() {
          _coinSelectedPrice = type;
        });
      });
    });
  }

  /// 更新回调幅度
  void _setTrackingController(String value) {
    if (value.isNotEmpty) {
      value = value.decimal
              .formatString(digits: _symbolM.pricePrecision)
              .removeGroupingSeparator() ??
          "0.1";
    }
    _controllerTracking!.text = value;
    final trackType = ref.watch(futuresStateProvider(type: _coinType)
        .select((value) => value.trackType));
    String callbackVal = value;
    if (trackType == MSXJCFuturesTrackType.ratio) {
      callbackVal =
          (value.decimal / 100.decimal).toDecimal().scaleString(digits: 4);
    }
    ref
        .read(futuresStateProvider(type: widget.coinType).notifier)
        .updateCallbackVal(callbackVal);
  }
}
