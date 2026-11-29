import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_write_guard.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_dialog_data.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:dartx/dartx_io.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_order_input_validation.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';

import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_dialogs/msx_futures_update_order_dialog.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_type_dialog.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_ui_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_title_value_row_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

enum MSXJCInputType {
  price, // 价格
  count, // 数量
  tpTrigger, // 止盈触发价
  tpIncrease, // 止盈涨幅
  tpOrder, // 止盈委托价
  slTrigger, // 止损触发价
  slDecline, // 止损跌幅
  slOrder, // 止损委托价
}

/// 合约修改订单
void showOrderModifySheet(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  // required GestureTapCallback confirmTap,
  required MSXFuturesOrderModel orderModel,
  // 更新列表
  GestureTapCallback? reloadDataBlcok,
  bool Function()? isCurrentOrder,
  MSXFuturesRepository Function(MSXKlineMarketType)? repositoryFor,
}) {
  final writeTarget = FuturesOrderWriteTarget(market: coinType, order: orderModel);
  // 初始化改单止盈止损数据
  final notifier = kGlobalRef.read(
      stopPLProvider(coinType: coinType, stopPLType: MSXFuturesStopPLSettingsTabType.modifyOrder)
          .notifier);
  var s = MSXFuturesStopPLState.initPositionM(orderModel.toPostionModel());
  notifier.update((state) => s);
  MSXUserBehaviorTracker().trackPageView('合约修改订单弹出框', isDialog: true, extraData: {
    "symbol": orderModel.symbol,
    'orderId': orderModel.id,
    'profitId': orderModel.profitId,
    'trackId': orderModel.trackId
  });
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: true,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXJCFuturesOrderModifyDialog(
          coinType: coinType,
          orderModel: orderModel,
          reloadDataBlcok: reloadDataBlcok,
          writeTarget: writeTarget,
          isCurrentOrder: isCurrentOrder,
          repositoryFor: repositoryFor,
        );
      });
}

class MSXJCFuturesOrderModifyDialog extends ConsumerStatefulWidget {
  const MSXJCFuturesOrderModifyDialog({
    super.key,
    required this.coinType,
    required this.orderModel,
    required this.reloadDataBlcok,
    this.marketDataRepository,
    this.orderRepository,
    this.selectedPriceLoader,
    this.writeTarget,
    this.isCurrentOrder,
    this.repositoryFor,
  });

  // 币种类型
  final MSXKlineMarketType coinType;

  // 订单模型
  final MSXFuturesOrderModel orderModel;

  //
  final GestureTapCallback? reloadDataBlcok;

  // 配置和偏好允许注入，以便在无 HTTP、WS 或原生存储的环境中验证完整弹窗。
  final MSXFuturesMarketDataRepository? marketDataRepository;
  final MSXFuturesRepository? orderRepository;
  final int? Function()? selectedPriceLoader;
  final FuturesOrderWriteTarget? writeTarget;
  final bool Function()? isCurrentOrder;
  final MSXFuturesRepository Function(MSXKlineMarketType)? repositoryFor;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXJCFuturesOrderModifyDialogState();
}

class MSXJCFuturesOrderModifyDialogState extends ConsumerState<MSXJCFuturesOrderModifyDialog> {
  //
  MSXKlineMarketType get _coinType => widget.coinType;

  //
  MSXFuturesState get _futuresState {
    return ref.read(futuresStateProvider(type: _coinType));
  }

  late final FuturesOrderWriteTarget _writeTarget;

  MSXFuturesRepository _repositoryFor(MSXKlineMarketType market) {
    final repository = widget.orderRepository;
    if (repository?.type == market) return repository!;
    return widget.repositoryFor?.call(market) ?? MSXFuturesRepository(type: market);
  }

  bool _isCurrentOrder() =>
      mounted && _writeTarget.isCurrentAccount && (widget.isCurrentOrder?.call() ?? true);

  //
  MSXFuturesOrderModel get _orderModel {
    return widget.orderModel;
  }

  MSXFuturesStopPLState get _stopPLState {
    return ref.read(
        stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.modifyOrder));
  }

  int get _countPrecision {
    final unit = ref.read(futuresStateProvider(type: _coinType)).unitType;
    if (unit == MSXUnitType.cont) return 0;
    if (unit == MSXUnitType.amount) {
      // 面值、最小步长及原始委托数量共同决定回填精度，避免小数张换币后被截成零。
      final face = _symbolModel.contractSizeString.decimal;
      final stepDigits = (face * _symbolModel.minQty.decimal).scale;
      final orderDigits = (face * _orderModel.origQty.decimal).scale;
      final precision = stepDigits > face.scale ? stepDigits : face.scale;
      return orderDigits > precision ? orderDigits : precision;
    }
    return MSXFuturesDataCenter.getCountPrecision(coinType: _coinType, symbolM: _symbolModel);
  }

  // 缓存
  // final _localDataStore = LocalDataStore();

  //
  late MSXFuturesSymbolModel _symbolModel;
  bool _configReady = false;
  bool _configFailed = false;
  bool _isInitializing = true;

  // 价格
  final _priceController = TextEditingController();
  final _priceFocusNode = FocusNode();

  // 数量
  final _countController = TextEditingController();
  final _countFocusNode = FocusNode();

  late MSXLongShortDirection _direction;

  // 预估保证金
  // late Decimal _costValue = 0.decimal;
  //
  late int _pricePrecision = 0;

  // 最新价格
  Decimal _newestPrice = 0.decimal;

  // 标记价格
  Decimal _markPrice = 0.decimal;

  // 指数价格
  Decimal _indexPrice = 0.decimal;

  // 价格类型
  late MSXJCCoinSelectedPrice _priceType = MSXJCCoinSelectedPrice.NEW;

  // 数量
  late Decimal _zhangOrigQty = 0.decimal;
  Decimal _quantityPrice = Decimal.zero;
  bool _quantityEdited = false;

  // 按钮是否可以点击
  late bool _isEnable = false;
  bool _stopPLReady = true;

  // 是否更新订单正在加载中
  late bool _isUpdateLoading = false;

  // 滚动控制，键盘弹出时滚动到底避免遮挡
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _writeTarget = widget.writeTarget ??
        FuturesOrderWriteTarget(market: _coinType, order: _orderModel);
    _initLocalDataStore();
    _initData();
    _initListener();
  }

  @override
  void dispose() {
    _priceController.dispose();
    _priceFocusNode.dispose();
    _countFocusNode.dispose();
    _countController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initLocalDataStore() {

    final value = widget.selectedPriceLoader != null
        ? widget.selectedPriceLoader!()
        : MSXMMKVUtil.getInt(kJCCoinSelectedPrice);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted){
        setState(() {
          _priceType = MSXJCCoinSelectedPrice.fromInt(value) ?? MSXJCCoinSelectedPrice.NEW;
        });
      }
    });
  }

  Future<void> _initData() async {
    _isInitializing = true;
    if (!await ensureFuturesDialogConfig(context, _coinType, _orderModel.symbol,
        repository: widget.marketDataRepository)) {
      if (mounted) setState(() => _configFailed = true);
      return;
    }
    if (!mounted) return;
    // 与交易页、确认页共享同市场配置，不能用空模型继续回填交易数量。
    _symbolModel = futuresDialogSymbol(_futuresState, _orderModel.symbol,
        repository: widget.marketDataRepository)!;
    final symbolModel = _symbolModel;
    //
    final direction =
        MSXLongShortDirection.fromSting(widget.orderModel.positionSide) ?? MSXLongShortDirection.LONG;
    //
    // final positionModel = _getPosition(direction);
    //
    Decimal price = widget.orderModel.price.decimal;
    // 数量
    Decimal origQty = widget.orderModel.origQty.decimal;
    // 触发价格类型
    MSXJCCoinSelectedPrice priceType =
        MSXJCCoinSelectedPrice.fromType(widget.orderModel.triggerPriceType) ?? MSXJCCoinSelectedPrice.NEW;
    // 价格
    String priceText = "";
    if (price > 0.decimal) {
      priceText = price.scaleString(digits: symbolModel.pricePrecision);
    }
    // 后台 origQty 回填改单数量框：张单位保留接口原值；币/价值单位按面值、价格换算，
    // 是本项目“后台下发并计算后回填输入框”的数量字段之一。
    final showAmounts = futuresDialogQuantity(
        symbol: _symbolModel,
        unit: _futuresState.unitType,
        contracts: origQty.toString(), price: _orderModel.price,
        leverage: _orderModel.leverage, digits: _countPrecision);
    //
    setState(() {
      // _positionModel = positionModel;
      _pricePrecision = _symbolModel.pricePrecision;
      _direction = direction;
      _priceType = priceType;
      _zhangOrigQty = origQty;
      _countController.text = showAmounts;
      _configReady = true;
      _configFailed = false;
      _priceController.text = priceText;
      _quantityPrice = priceText.decimal;
    });
    _isInitializing = false;
    // 价格和数量变化了
    // 更新最大可开数量和预估保证金
    // _updateMaxAmountsAndCostValue();

    // 回填指引止损的数据
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initTpSlTrigger();
    });
  }

  void _initListener() {
    _priceController.addListener(() {
      _inputValueChanged(inputType: MSXJCInputType.price, text: _priceController.text);
    });
    _priceFocusNode.addListener(() {
      if (_priceFocusNode.hasFocus == false) {
        if (_priceController.text.isEmpty) {
          _priceController.text = "";
        } else {
          final priceText = _priceController.text;
          _priceController.text = priceText.decimal.scaleString(digits: _pricePrecision);
        }
      }
    });
  }

  void _initBuildData() {
    // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
    final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => v.latestTradeOrTickerPriceFor(_symbolModel.symbol)));
    // 标记价格
    final markPriceM = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => futuresDialogPrice(v.allMarkPriceMap, _symbolModel.symbol)));
    // 指数价格
    final indexPriceM = ref.watch(futuresStateProvider(type: _coinType)
        .select((v) => futuresDialogPrice(v.allIndexPriceMap, _symbolModel.symbol)));

    _newestPrice = latestPrice.decimal;
    _markPrice = markPriceM?.p.decimal ?? 0.decimal;
    _indexPrice = indexPriceM?.p.decimal ?? 0.decimal;
    // if (widget.orderModel.isOpenSide == false &&
    //     _expectedPl.isNullOrEmpty) {
    //   _updateFloatMargins();
    // }
    _refreshConfirmButtonState();
  }

  void _initTpSlTrigger() {
    ref.read(modifyOrderPriceProvider.notifier).update((state) => _priceController.text.decimal);
    ref.read(modifyOrderZhangProvider.notifier).update((state) => _zhangOrigQty);
  }

  @override
  Widget build(BuildContext context) {
    if (!_configReady) {
      return SizedBox(height: 160, child: Center(child: _configFailed
          ? TextButton(onPressed: () { setState(() => _configFailed = false); _initData(); },
              child: Text(context.l10n().load_error))
          : const MSXLogoLoadingIndicator()));
    }
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.unitType),
        (previous, next) {
      // 单位切换只重建显示值，保留此次改单已确定的张数。
      _countController.text = futuresDialogQuantity(
        symbol: _symbolModel,
        unit: next,
        contracts: _zhangOrigQty.toString(),
        price: _quantityPrice.toString(),
        leverage: _orderModel.leverage,
        digits: _countPrecision,
      );
      _refreshConfirmButtonState();
    });
    _initBuildData();
    // _addBuildListen();
    final newKeyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final lever = _orderModel.leverage;
    final longshortType = _orderModel.toPostionModel().longShortType;
    final positonM = MSXFuturesDataCenter.getPositionModel(
        coinType: _coinType, longshortType: longshortType, symbol: _orderModel.symbol);
    String leverTypeText =
        positonM.isIsolated ? context.l10n().futures_isolated : context.l10n().full_warehouse;
    leverTypeText = "$leverTypeText ${lever}X";
    // 最新价格
    String newestPrice = futuresDialogPriceText(_newestPrice.toString(), _pricePrecision);
    newestPrice = "$newestPrice ${_symbolModel.priceUnit}";
    // 标记价格
    String markPrice = futuresDialogPriceText(_markPrice.toString(), _symbolModel.pricePrecision);
    markPrice = "$markPrice ${_symbolModel.priceUnit}";
    // 最大数量和持仓数量的单位
    final amountsUnit = _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
    // final maxAmountsText = _amountsOrigQty == "--" ? "--" : _amountsOrigQty.decimal.formatString(digits: _countPrecision);
    final sideValue = _orderModel.getSideValue(context);
    final sideColor = _orderModel.getSideColor(context);
    final invalidPrice = msxHasInvalidOrderInput(_priceController.text);
    final invalidCount = msxHasInvalidOrderInput(_countController.text);
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: SafeArea(
        maintainBottomViewPadding: true,
        child: Container(
          padding: EdgeInsets.only(
            top: 0,
            right: 16,
            left: 16,
            bottom: kJCScreenUtil.sheetBottomPadding + MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            controller: _scrollController,
            // keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              bottom: MSXJCScreenUtil.getKeyboardH(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 修改订单
                MSXJCFuturesSheetTitleWidget(
                  coinType: _coinType,
                  title: context.l10n().modify_order,
                  singleShowName: _symbolModel.singleShowName(context),
                  direction: _direction,
                  leverTypeText: leverTypeText,
                  sideValue: sideValue,
                  sideColor: sideColor,
                ),
                // title: "最新价格", value: "1200.00 USDT"
                MSXJCTitleValueRowWidget(
                    title: context.l10n().jc_last_price, value: newestPrice, marginTop: 14),
                // title: "标记价格", value: "1200.00 USDT"
                MSXJCTitleValueRowWidget(
                    title: context.l10n().flutter_futures_mark_price,
                    value: markPrice,
                    marginTop: 14),
                // 价格输入框
                const SizedBox(
                  height: 14,
                ),
                MSXCommonTradeTextfieldWidget(
                  hintText: context.l10n().price,
                  topText: '${context.l10n().price}(USDT)',
                  focusNode: _priceFocusNode,
                  controller: _priceController,
                  // onChanged: (text) {
                  //
                  // },
                ),
                // 两类合约与现货一致，在对应输入框下方实时提示，保留输入便于修正。
                if (invalidPrice) _inputError(
                  context.l10n().spot_modify_order_price_must_be_positive,
                  const ValueKey('modify-order-price-error')),
                const SizedBox(
                  height: 14,
                ),
                // 数量
                MSXCommonTradeTextfieldWidget(
                  hintText: context.l10n().wallet_fiat_deposit_amount,
                  topText: '${context.l10n().wallet_fiat_deposit_amount}($amountsUnit)',
                  // rightButtonTitle: context.l10n().all,
                  focusNode: _countFocusNode,
                  controller: _countController,
                  onChanged: (text) {
                    _quantityEdited = true;
                    _inputValueChanged(inputType: MSXJCInputType.count, text: text);
                  },
                  inputFormatters: [MSXFuturesQuantityFormatter(
                    digits: _countPrecision,
                    onRejected: () => XCMToast.error(context.l10n().futures_quantity_precision_error.format(['$_countPrecision'])),
                  )],
                ),
                if (invalidCount) _inputError(
                  context.l10n().spot_modify_order_quantity_must_be_positive,
                  const ValueKey('modify-order-quantity-error')),
                const SizedBox(height: 20),
                widget.orderModel.isOpenSide
                    ? Padding(
                        padding: const EdgeInsetsGeometry.only(bottom: 14),
                        child: MSXFuturesStopPLSettingsFormWidget(
                          coinType: _coinType,
                          tabType: MSXFuturesStopPLSettingsTabType.modifyOrder,
                          isUpdate: true,
                          positionM: widget.orderModel.toPostionModel(),
                          isEnableConfirmBlock: (value) {
                            if (_stopPLReady == value) return;
                            _stopPLReady = value;
                            // 子表单可能在初始化中回报状态，帧后更新按钮并在提交时同步校验。
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) _refreshConfirmButtonState();
                            });
                          },
                        ),
                      )
                    : const SizedBox.shrink(),
                _bottomButtonWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget get _customRightBtn {
    final typeUnit = ref.read(stopPLTypeProvider).getTypeUnit(_symbolModel.coinUnit);
    return Container(
      height: 16,
      padding: const EdgeInsets.only(left: 6),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            width: 1,
            color: context.cvColors().textIconCommonQuaternary,
          ),
        ),
      ),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 36),
            child: FittedBox(
              child: Text(typeUnit,
                  style: orderInputRightStyle(context),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ),
          ),
          const SizedBox(width: 3),
          Image.asset(
            MsximageAsset.assetWebpMsxIconsFuturesInfoArrowDropDown,
            color: context.cvColors().textDisable,
            width: 8,
            height: 4,
          ),
        ],
      ),
    );
  }

  /// 当前字段的实时校验提示。
  Widget _inputError(String message, Key key) => Padding(
    key: key,
    padding: const EdgeInsets.only(top: 6),
    child: Text(message,
      style: context.h4().copyWith(color: context.cvColors().negative)),
  );

  /// 底部按钮
  Widget _bottomButtonWidget() {
    return MSXCommonButton(
      context.l10n().confirm,
      btnStyle: MSXCommonButtonStyle.black,
      height: 48,
      borderRadius: 24,
      enable: _isEnable,
      onTap: () {
        if (_isEnable) {
          _updateOrder();
        }
      },
    );
  }

  void _inputValueChanged({required MSXJCInputType inputType, required String text}) {
    if (_isInitializing || !_configReady) return;
    final unit = _futuresState.unitType;
    final price = _priceController.text.decimal;
    final usesPrice =
        unit == MSXUnitType.nominalValue || unit == MSXUnitType.costValue;
    final priceChanged = price != _quantityPrice;
    _quantityPrice = price;
    if (inputType == MSXJCInputType.price && priceChanged) {
      ref.read(modifyOrderPriceProvider.notifier).state = price;
    }
    if (inputType == MSXJCInputType.count || (usesPrice && priceChanged)) {
      // 委托数量未编辑且价格回到原值时，保留接口原始张数。
      if (!_quantityEdited && price == _orderModel.price.decimal) {
        _zhangOrigQty = _orderModel.origQty.decimal;
      } else {
        final raw = MSXUnitConverter.getDecimalZhang(
          unitType: unit,
          sideType: _direction,
          isUBased: _symbolModel.isUBased,
          par: _symbolModel.tradeContractSize,
          amounts: _countController.text,
          inputPrice: price.toString(),
          newestPrice: price.toString(),
          leverage: BigInt.from(_orderModel.leverage),
        );
        _zhangOrigQty = usesPrice
            ? MSXFuturesOrderQuantity.floor(raw,
                minQty: _symbolModel.tradeMinQty.decimal)
            : raw;
      }
      ref.read(modifyOrderZhangProvider.notifier).state = _zhangOrigQty;
    }

    // 刷新确认按钮状态
    _refreshConfirmButtonState();
  }

  // 刷新确认按钮状态
  void _refreshConfirmButtonState() {
    // 输入时禁用无效改单；不等到提交时才用价格步长或名义价值 Toast 兜底。
    final isEnable = !msxHasInvalidOrderInput(_priceController.text) &&
        !msxHasInvalidOrderInput(_countController.text) &&
        (!widget.orderModel.isOpenSide || _stopPLReady);
    setState(() {
      _isEnable = isEnable;
    });
  }

  List<TextInputFormatter>? _inputFormatters({required int digits}) {
    const regexPart = r'^-?\d*[\.\,]?\d{0,';
    final digitsPart = "$digits}";
    final regexString = "$regexPart$digitsPart";
    return [
      FilteringTextInputFormatter.allow(RegExp(regexString)),
    ];
  }

  bool _isManualPriceOnTick(String value) {
    if (value.isNullOrEmpty) return true;
    final isValid = MSXFuturesPriceRule.isValid(
      price: (value.removeGroupingSeparator() ?? '').decimal,
      tickSize: _symbolModel.minStepPrice.decimal,
      precision: _symbolModel.pricePrecision,
    );
    if (!isValid) {
      XCMToast.error(
        context.l10n().jc_price_tick_invalid.format([
          _symbolModel.minStepPrice.toString(),
        ]),
      );
    }
    return isValid;
  }

  // 名义价值数量校验
  bool _isNominalValid() {
    final String priceText = _priceController.text;
    final Decimal price = priceText.decimal;
    if (priceText.isEmpty || price == 0.decimal) {
      // 请输入价格
      XCMToast.warning(context.l10n().jc_enter_price);
      return false;
    }
    final String countText = _countController.text;
    final Decimal inputCount = countText.decimal;
    if (countText.isEmpty || inputCount == 0.decimal) {
      // 请输入数量
      XCMToast.warning(context.l10n().jc_enter_count);
      return false;
    }
    final countUnit = _coinType.amountsUnit(ref: ref, symbolModel: _symbolModel);
    // 以精确名义价值算出最低整张门槛，避免显示精度参与交易校验。
    final nominalValue = _symbolModel.tradeMinNotional.decimal;
    if (nominalValue <= Decimal.zero) return true;
    final par = _symbolModel.tradeContractSize.decimal;
    if (par <= Decimal.zero) return false;
    final ratio = _symbolModel.isUBased
        ? nominalValue / (price * par)
        : (nominalValue * price) / par;
    final minZhang = ratio.ceil();
    final minCount = MSXUnitConverter.getShowAmounts(
        unitType: _futuresState.unitType,
        isUBased: _symbolModel.isUBased,
        zhang: minZhang,
        par: _symbolModel.tradeContractSize,
        price: priceText,
        lever: _orderModel.leverage);
    // 最大名义价值校验
    // final max =_futuresState.getValidAmounts(
    //     longshortType: longshortType,
    //     nominalValue: _symbolModel.maxNotional.decimal,
    //     zhangMode: MSXRoundingMode.floor
    // );
    // 是否大于最大名义价值数量 - 数量不能高于
    // if (_zhangOrigQty > max.decimal) {
    //   var text = context.l10n().jc_count_cannot_be_greater_than.format([max, countUnit]);
    //   XCMToast.error(text);
    //   return false;
    // }
    // 是否低于最小名义价值数量 - 数量不能低于
    if (_zhangOrigQty < Decimal.fromBigInt(minZhang)) {
      var text = context.l10n().toast_num_min_error.format([minCount, countUnit]);
      XCMToast.error(text);
      return false;
    }
    // 是否大于最大可开数量
    // if (_zhangOrigQty > _maxZhang) {
    //   var text = context.l10n().jc_count_cannot_be_greater_than.format(["$_maxZhang", countUnit]);
    //   XCMToast.error(text);
    //   return false;
    // }

    return true;
  }

  // 修改订单接口
  void _updateOrder() {
    if (widget.orderModel.isOpenSide && !_stopPLReady) return;
    // 二次校验当前文本，防止输入改变后沿用旧按钮状态进入确认或请求链路。
    if (msxHasInvalidOrderInput(_priceController.text) ||
        msxHasInvalidOrderInput(_countController.text)) {
      return;
    }
    if (!_isManualPriceOnTick(_priceController.text) ||
        !_isManualPriceOnTick(_stopPLState.pTriggerPrice) ||
        !_isManualPriceOnTick(_stopPLState.lTriggerPrice) ||
        (!_stopPLState.isProfitDelegateMarket &&
            !_isManualPriceOnTick(_stopPLState.pDelegatePrice)) ||
        (!_stopPLState.isLossDelegateMarket &&
            !_isManualPriceOnTick(_stopPLState.lDelegatePrice))) {
      return;
    }
    if (_isNominalValid() == false) {
      return;
    }
    Decimal price = _priceController.text.decimal;
    Decimal? triggerProfitPrice;
    Decimal? profitDelegatePrice;
    String? profitDelegateOrderType;
    String? profitDelegateTimeInForce;
    Decimal? triggerStopPrice;
    Decimal? stopDelegatePrice;
    String? stopDelegateOrderType;
    String? stopDelegateTimeInForce;
    String? triggerPriceType;
    if (widget.orderModel.isOpenSide) {
      // ---------- 止盈相关 ----------
      if (_stopPLState.pTriggerPrice.isNotNullOrEmpty) {
        triggerProfitPrice = _stopPLState.pTriggerPrice.decimal;
        profitDelegateOrderType = _stopPLState.isProfitDelegateMarket ? "MARKET" : "LIMIT";
        profitDelegateTimeInForce = _stopPLState.isProfitDelegateMarket ? "IOC" : "GTC";
        if (!_stopPLState.isProfitDelegateMarket) {
          profitDelegatePrice = _stopPLState.pDelegatePrice.decimal;
        }
      }

      // ---------- 止损相关 ----------
      if (_stopPLState.lTriggerPrice.isNotNullOrEmpty) {
        triggerStopPrice = _stopPLState.lTriggerPrice.decimal;
        stopDelegateOrderType = _stopPLState.isLossDelegateMarket ? "MARKET" : "LIMIT";
        stopDelegateTimeInForce = _stopPLState.isLossDelegateMarket ? "IOC" : "GTC";
        if (!_stopPLState.isLossDelegateMarket) {
          stopDelegatePrice = _stopPLState.lDelegatePrice.decimal;
        }
      }

      if (_stopPLState.pTriggerPrice.isNotNullOrEmpty ||
          _stopPLState.lTriggerPrice.isNotNullOrEmpty) {
        // 触发价格类型
        triggerPriceType = _priceType.triggerPriceType;
      }
    }

    final updateOrderModel = MSXJCUpdateOrderModel(
      price: price,
      triggerProfitPrice: triggerProfitPrice,
      profitDelegatePrice: profitDelegatePrice,
      profitDelegateOrderType: profitDelegateOrderType,
      profitDelegateTimeInForce: profitDelegateTimeInForce,
      triggerStopPrice: triggerStopPrice,
      stopDelegatePrice: stopDelegatePrice,
      stopDelegateOrderType: stopDelegateOrderType,
      stopDelegateTimeInForce: stopDelegateTimeInForce,
      triggerPriceType: triggerPriceType,
      inputCount: _countController.text,
    );




    final orderQuantity = _zhangOrigQty;
    final value = MSXMMKVUtil.getBool(kJCFuturesModifyOrderDialog);
    final modifyOrderIsOn = value ?? true;
    if (modifyOrderIsOn) {
      showUpdateOrderConfirmSheet(
        context,
        coinType: widget.coinType,
        updateOrderModel: updateOrderModel,
        orderModel: _orderModel,
        confirmTap: () {
          Navigator.of(context).pop();
          _fetchUpdateOrder(model: updateOrderModel, quantity: orderQuantity);
        },
      );
    } else {
      _fetchUpdateOrder(model: updateOrderModel, quantity: orderQuantity);
    }

  }

  Future<void> _fetchUpdateOrder({
    required MSXJCUpdateOrderModel model,
    required Decimal quantity,
  }) async {
    if (_isUpdateLoading || !mounted) return;
    if (!MSXFuturesOrderQuantity.isValid(quantity, minQty: _symbolModel.minQty.decimal)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, _symbolModel, quantity));
      return;
    }
    final triggerPriceType = _stopPLState.priceType.triggerPriceType;
    _isUpdateLoading = true;
    MSXLoading.show();
    try {
      final current = await _writeTarget.validate(
          repositoryFor: _repositoryFor, isCurrent: _isCurrentOrder);
      if (!mounted) return;
      if (current == null || !_isCurrentOrder()) {
        XCMToast.warning(context.l10n().futures_order_write_target_changed);
        if (_writeTarget.isCurrentAccount) _refreshOrders();
        return;
      }
      MSXUserBehaviorTracker().trackButtonClick(
          '当前委托修改订单确定点击事件', screenName: '修改订单弹框',
          extraData: {'orderId': current.id, 'origQty': quantity, 'price': model.price});
      try {
        await _repositoryFor(_writeTarget.market).updateOrder(
          orderId: current.id,
          origQty: quantity,
          price: model.price,
          triggerProfitPrice: model.triggerProfitPrice,
          profitDelegatePrice: model.profitDelegatePrice,
          profitDelegateOrderType: model.profitDelegateOrderType,
          profitDelegateTimeInForce: model.profitDelegateTimeInForce,
          triggerStopPrice: model.triggerStopPrice,
          stopDelegatePrice: model.stopDelegatePrice,
          stopDelegateOrderType: model.stopDelegateOrderType,
          stopDelegateTimeInForce: model.stopDelegateTimeInForce,
          triggerPriceType: triggerPriceType,
        );
      } catch (error) {
        logger.w('合约改单请求失败：${error.runtimeType}');
        return;
      }
      if (!mounted || !_writeTarget.isCurrentAccount) return;
      XCMToast.success(context.l10n().jc_operation_successful);
      _refreshOrders();
      eventBus.fire(const MSXJCFuturesOrderNotification(isSuccess: true));
      if (ModalRoute.of(context)?.isCurrent == true && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } finally {
      _isUpdateLoading = false;
      MSXLoading.dismiss();
    }
  }

  void _refreshOrders() {
    ref.invalidate(refreshPositionDataProvoider);
    ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    widget.reloadDataBlcok?.call();
  }
}
