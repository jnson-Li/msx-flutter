import 'package:msx/msx_futures/msx_dialog/msx_futures_dialog_data.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';

class MSXJCUpdateOrderModel {
  Decimal price;
  Decimal? triggerProfitPrice;
  Decimal? profitDelegatePrice;
  String? profitDelegateOrderType;
  String? profitDelegateTimeInForce;
  Decimal? triggerStopPrice;
  Decimal? stopDelegatePrice;
  String? stopDelegateOrderType;
  String? stopDelegateTimeInForce;
  String? triggerPriceType;
  String? inputCount;

  MSXJCUpdateOrderModel({
    required this.price,
    required this.triggerProfitPrice,
    required this.profitDelegatePrice,
    required this.profitDelegateOrderType,
    required this.profitDelegateTimeInForce,
    required this.triggerStopPrice,
    required this.stopDelegatePrice,
    required this.stopDelegateOrderType,
    required this.stopDelegateTimeInForce,
    required this.triggerPriceType,
    required this.inputCount,
  });
}

/// 修改订单二次确认 下单确认
Future<void> showUpdateOrderConfirmSheet(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required MSXJCUpdateOrderModel updateOrderModel,
  required MSXFuturesOrderModel orderModel,
  required GestureTapCallback confirmTap,
}) async {
  if (!await ensureFuturesDialogConfig(context, coinType, orderModel.symbol) || !context.mounted) return;
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MSXJCFuturesUpdateOrderConfirmDialog(
          coinType: coinType,
          orderModel: orderModel,
          updateOrderModel: updateOrderModel,
          confirmTap: confirmTap,
        );
      });
}

class MSXJCFuturesUpdateOrderConfirmDialog extends ConsumerStatefulWidget {
  const MSXJCFuturesUpdateOrderConfirmDialog({
    super.key,
    required this.coinType,
    required this.orderModel,
    required this.updateOrderModel,
    this.confirmTap,
  });

  //
  final MSXKlineMarketType coinType;

  //
  final GestureTapCallback? confirmTap;

  //
  final MSXFuturesOrderModel orderModel;

  //
  final MSXJCUpdateOrderModel updateOrderModel;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXJCFuturesUpdateOrderConfirmDialogState();
}

class MSXJCFuturesUpdateOrderConfirmDialogState
    extends ConsumerState<MSXJCFuturesUpdateOrderConfirmDialog> {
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

  //
  bool get _isBuy {
    return widget.orderModel.orderSide == "BUG";
  }

  //
  MSXJCUpdateOrderModel get _updateOrderModel {
    return widget.updateOrderModel;
  }

  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }

  //
  late MSXFuturesSymbolModel _symbolModel;

  //
  late MSXLongShortDirection _direction;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _initData();
  }

  void _initData() {
    final symbolModel = futuresDialogSymbol(ref.read(futuresStateProvider(type: _coinType)), widget.orderModel.symbol);
    setState(() {
      _symbolModel = symbolModel ?? MSXFuturesSymbolModel.fromMap({});
    });

    //
    final direction =
        MSXLongShortDirection.fromSting(widget.orderModel.positionSide) ??
            MSXLongShortDirection.LONG;
    setState(() {
      _direction = direction;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_symbolModel.symbol.isEmpty) {
      return SizedBox(height: 160, child: Center(child: Text(context.l10n().load_error)));
    }
    //
    double marginTop = 8;
    // 订单种类
    final orderType = _orderModel.orderType == "MARKET"
        ? MSXFuturesOrderType.MARKET
        : MSXFuturesOrderType.LIMIT;
    // 数量
    final amountsUnit =
        _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
    final inputCountText = "${_updateOrderModel.inputCount} $amountsUnit";
    //
    // final direction = _isBuy ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    // final lever = _futuresState.getLeverage(direction);
    // final leverType = _futuresState.getLeverType(direction);
    // late String leverTypeText = leverType == MSXLeverageType.ISOLATED ? context.l10n().futures_isolated : context.l10n().full_warehouse;
    final lever = _orderModel.leverage;
    final longshortType = _orderModel.toPostionModel().longShortType;
    final positonM = MSXFuturesDataCenter.getPositionModel(
        coinType: _coinType,
        longshortType: longshortType,
        symbol: _orderModel.symbol);
    String leverTypeText = positonM.isIsolated
        ? context.l10n().futures_isolated
        : context.l10n().full_warehouse;
    leverTypeText = "$leverTypeText ${lever}X";
    final sideValue = _orderModel.getSideValue(context);
    final sideColor = _orderModel.getSideColor(context);
    // 委托价格
    final priceValue = _updateOrderModel.price
        .scaleString(digits: _symbolModel.pricePrecision);
    List<Widget> columnChildren = [
      ///
      MSXJCFuturesSheetTitleWidget(
        coinType: _coinType,
        title: context.l10n().update_order_confirm,
        singleShowName: _symbolModel.singleShowName(context),
        direction: _direction,
        leverTypeText: leverTypeText,
        sideValue: sideValue,
        sideColor: sideColor,
      ),

      /// title: "类型", value: "市价单"
      MSXJCTitleValueRowWidget(
          title: context.l10n().jc_type,
          value: orderType.showText(context),
          marginTop: 15),

      /// title: "委托价格", value: "市价"
      MSXJCTitleValueRowWidget(
          title: context.l10n().jc_order_price,
          value: "$priceValue ${_symbolModel.priceUnit}",
          marginTop: marginTop),

      /// title: "数量", value: "4张"
      MSXJCTitleValueRowWidget(
          title: context.l10n().count,
          value: inputCountText,
          marginTop: marginTop),
    ];

    final stopPL = ref.read(stopPLProvider(
        coinType: _coinType,
        stopPLType: MSXFuturesStopPLSettingsTabType.modifyOrder));
    final priceType = stopPL.priceType.title(context);
    final isBuy = widget.orderModel.orderSide == "BUY";
    const isHighSettings = true;
    final symbolM = _symbolModel;

    final pTriggerSign = isBuy ? "≥" : "≤";
    final lTriggerSign = isBuy ? "≤" : "≥";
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
            marginTop: 15),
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
    // final triggerProfitPrice = _updateOrderModel.triggerProfitPrice ?? 0.decimal;
    // if (triggerProfitPrice > 0.decimal) {
    //   final triggerProfitPriceValue = triggerProfitPrice.scaleString(digits: _symbolModel.pricePrecision);
    //   columnChildren.add(
    //     /// title: "止盈触发价", value: "标价价格>=35,000 USDT"
    //     MSXJCTitleValueRowWidget(
    //         title: context.l10n().futures_tp_trigger,
    //         value: "$triggerProfitPriceValue USDT",
    //         marginTop: 15
    //     ),
    //   );
    // }

    // final triggerStopPrice = _updateOrderModel.triggerStopPrice ?? 0.decimal;
    // if (triggerStopPrice > 0.decimal) {
    //   final triggerStopPriceValue = triggerStopPrice.scaleString(digits: _symbolModel.pricePrecision);
    //   columnChildren.add(
    //     /// title: "止损触发价", value: "标价价格>=35,000 USDT"
    //     MSXJCTitleValueRowWidget(
    //         title: context.l10n().futures_sl_trigger,
    //         value: "$triggerStopPriceValue USDT",
    //         marginTop: marginTop
    //     ),
    //   );
    // }

    // columnChildren.add(
    //   _lineWidget(),
    // );
    columnChildren.add(
      _noPromptWidget(),
    );
    columnChildren.add(
      _bottomButtonWidget(),
    );

    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.only(
          top: 0,
          right: 16,
          left: 16,
          bottom: 16,
        ),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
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
      margin: const EdgeInsets.only(top: 15),
      alignment: Alignment.centerLeft,
      child: MSXCheckboxView(
        value: _isSelected,
        title: context.l10n().futures_reveres_notip,
        // textStyle: context.h5(),
        size: 14,
        onChanged: (value) {
          setState(() {
            _isSelected = !_isSelected;
          });
        },
      ),
    );
  }

  /// 二次确认主按钮：与下单确认统一为 48px 黑白主题胶囊按钮。
  Widget _bottomButtonWidget() {
    return InkWell(
      onTap: () {
        if (widget.confirmTap != null) {
          widget.confirmTap!();
        }

        MSXMMKVUtil.setBool(kJCFuturesModifyOrderDialog, !_isSelected);
      },
      child: Container(
        margin: const EdgeInsets.only(top: 15, bottom: 26),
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
