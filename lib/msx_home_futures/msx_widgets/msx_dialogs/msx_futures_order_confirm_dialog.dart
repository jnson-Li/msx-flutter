import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 下单二次确认 下单确认
void showOrderConfirmSheet(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required bool isBuy,
  required GestureTapCallback confirmTap,
  double feeDiscountPercent = 0,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCFuturesOrderConfirmDialog(
          coinType: coinType,
          isBuy: isBuy,
          confirmTap: confirmTap,
          feeDiscountPercent: feeDiscountPercent,
        );
      });
}

/// 合约下单确认页中的手续费抵扣行。
///
/// 比例由合约页面从手续费抵扣接口读取后传入。
class MSXFuturesOrderConfirmFeeDeduction extends StatelessWidget {
  const MSXFuturesOrderConfirmFeeDeduction({
    super.key,
    this.discountPercent = 0,
    this.initialEnabled = false,
    this.onChanged,
  });

  final double discountPercent;
  final bool initialEnabled;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: MSXTradeFeeDeduction(
        discountPercent: discountPercent,
        symbol: '',
        initialEnabled: initialEnabled,
        onChanged: onChanged,
      ),
    );
  }
}

class MSXJCFuturesOrderConfirmDialog extends ConsumerStatefulWidget {
  const MSXJCFuturesOrderConfirmDialog({
    super.key,
    required this.coinType,
    required this.isBuy,
    this.confirmTap,
    this.feeDiscountPercent = 0,
  });

  final MSXKlineMarketType coinType;
  final bool isBuy;
  final GestureTapCallback? confirmTap;
  final double feeDiscountPercent;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesOrderConfirmDialogState();
  }
}

class MSXJCFuturesOrderConfirmDialogState
    extends ConsumerState<MSXJCFuturesOrderConfirmDialog> {
  ///
  MSXKlineMarketType get _coinType => widget.coinType;

  ///
  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: _coinType));
  }

  // 获取本地缓存
  // final _localDataStore = LocalDataStore();

  /// 复选框是否选择了
  bool _isSelected = false;

  void _updateConfirmIson() {
    // 更新缓存数据
    final state = _futuresState;
    if (state.orderType == MSXFuturesOrderType.LIMIT ||
        state.orderType == MSXFuturesOrderType.POST_ONLY) {


      MSXMMKVUtil.setBool(kFuturesSettingsLimitOrderIsOn,!_isSelected);
    }
    if (state.orderType == MSXFuturesOrderType.MARKET) {


      MSXMMKVUtil.setBool(kFuturesSettingsMarketOrderIsOn,!_isSelected);
    }
    if (state.orderType == MSXFuturesOrderType.TRIGGER) {


      MSXMMKVUtil.setBool(kFuturesSettingsPlanOrderIsOn,!_isSelected);
    }
    if (state.orderType == MSXFuturesOrderType.TRACKING) {


      MSXMMKVUtil.setBool(kFuturesSettingsTrackOrderIsOn,!_isSelected);
    }
  }

  @override
  Widget build(BuildContext context) {
    //
    final stopPL = ref.read(stopPLProvider(
        coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.order));
    // 是否设置了高级止盈止损数据
    final isHighSettings = stopPL.isHighSettings;
    //
    double marginTop = 12;
    // 交易对model
    final symbolM = _futuresState.symbolM;
    // 订单种类
    final orderType = ref.read(futuresStateProvider(type: _coinType)
        .select((value) => value.orderType));
    MSXLongShortDirection longShortType =
        widget.isBuy ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    MSXPositionDirection orderSide =
        ref.read(futuresStateProvider(type: _coinType)).orderSide;
    if (orderSide == MSXPositionDirection.CLOSE) {
      longShortType =
          widget.isBuy ? MSXLongShortDirection.SHORT : MSXLongShortDirection.LONG;
    }
    final inputPrice = _futuresState.priceInputValue.decimal
        .formatString(digits: symbolM.pricePrecision);
    final inputPriceText = "$inputPrice ${symbolM.priceUnit}";
    // 数量
    String inputCount = _futuresState.getFinalOrderCount(longShortType);
    final countUnit = _coinType.amountsUnit(ref: ref);
    final inputCountText = "$inputCount $countUnit";

    /// 预估保证金
    final longCost =
        _futuresState.getMath(MSXLongShortDirection.LONG).openLongMargins();
    final shortCost =
        _futuresState.getMath(MSXLongShortDirection.SHORT).openShortMargins();
    String costText = "--";
    if (widget.isBuy) {
      costText = longCost.formatString(
          digits: symbolM.coinPrecision, mode: MSXRoundingMode.ceil);
      costText = "$costText ${symbolM.coinUnit}";
    } else {
      costText = shortCost.formatString(
          digits: symbolM.coinPrecision, mode: MSXRoundingMode.ceil);
      costText = "$costText ${symbolM.coinUnit}";
    }
    // MSXLongShortDirection direction = widget.isBuy ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    BigInt lever = _futuresState.getLeverage(longShortType);
    MSXLeverageType leverType = _futuresState.getLeverType(longShortType);
    String leverTypeText = leverType == MSXLeverageType.ISOLATED
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    leverTypeText = "$leverTypeText ${lever}X";
    List<Widget> columnChildren = [
      ///
      MSXJCFuturesSheetTitleWidget(
        coinType: _coinType,
        title: context.l10n().jc_order_confirmation,
        singleShowName: _futuresState.symbolM.singleShowName(context),
        direction: longShortType,
        leverTypeText: leverTypeText,
      ),

      // 确认单沿用下单面板的手续费抵扣入口，并保持折扣比例可配置。
      MSXFuturesOrderConfirmFeeDeduction(
        key: const ValueKey('futures-order-confirm-fee-deduction'),
        discountPercent: widget.feeDiscountPercent,
        initialEnabled: ref.watch(msxFeeDeductionProvider(_coinType)),
        onChanged: (enabled) => ref
            .read(msxFeeDeductionProvider(_coinType).notifier)
            .state = enabled,
      ),

      /// title: "类型", value: "市价单"
      MSXJCTitleValueRowWidget(
          title: context.l10n().jc_type,
          value: orderType.showText(context),
          marginTop: marginTop),
    ];
    if (orderType == MSXFuturesOrderType.LIMIT) {
      // 限价单
      columnChildren.add(
        /// title: "委托价格", value: "市价"
        MSXJCTitleValueRowWidget(
            title: context.l10n().jc_order_price,
            value: inputPriceText,
            marginTop: marginTop),
      );
      columnChildren.add(
        /// title: "数量", value: "4张"
        MSXJCTitleValueRowWidget(
            title: context.l10n().count,
            value: inputCountText,
            marginTop: marginTop),
      );
    } else if (orderType == MSXFuturesOrderType.MARKET) {
      // 市价单
      columnChildren.add(
        /// title: "委托价格", value: "市价"
        MSXJCTitleValueRowWidget(
            title: context.l10n().jc_order_price,
            value: context.l10n().market_price,
            marginTop: marginTop),
      );
      columnChildren.add(
        /// title: "数量", value: "4张"
        MSXJCTitleValueRowWidget(
            title: context.l10n().count,
            value: inputCountText,
            marginTop: marginTop),
      );
    } else if (orderType == MSXFuturesOrderType.TRIGGER) {
      /// 计划委托
      final triggerPrice = _futuresState.triggerPriceInputValue.decimal
          .formatString(digits: symbolM.pricePrecision);
      String triggerType = _futuresState.priceType.title(context);
      Decimal price;
      switch (_futuresState.priceType) {
        case MSXJCCoinSelectedPrice.NEW:
          price = _futuresState.latestTradeOrTickerPrice.decimal;
          break;
        case MSXJCCoinSelectedPrice.MARK:
          price = _futuresState.markPriceM.p.decimal;
          break;
        case MSXJCCoinSelectedPrice.INDEX:
          price = _futuresState.indexPriceM.p.decimal;
          break;
      }
      final sign =
          _futuresState.triggerPriceInputValue.decimal >= price ? "≥" : "≤";
      final triggerPriceText =
          "$triggerType$sign$triggerPrice ${symbolM.priceUnit}";
      final entrustPrice = _futuresState.isPlanMarketPrice
          ? context.l10n().market_price
          : inputPriceText;
      // 计划委托
      columnChildren.add(
        /// title: "触发价格", value: "市价"
        MSXJCTitleValueRowWidget(
            title: context.l10n().jc_trigger_price,
            value: triggerPriceText,
            marginTop: marginTop),
      );
      columnChildren.add(
        /// title: "计划委托价", value: "35000 USDT"
        MSXJCTitleValueRowWidget(
            title: context.l10n().jc_trigger_order_price,
            value: entrustPrice,
            marginTop: marginTop),
      );
      columnChildren.add(
        /// title: "数量", value: "4张"
        MSXJCTitleValueRowWidget(
            title: context.l10n().count,
            value: inputCountText,
            marginTop: marginTop),
      );
    } else if (orderType == MSXFuturesOrderType.POST_ONLY) {
      // 只做Maker
      // final entrustPrice = _futuresState.isPlanMarketPrice ? context.l10n().market_price : inputPriceText;
      columnChildren.add(
        /// title: "委托价格", value: "市价"
        MSXJCTitleValueRowWidget(
            title: context.l10n().jc_order_price,
            value: inputPriceText,
            marginTop: marginTop),
      );
      columnChildren.add(
        /// title: "数量", value: "4张"
        MSXJCTitleValueRowWidget(
            title: context.l10n().count,
            value: inputCountText,
            marginTop: marginTop),
      );
    } else if (orderType == MSXFuturesOrderType.TRACKING) {
      // 跟踪委托
      MSXJCFuturesTrackType trackType = _futuresState.trackType;
      String callbackVal = _futuresState.callbackVal;
      String unitText = "%";
      if (trackType == MSXJCFuturesTrackType.distance) {
        unitText = _coinType.isUBased ? "USDT" : "USD";
      } else {
        callbackVal =
            (callbackVal.decimal * 100.decimal).formatString(digits: 1);
      }
      columnChildren.add(
        /// title: "回调幅度", value: "2.0%"
        /// title: "回调幅度", value: "222.1 USDT"
        MSXJCTitleValueRowWidget(
            title: context.l10n().futures_callback_amplitude,
            value: "$callbackVal $unitText",
            marginTop: marginTop),
      );
      columnChildren.add(
        /// title: "数量", value: "4张"
        MSXJCTitleValueRowWidget(
            title: context.l10n().count,
            value: inputCountText,
            marginTop: marginTop),
      );
      if (_futuresState.isSelectedActivatePrice) {
        /// 是否包含激活价格
        columnChildren.add(
          /// title: "激活价格", value: "22222.1 USDT"
          MSXJCTitleValueRowWidget(
              title: context.l10n().futures_activate_price,
              value: "${_futuresState.activationPrice} ${symbolM.priceUnit}",
              marginTop: marginTop),
        );
      }
    }
    if (orderSide == MSXPositionDirection.OPEN) {
      // 只有开仓有预估保证金，平仓没有预估保证金
      columnChildren.add(
        /// title: "预估保证金", value: "0.5800 USDT"
        MSXJCTitleValueRowWidget(
          title: context.l10n().jc_estimated_margin,
          value: costText,
          marginTop: marginTop,
          titleClickCallBack: () {
          showCommonTipsBottomSheetDialog(context,
              title: context.l10n().futures_margin,
              content: context.l10n().futures_open_cost_tips,
              useInverseButtonStyle: true);
          },
        ),
      );
    }
    // 下单预估保证金
    final liqPrice = (longShortType == MSXLongShortDirection.LONG
                ? ref.read(longLiqPriceProvider)
                : ref.read(shortLiqPriceProvider))
            .removeGroupingSeparator() ??
        "";
    if (_futuresState.isShowLiquidatePrice()) {
      final isLineText = liqPrice.contains('--');
      final liqPriceText = "$liqPrice ${symbolM.priceUnit}";
      columnChildren.add(
        MSXJCTitleValueRowWidget(
          title: context.l10n().liquidate_price,
          value: liqPriceText,
          valueStyle: context.cvColors().positive.s14W500,
          marginTop: marginTop,
          titleClickCallBack: () {
            showCommonTipsBottomSheetDialog(
              context,
              title: context.l10n().jc_reminder,
              content: context.l10n().liquidate_price_order_desc,
              useInverseButtonStyle: true,
            );
          },
        ),
      );
      // 预估强平价与标记价的差距 = (预估强平价 - 标记价格) / 标记价格
      final markPrice =
          ref.watch(futuresStateProvider(type: _coinType)).markPriceM.p;
      final diffValue = liqPrice.decimal - markPrice.decimal;
      final diffRate = (diffValue | markPrice.decimal) * 100.decimal;

      final diffValueText = isLineText
          ? '-- ${symbolM.priceUnit}'
          : "${diffValue.formatString(digits: symbolM.pricePrecision)} ${symbolM.priceUnit}";
      final diffRateText =
          isLineText ? '--' : "${diffRate.scaleString(digits: 2)} %";
      columnChildren.addAll([
        MSXJCTitleValueRowWidget(
          title: context.l10n().liquidate_price_minus_mark_price,
          value: diffRateText,
          marginTop: marginTop,
          titleClickCallBack: () {
            showCommonTipsBottomSheetDialog(
              context,
              title: context.l10n().jc_reminder,
              content: context.l10n().liquidate_price_minus_mark_price_desc,
              useInverseButtonStyle: true,
            );
          },
        ),
        MSXJCTitleValueRowWidget(
            title: "",
            value: diffValueText,
            marginTop: 4,
            valueStyle: context.font14().copyWith(
                color: context.cvColors().textThird,
                fontWeight: FontWeight.w400)),
      ]);
    }

    if (_futuresState.isEnabledProfitLoss &&
        [
          MSXFuturesOrderType.LIMIT,
          MSXFuturesOrderType.MARKET,
          MSXFuturesOrderType.TRIGGER,
          MSXFuturesOrderType.POST_ONLY
        ].contains(orderType) &&
        orderSide == MSXPositionDirection.OPEN) {
      final priceType = stopPL.priceType.title(context);
      final pTriggerSign = widget.isBuy ? "≥" : "≤";
      final lTriggerSign = widget.isBuy ? "≤" : "≥";
      final pTriggerPrice =
          isHighSettings ? stopPL.pTriggerPrice : stopPL.pTriggerNormalPrice;
      final lTriggerPrice =
          isHighSettings ? stopPL.lTriggerPrice : stopPL.lTriggerNormalPrice;
      final pTriggerPriceFormat =
          pTriggerPrice.decimal.formatString(digits: symbolM.pricePrecision);
      final lTriggerPriceFormat =
          lTriggerPrice.decimal.formatString(digits: symbolM.pricePrecision);
      // 止盈触发价
      final pTriggerText =
          "$priceType$pTriggerSign$pTriggerPriceFormat ${symbolM.priceUnit}";
      // 止损触发价
      final lTriggerText =
          "$priceType$lTriggerSign$lTriggerPriceFormat ${symbolM.priceUnit}";

      var pDelegatePriceText = context.l10n().market_price;
      if (stopPL.isProfitDelegateMarket == false) {
        final value = stopPL.pDelegatePrice.decimal
            .formatString(digits: symbolM.pricePrecision);
        pDelegatePriceText = "$value ${symbolM.priceUnit}";
      }
      var lDelegatePriceText = context.l10n().market_price;
      if (stopPL.isLossDelegateMarket == false) {
        final value = stopPL.lDelegatePrice.decimal
            .formatString(digits: symbolM.pricePrecision);
        lDelegatePriceText = "$value ${symbolM.priceUnit}";
      }

      if (pTriggerPrice.decimal > 0.decimal) {
        columnChildren.add(
          /// title: "止盈触发价", value: "标价价格>=35,000 USDT"
          MSXJCTitleValueRowWidget(
              title: context.l10n().futures_tp_trigger,
              value: pTriggerText,
              marginTop: marginTop),
        );
        columnChildren.add(
          /// title: "止盈委托价", value: "市价"
          MSXJCTitleValueRowWidget(
              title: context.l10n().futures_tp_order,
              value: pDelegatePriceText,
              marginTop: marginTop),
        );
      }
      if (lTriggerPrice.decimal > 0.decimal) {
        columnChildren.add(
          /// title: "止损触发价", value: "标价价格>=35,000 USDT"
          MSXJCTitleValueRowWidget(
              title: context.l10n().futures_sl_trigger,
              value: lTriggerText,
              marginTop: marginTop),
        );
        columnChildren.add(
          /// title: "止损委托价", value: "市价"
          MSXJCTitleValueRowWidget(
              title: context.l10n().futures_sl_order,
              value: lDelegatePriceText,
              marginTop: marginTop),
        );
      }
    }
    // columnChildren.add(
    //   _lineWidget(),
    // );
    columnChildren.add(
      _noPromptWidget(),
    );
    columnChildren.add(
      _bottomButtonWidget(),
    );

    return SafeArea(
      child: Container(
        padding: EdgeInsets.only(
          top: 0,
          right: 20,
          left: 20,
          bottom: kJCScreenUtil.sheetBottomPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: columnChildren,
        ),
      ),
    );
  }

  ///
  Widget _noPromptWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      alignment: Alignment.centerLeft,
      child: MSXCheckboxView(
        value: _isSelected,
        size: 14,
        title: context.l10n().futures_reveres_notip,
        textStyle: context.cvColors().textSecond.s12W400,
        onChanged: (value) {
          setState(() {
            _isSelected = !_isSelected;
          });
        },
      ),
    );
  }

  /// 底部按钮
  Widget _bottomButtonWidget() {
    return InkWell(
      onTap: () {
        if (widget.confirmTap != null) {
          widget.confirmTap!();
        }
        _updateConfirmIson();
      },
      child: Container(
        margin: const EdgeInsets.only(top: 12, bottom: 0),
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
}
