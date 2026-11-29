import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_scope.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_extension/msx_futures_extension.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_review_dialog.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_position_dialog.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_modify_dialog.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_biz/msx_futures/msx_dialogs/msx_futures_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_history_config_gate.dart';

class MSXJCFuturesCurrentCell extends ConsumerStatefulWidget {
  const MSXJCFuturesCurrentCell({
    super.key,
    required this.coinType,
    required this.orderModel,
    required this.entrustTabType,
    required this.reloadDataBlcok,
    this.symbolChangeOnTap,
    this.repositoryFor,
    // this.modifyOrderOnTap,
    // this.cancelOrderOnTap,
  });

  final MSXKlineMarketType coinType;

  //
  final MSXFuturesOrderModel orderModel;

  //
  final MSXFuturesEntrustTabType entrustTabType;

  // 点击交易对重新选择
  final GestureTapCallback? symbolChangeOnTap;
  final MSXFuturesRepository Function(MSXKlineMarketType)? repositoryFor;

  // 修改订单
  // final GestureTapCallback? modifyOrderOnTap;
  // // 撤单
  // final GestureTapCallback? cancelOrderOnTap;
  // 更新列表
  final GestureTapCallback? reloadDataBlcok;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesCurrentCellState();
  }
}

class MSX_JCFuturesCurrentCellState extends ConsumerState<MSXJCFuturesCurrentCell> {
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  //
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }

  //
  MSXFuturesEntrustTabType get _entrustTabType {
    return widget.entrustTabType;
  }

  //
  MSXFuturesSymbolModel? get _symbolModel {
    final symbol = _orderModel.symbol.toLowerCase();
    final configured = ref.read(futuresStateProvider(type: _coinType)).allSymbolList;
    return configured.firstWhereOrNull((item) => item.symbol.toLowerCase() == symbol) ??
        MSXFuturesMarketDataRepository.instance.symbol(_coinType, _orderModel.symbol);
  }

  //
  int get _maxF {
    return MSXFuturesDataCenter.getCountPrecision(
        coinType: _coinType, symbolM: _symbolModel!);
  }

  //
  Decimal get _zhangOrigQty {
    return _orderModel.origQty.decimal;
  }

  //
  Decimal get _zhangExecutedQty {
    return _orderModel.executedQty.decimal;
  }

  //
  String get _amountsOrigQty {
    return MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType, symbolM: _symbolModel!, zhang: _zhangOrigQty,
        price: _orderModel.quantityDisplayPrice.isEmpty ? null : _orderModel.quantityDisplayPrice,
        leverage: _orderModel.leverage);
  }

  //
  String get _unitText {
    return _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
  }

  // 接口
  final _orderAction = MSXFuturesFollowUpSubmissionGuard();

  MSXFuturesRepository _repositoryFor(MSXKlineMarketType market) =>
      widget.repositoryFor?.call(market) ?? MSXFuturesRepository(type: market);

  MSXKlineMarketType? _marketFor(MSXFuturesOrderModel order) =>
      futuresOrderMarket(order, _coinType,
        (market, symbol) => MSXFuturesDataCenter.findSymbolModel(
            coinType: market, symbol: symbol) != null);

  // 是否追单请求中
  late bool _isFollowUpOrderLoading = false;

  @override
  Widget build(BuildContext context) {
    // 旧订单可能已从配置列表移除；保留撤单入口，不对缺失面值做金额换算。
    if (_symbolModel == null) {
      return MSXFuturesOrderConfigUnavailable(
        symbol: _orderModel.symbol,
        onCancel: _fetchCancelEntrust,
      );
    }
    return Container(
        padding:
        const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16),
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

            if (_entrustTabType == MSXFuturesEntrustTabType.limit) ...[_limitOrPlanOrderCellWidget(false)],
            if (_entrustTabType == MSXFuturesEntrustTabType.stopPL) ...[_stopPLOrderCellWidget()],
            if (_entrustTabType == MSXFuturesEntrustTabType.plan) ...[_limitOrPlanOrderCellWidget(true)],
            if (_entrustTabType == MSXFuturesEntrustTabType.tracking) ...[_trackingOrderCellWidget()],
          ],
        )
    );
  }

  Widget _rowButtons() {
    final amountLeft = _orderModel.executedQty.decimal;
    final amountRight = _orderModel.origQty.decimal;

    Decimal percent = (amountLeft / amountRight).toDecimal(scaleOnInfinitePrecision: 4);

    int max = 30;
    double p = (Decimal.fromInt(max) * percent).toDouble();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 修改订单
        _entrustTabType == MSXFuturesEntrustTabType.stopPL
            ? InkWell(
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxFuturesModify,
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcATop),
                ),
                onTap: () {
                  if (MSXFuturesEntrustTabType.limit == _entrustTabType) {
                    showOrderModifySheet(
                      context,
                      coinType: _coinType,
                      orderModel: _orderModel,
                      reloadDataBlcok: widget.reloadDataBlcok,
                    );
                  } else if (MSXFuturesEntrustTabType.stopPL == _entrustTabType) {
                    _showStopPLDialog(_orderModel);
                  }
                },
              )
            : const SizedBox(),
        _entrustTabType == MSXFuturesEntrustTabType.limit ? Container(
          child: Column(
            children: [
              Text('${percent * Decimal.fromInt(100)}%', style: context.cvColors().textFirst.s10W400,),
              Row(
                children: [
                  Container(
                    width: p,
                    height: 2,
                    color: context.cvColors().main,
                  ),
                  Container(
                    width: max - p,
                    height: 2,
                    color: context.cvColors().borderStrong,
                  ),
                ],
              ),
            ],
          ),
        ) : const SizedBox(),
        // 撤单
        smallButtonWidget(context, title: context.l10n().spot_cancel_order, onTap: () {
          _fetchCancelEntrust();
        }),
      ],
    );
  }

  // 头部
  Widget _cellTopheaderView() {
    String title = widget.orderModel.symbol.toUpperCase().replaceAll("_", "");
        // 永续
    String contractTypeDec = _symbolModel?.contractType.toUpperCase() == "PERPETUAL"
        ? context.l10n().futures_perpetual
        : context.l10n().futures_delivery;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                InkWell(
                  onTap: () {
                    // widget.symbolChangeCallBack(_symbol);
                  },
                  child: Text(
                    title,
                    textAlign: TextAlign.left,
                    style: context.cvColors().textFirst.s14W600,
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(left: 4,),
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    contractTypeDec,
                    textAlign: TextAlign.left,
                    style: context.cvColors().textFirst.s10W500,
                  ),
                ),
                const SizedBox(
                  width: 4,
                ),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                      noDark: true),
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn),
                )
              ],
            ),
            _rowButtons(),
          ],
        ),
        _cellDataFirstRow(),
        const SizedBox(height: 6,),
      ],
    );
  }

  // 第二行
  Widget _cellDataFirstRow() {
    Color textColor = _orderModel.getSideColor(context);
    String typeText = "--";
    String directionText = "--";
    switch (_entrustTabType) {
      case MSXFuturesEntrustTabType.limit:
      case MSXFuturesEntrustTabType.plan:
        typeText = _orderModel.getTypeText(context);
        directionText = _orderModel.getSideText2(context);
        break;
      case MSXFuturesEntrustTabType.stopPL:
        typeText = context.l10n().futures_tp_sl;
        directionText = _orderModel.positionSide == "LONG"
            ? context.l10n().futures_close_long
            : context.l10n().futures_close_short;
        textColor = _orderModel.positionSide == "LONG"
            ? context.cvColors().negative
            : context.cvColors().positive;
        break;
      case MSXFuturesEntrustTabType.tracking:
      // 跟踪委托
        typeText = context.l10n().futures_tracking;
        directionText = _orderModel.getSideValue(context);
        break;
      default:
        break;
    }
    final time = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_orderModel.createdTime));

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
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
          Text(time,
            textAlign: TextAlign.right,
            style: context.cvColors().textSecond.s12W400,),
        ],
      ),
    );
  }

  /// 从合约“当前委托”列表编辑当前选中的止盈止损委托。
  ///
  /// 当前单元格由当前委托页按委托记录渲染；进入止盈止损分类后，行内修改按钮会将该
  /// 委托转换为表单需要的持仓模型，并按 `closeType` 选择部分仓位或全部仓位编辑状态。
  /// 后续打开的是 `showPositionStopPLSettingDialog` 单笔编辑弹窗，不是主持仓行的管理弹窗。
  void _showStopPLDialog(MSXFuturesOrderModel data) {
    MSXFuturesPositionModel positionM = data.toPostionModel();
    MSXLongShortDirection longshortType = data.positionSide == "LONG" ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    final position = MSXFuturesDataCenter.getPositionModel(coinType: _coinType, longshortType: longshortType, symbol: data.symbol);
    positionM.leverage = position.leverage;

    ref.read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.fixed).notifier).state = MSXFuturesStopPLState.init();
    ref.read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.all).notifier).state = MSXFuturesStopPLState.init();
    final isEditAll = data.closeType == "ALL";
    showPositionStopPLSettingDialog(context: context, coinType: _coinType, positionM: positionM, isSelectedAll: isEditAll, isUpdate: true);
  }

  Widget _limitOrPlanOrderCellWidget(isPlan) {
    // 当前币对委托价值与触发参考跟随盘口，成交推送即可触发重算。
    final newestPrice = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_orderModel.symbol)));
    final markPriceMap = ref.watch(
        futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap));
    final markPrice = markPriceMap[_orderModel.symbol]?.p ?? "0";
    final indexPriceMap = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.allIndexPriceMap));
    final indexPrice = indexPriceMap[_orderModel.symbol]?.p ?? "0";
    // 是否为市价
    bool isMarketPrice = _orderModel.entrustType.contains("MARKET");
    String price = isMarketPrice ? newestPrice : _orderModel.price;
    // 数量
    final amountLeft = MSXFuturesDataCenter.zhangDecimalToShowAmounts(
        coinType: _coinType,
        symbolM: _symbolModel!,
        zhang: _zhangExecutedQty,
        price: price, leverage: _orderModel.leverage);
    final leftText = amountLeft
        .quantityFormat(digits: _maxF, mode: MSXRoundingMode.floor);
    final rightText = _amountsOrigQty
        .quantityFormat(digits: _maxF, mode: MSXRoundingMode.floor);
    final countText =
        isPlan ? "$rightText $_unitText" : "$leftText/$rightText $_unitText";
    // 价格
    String priceTypeText;
    Decimal typePrice;
    switch (_orderModel.triggerPriceType) {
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
        : _orderModel.price.decimal
            .formatString(digits: _symbolModel!.pricePrecision);
    final sign = _orderModel.stopPrice.decimal >= typePrice ? "≥" : "≤";
    final stopPrice = _orderModel.stopPrice.decimal
        .formatString(digits: _symbolModel!.pricePrecision);
    // 是否显示止盈止损
    bool isShowStopPL = _orderModel.triggerProfitPrice.decimal > 0.decimal ||
        _orderModel.triggerStopPrice.decimal > 0.decimal;
    bool postOnly = _orderModel.timeInForce == 'GTX';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 委托量
            _leftTitleText('${context.l10n().filled}/${context.l10n().futures_trust_amount}'),
            _leftTitleText(context.l10n().price),
            if (postOnly)
              _leftTitleText(context.l10n().futures_order_type_only),
            if (isPlan) ...[_leftTitleText(context.l10n().futures_touch_type)],
            if (isShowStopPL) ...[_leftTitleText(context.l10n().futures_tp_sl)],
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _rightTitleText(countText),
            // 订单页与交易页一致：点击委托价格或编辑图标均打开同一改单弹窗。
            modifyOrderPrice(
              context: context,
              price: _rightTitleText(priceText),
              visible: [MSXFuturesEntrustTabType.limit].contains(_entrustTabType),
              onTap: () {
                showOrderModifySheet(
                  context,
                  coinType: _coinType,
                  orderModel: _orderModel,
                  reloadDataBlcok: widget.reloadDataBlcok,
                );
              },
            ),
            if (postOnly)
              _rightTitleText(context.l10n().futures_postonly_value),
            if (isPlan) ...[_rightTitleText("$priceTypeText$sign$stopPrice")],
            if (isShowStopPL) ...[
              _rightTitleText(
                context.l10n().futures_see,
                color: context.cvColors().textSuccess,
                onTap: () {
                  showStopPLReviewDialog(
                      context: context,
                      coinType: _coinType,
                      orderM: _orderModel
                  );
                },
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _stopPLOrderCellWidget() {
    var amountsText = _amountsOrigQty.quantityFormat(digits: _maxF);
    if (_orderModel.closeType == "ALL") {
      amountsText = context.l10n().futures_all_position;
    } else {
      amountsText = "$amountsText $_unitText";
    }
    String priceTypeText = "";
    if (_orderModel.triggerPriceType == "LATEST_PRICE") {
      priceTypeText = context.l10n().jc_latest;
    } else if (_orderModel.triggerPriceType == "MARK_PRICE") {
      priceTypeText = context.l10n().jc_mark;
    } else if (_orderModel.triggerPriceType == "INDEX_PRICE") {
      priceTypeText = context.l10n().jc_index;
    }
    final triggerProfit = _orderModel.triggerProfitPrice.decimal
        .formatString(digits: _symbolModel!.pricePrecision);
    final triggerLoss = _orderModel.triggerStopPrice.decimal
        .formatString(digits: _symbolModel!.pricePrecision);
    final profitDelegate = _orderModel.profitDelegateOrderType == "MARKET"
        ? context.l10n().market_price
        : _orderModel.profitDelegatePrice;
    final lossDelegate = _orderModel.stopDelegateOrderType == "MARKET"
        ? context.l10n().market_price
        : _orderModel.stopDelegatePrice;

    // 委托量
    var titleChildren = [_leftTitleText(context.l10n().futures_trust_amount)];
    var valueChildren = [_rightTitleText(amountsText)];
    if (_orderModel.triggerProfitPrice.decimal > 0.decimal) {
      titleChildren.addAll([
        _leftTitleText(context.l10n().futures_profit_trigger_price),
        _leftTitleText(context.l10n().futures_stop_profit_entrust_price),
      ]);
      final sign = _orderModel.positionSide == "LONG" ? "≥" : "≤";
      valueChildren.addAll([
        _rightTitleText("$priceTypeText$sign$triggerProfit"),
        _rightTitleText("$profitDelegate"),
      ]);
    }
    if (_orderModel.triggerStopPrice.decimal > 0.decimal) {
      titleChildren.addAll([
        _leftTitleText(context.l10n().futures_stop_trigger_price),
        _leftTitleText(context.l10n().futures_sl_order),
      ]);
      final sign = _orderModel.positionSide == "LONG" ? "≤" : "≥";
      valueChildren.addAll([
        _rightTitleText("$priceTypeText$sign$triggerLoss"),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: valueChildren,
            ),
          ],
        ));
  }

  /// 跟踪委托
  Widget _trackingOrderCellWidget() {
    var amountsText = _amountsOrigQty.quantityFormat(digits: _maxF);
    if (_orderModel.closeType == "ALL") {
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
    if (_orderModel.callback == MSXJCFuturesTrackType.ratio.callbackType) {
      // 比例
      callbackUnitText = "%";
      callbackVal = (_orderModel.callbackVal.decimal * 100.decimal)
          .formatString(digits: 1);
    } else {
      // 价距
      callbackUnitText = _coinType.isUBased ? "USDT" : "USD";
      callbackVal = _orderModel.callbackVal.decimal.formatString(digits: 1);
    }
    valueChildren.addAll([
      _rightTitleText("$callbackVal $callbackUnitText"),
    ]);
    // 触发价格 22,500.00
    titleChildren.addAll([
      _leftTitleText(context.l10n().jc_trigger_price),
    ]);
    Decimal stopPrice = _orderModel.stopPrice.decimal;
    String stopPriceStr =
        stopPrice.formatString(digits: _symbolModel!.pricePrecision);
    if (stopPrice == 0.decimal) {
      stopPriceStr = "--";
    }
    valueChildren.addAll([
      _rightTitleText(stopPriceStr),
    ]);
    // 激活价格
    titleChildren.addAll([
      _leftTitleText(context.l10n().futures_activate_price),
    ]);
    String activatePrice = _orderModel.activatePrice(context);
    valueChildren.addAll([
      _rightTitleText(activatePrice),
    ]);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: titleChildren,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: valueChildren,
        ),
      ],
    );
  }

  ///
  Widget _leftTitleText(title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        title,
        textAlign: TextAlign.left,
        style: context.cvColors().textThird.s14W400,
      ),
    );
  }

  Widget _rightTitleText(title, {Color? color, GestureTapCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, left: 15),
        child: Text(
          title,
          textAlign: TextAlign.end,
          style: (color ?? context.cvColors().textFirst).s14W400,
        ),
      ),
    );
  }

  Future<void> _fetchCancelEntrust() => _orderAction.runAction(() async {
    final account = MSXFuturesAccountRepository.currentAccount();
    final order = _orderModel;
    final market = _marketFor(order);
    final kind = _entrustTabType;
    if (account == null || market == null) return;
    final id = futuresOrderId(order, kind);
    if (id.trim().isEmpty || id == '0') {
      XCMToast.warning(context.l10n().futures_order_write_target_changed);
      return;
    }

    final api = _repositoryFor(market);
    MSXLoading.show();
    try {
      switch (kind) {
        case MSXFuturesEntrustTabType.limit:
          await api.cancelEntrust(id: id, type: 'ORDER');
          break;
        case MSXFuturesEntrustTabType.plan:
          await api.cancelEntrust(id: id, type: 'ENTRUST');
          break;
        case MSXFuturesEntrustTabType.stopPL:
          await api.cancelStopPL(profitId: id);
          break;
        case MSXFuturesEntrustTabType.tracking:
          await api.cancelTrack(trackId: id);
          break;
        default:
          return;
      }
    } catch (error) {
      logger.w('合约当前委托单笔撤销失败：${kind.name} ${error.runtimeType}');
      return;
    } finally {
      MSXLoading.dismiss();
    }
    if (!mounted || account != MSXFuturesAccountRepository.currentAccount()) return;
    XCMToast.success(context.l10n().spot_order_canceled);
    _refreshOrdersAfterWrite();
  });

  void _refreshOrdersAfterWrite() {
    ref.invalidate(refreshPositionDataProvoider);
    ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    widget.reloadDataBlcok?.call();
  }

  // 追单按钮的点击事件
  void _trackingOrders(MSXFuturesOrderModel orderM) {
    showTrackingOrdersDialog(
        context: context,
        positiveOnPressed: (){
          _fetchFollowUpOrder(model: orderM);
        }
    );
  }

  // 追单
  void _fetchFollowUpOrder({
    required MSXFuturesOrderModel model,
  }) {
    if (_isFollowUpOrderLoading == true) {
      return;
    }
    final symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: _coinType, symbol: model.symbol);
    if (!MSXFuturesOrderQuantity.isValid(model.origQty.decimal,
        minQty: symbolM.minQty.decimal)) {
      XCMToast.error(
          MSXFuturesQuantityText.error(context, symbolM, model.origQty.decimal));
      return;
    }
    // late Decimal price = model.price.decimal;
    // final longshortType = model.positionSide == "LONG" ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    // if (longshortType == MSXLongShortDirection.LONG) {
    //   price = ref.read(sellFirstPriceProvider(_coinType)).decimal;
    // } else {
    //   price = ref.read(buyFirstPriceProvider(_coinType)).decimal;
    // }
    MSXLoading.show();
    _isFollowUpOrderLoading = true;
    _repositoryFor(_coinType).followUpOrder(
      orderId: model.id,
      origQty: model.origQty.decimal,
      // price: price,
      // 止盈
      triggerProfitPrice: model.triggerProfitPrice.decimal,
      profitDelegatePrice: model.profitDelegatePrice.decimal,
      profitDelegateOrderType: model.profitDelegateOrderType,
      profitDelegateTimeInForce: model.profitDelegateTimeInForce,
      // 止损
      triggerStopPrice: model.triggerStopPrice.decimal,
      stopDelegatePrice: model.stopDelegatePrice.decimal,
      stopDelegateOrderType: model.stopDelegateOrderType,
      stopDelegateTimeInForce: model.stopDelegateTimeInForce,
      //
      triggerPriceType: model.triggerPriceType,
    ).then((value) {
      MSXLoading.dismiss();
      ref.invalidate(refreshPositionDataProvoider);
      ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
      XCMToast.success(context.l10n().jc_operation_successful);
      // 下单成功
      eventBus.fire(const MSXJCFuturesOrderNotification(isSuccess: true));
      //
      _isFollowUpOrderLoading = false;
    }).onError((error, stackTrace){
      XCMToast.error(context.l10n().failed);
      _isFollowUpOrderLoading = false;
      MSXLoading.dismiss();
    });
  }

}

class MSXJCFuturesHistoryCurrentCellShimmer extends StatelessWidget {
  const MSXJCFuturesHistoryCurrentCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final borderSide = BorderSide(
      width: 1,
      color: context.cvColors().inputBackground,
      style: BorderStyle.solid,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: borderSide,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 102, height: 15, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Row(
                children: [
                  Container(
                          width: 108,
                          height: 11,
                          color: context.cvColors().white)
                      .intoShimmer(context),
                  const SizedBox(
                    width: 4.5,
                  ),
                  Image.asset(
                      context.asset(MsximageAsset.assetWebpMsxIconsWalletIconNext),
                      width: 5,
                      height: 8),
                ],
              )
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 59, height: 13, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(width: 60, height: 20, color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(
                      width: 26 + 5 + 50 + 3 + 26,
                      height: 13,
                      color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              Container(width: 24, height: 12, color: context.cvColors().white)
                  .intoShimmer(context),
              const Expanded(child: SizedBox()),
              Container(
                      width: 60 + 5.5 + 41,
                      height: 13,
                      color: context.cvColors().white)
                  .intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
