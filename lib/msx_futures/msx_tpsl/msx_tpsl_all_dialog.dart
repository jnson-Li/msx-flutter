import 'package:msx/msx_futures/msx_dialog/msx_futures_dialog_data.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 止盈止损委托列表和当前委托列表使用的设置/编辑弹窗。
///
/// 入口包括部分/全部止盈止损列表项，以及当前委托列表里的止盈止损操作。弹窗围绕被
/// 点击的委托记录打开：isUpdate=true 表示编辑已有记录，isSelectedAll 决定处理全部
/// 仓位还是部分仓位。它不是主持仓列表从持仓行直接新建止盈止损的路由；后者使用
/// msx_position_tpsl_setting_dialog.dart 中的 showPositionTpslSettingDialog。
Future<void> showTpslSettingDialog({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  required MSXFuturesPositionModel positionM,
  bool isSelectedAll = false,
  bool isUpdate = false,
}) async {
  if (!await ensureFuturesDialogConfig(context, coinType, positionM.symbol) || !context.mounted) return;
  if (isUpdate && !isSelectedAll) {
    // 更新固定仓位数据
    var s = MSXFuturesStopPLState.initPositionM(positionM);
    kGlobalRef
        .read(stopPLProvider(coinType: coinType, stopPLType: MSXFuturesStopPLSettingsTabType.fixed)
            .notifier)
        .update((state) => s);
  }
  // 从全部止盈止损数据列表中查找对应的全部仓位数据
  final allList = kGlobalRef
      .read(futuresStateProvider(type: coinType).select((value) => value.allStopPLEntrustList));
  final editAllData = allList.firstOrNullWhere((e) =>
      e.symbol == positionM.symbol &&
      e.positionSide == positionM.positionSide &&
      e.closeType == "ALL");
  bool isEditAllData = editAllData != null; // 是否有全部仓位数据
  if (isUpdate && isEditAllData) {
    final allPL = MSXFuturesStopPLState.initPositionM(editAllData.toPostionModel());
    kGlobalRef
        .read(stopPLProvider(coinType: coinType, stopPLType: MSXFuturesStopPLSettingsTabType.all)
            .notifier)
        .update((state) => allPL);
  }
  kGlobalRef.read(stopPLIsCloseFixedTipsProvider.notifier).update((state) => false);

  final child = MSX_FuturesStopPLSettingsPositionDialog(
    coinType: coinType,
    positionM: positionM,
    isSelectedAll: isSelectedAll,
    isEditAll: isEditAllData,
    isUpdate: isUpdate,
    allTabModel: editAllData,
  );
  showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    useSafeArea: true,
    enableDrag: true,
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().bgFirst,
    shape:
        const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
    builder: (context) => child,
  );
}

class MSX_FuturesStopPLSettingsPositionDialog extends ConsumerStatefulWidget {
  const MSX_FuturesStopPLSettingsPositionDialog({
    super.key,
    required this.coinType,
    required this.positionM,
    required this.isSelectedAll,
    required this.isEditAll,
    required this.isUpdate,
    this.allTabModel,
  });
  final MSXKlineMarketType coinType;
  final MSXFuturesPositionModel positionM;
  final bool isSelectedAll; // 是否选中全部仓位
  final bool isEditAll; // 是否为编辑全部
  final bool isUpdate; // 是否为更新止盈止损
  final MSXFuturesOrderModel? allTabModel;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FuturesStopPLSettingsPositionDialogState();
}

class MSX_CustomStopPlTabController extends TabController {
  MSX_CustomStopPlTabController({
    required int length,
    required TickerProvider vsync,
  }) : super(length: length, vsync: vsync);

  bool allowSwitching = true;

  @override
  void animateTo(int value, {Duration? duration, Curve curve = Curves.ease}) {
    if (allowSwitching) {
      super.animateTo(value, duration: duration, curve: curve);
    }
    // 禁止切换
  }
}

class MSX_FuturesStopPLSettingsPositionDialogState
    extends ConsumerState<MSX_FuturesStopPLSettingsPositionDialog>
    with SingleTickerProviderStateMixin {
  late MSX_CustomStopPlTabController _tabController;
  late MSXFuturesSymbolModel _symbolM;
  final _isEnableConfirmProvider = StateProvider((ref) => true);
  final _fixedFormKey = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();
  final _allFormKey = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();

  MSXKlineMarketType get _coinType => widget.coinType;
  bool get _isAllTab => widget.isSelectedAll;

  MSXFuturesStopPLSettingsTabType get _tabType {
    return _isAllTab ? MSXFuturesStopPLSettingsTabType.all : MSXFuturesStopPLSettingsTabType.fixed;
  }

  StateProvider<MSXFuturesStopPLState> get _stateProvider {
    return stopPLProvider(coinType: _coinType, stopPLType: _tabType);
  }

  // 是否为更新 (根据入参判断，_isAllTab是切换tab后的数据)
  bool _isUpdate(bool isAllTab) {
    // 当前tab是全部仓位
    if (isAllTab) {
      return widget.isEditAll;
    }
    // 当前tab是部分数量
    return widget.isSelectedAll ? false : widget.isUpdate;
  }

  // 当前更新的订单ID
  String get _currentProfitId {
    if (_isAllTab) {
      return widget.allTabModel?.profitId ?? "";
    }
    return widget.positionM.profitId;
  }

  void _onTapConfirm() {
    // 该入口复用同一数量表单；在异步事件派发前同步选中页数量，保证校验读取当前输入。
    (_isAllTab ? _allFormKey : _fixedFormKey).currentState?.syncQuantityInputToState();
    eventBus.fire(MSXFuturesStopPLConfirmEvent());
    // 表单通过事件监听器回写输入框状态；等待事件分发完成后再读取，避免误判为空。
    Future.microtask(_continueTapConfirm);
  }

  void _continueTapConfirm() {
    if (!mounted) {
      return;
    }
    final isEnableConfirm = ref.read(_isEnableConfirmProvider);
    if (isEnableConfirm) {
      final state = ref.read(_stateProvider);
      // 当前为更新数据且数据清空时，删除订单
      if (_isUpdate(_isAllTab) &&
          state.pTriggerPrice.decimal <= 0.decimal &&
          state.lTriggerPrice.decimal <= 0.decimal) {
        EasyThrottle.throttle(kFuturesSotpPLPositionDelete, const Duration(milliseconds: 500), () {
          _onTapDelete();
        });
        return;
      }
      EasyThrottle.throttle(kFuturesSotpPLPositionAdd, const Duration(milliseconds: 500), () {
        _fetchCreate();
      });
    }
  }

  void _onTapDelete() {
    MSXFuturesRepository(type: _coinType).cancelStopPL(profitId: _currentProfitId).then((value) {
      XCMToast.success(context.l10n().spot_order_canceled);
      // 刷新持仓数据
      ref.invalidate(refreshPositionDataProvoider);
      ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  /// 创建止盈止损委托
  void _fetchCreate() {
    final state = ref.read(_stateProvider);
    // 固定数量和全部仓位最终都提交 origQty；在发请求前校验整数张、最小张数和持仓上限。
    final quantity = state.amounts.decimal;
    if (!MSXFuturesOrderQuantity.isValid(quantity, minQty: _symbolM.minQty.decimal)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, _symbolM, quantity));
      return;
    }
    if (quantity > widget.positionM.positionSize.decimal) {
      XCMToast.error(context.l10n().toast_num_can_close_max_error);
      return;
    }
    // 修改止盈止损接口
    if (_isUpdate(_isAllTab)) {
      MSXLoading.show();
      MSXUserBehaviorTracker().trackButtonClick('合约仓位修改止盈止损确认按钮点击',
        screenName: '仓位止盈止损弹框',
        extraData: {
          'profitId':_currentProfitId,
          "symbol": _symbolM.symbol,
          "origQty": state.amounts,
          "positionSide": widget.positionM.positionSide,
          "triggerPriceType": state.priceType.triggerPriceType,
          "closeType": _isAllTab ? "ALL" : "FIXED",
          'stopPLParams': _isAllTab ? state.allTabParams : state.fixedTabParams
        });
      MSXFuturesRepository(type: _coinType)
          .updateStopProfitLoss(
        profitId: _currentProfitId,
        origQty: state.amounts,
        closeType: _isAllTab ? "ALL" : "FIXED",
        stopPLParams: _isAllTab ? state.allTabParams : state.fixedTabParams,
      )
          .then((value) {
        MSXLoading.dismiss();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        XCMToast.success(context.l10n().jc_operation_successful);
        // 刷新持仓数据
        ref.invalidate(refreshPositionDataProvoider);
        ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
      return;
    }
    // 止盈止损都为空
    if (state.pTriggerPrice.decimal <= 0.decimal && state.lTriggerPrice.decimal <= 0.decimal) {
      XCMToast.error(context.l10n().futures_toast_trigger_profit);
      return;
    }
    MSXLoading.show();
    // 创建止盈止损接口
     MSXUserBehaviorTracker().trackButtonClick('合约仓位创建止盈止损确认按钮点击',
        screenName: '仓位止盈止损弹框',
        extraData: {
          'profitId':_currentProfitId,
          "symbol": _symbolM.symbol,
          "origQty": state.amounts,
          "positionSide": widget.positionM.positionSide,
          "triggerPriceType": state.priceType.triggerPriceType,
          "closeType": _isAllTab ? "ALL" : "FIXED",
          'stopPLParams': _isAllTab ? state.allTabParams : state.fixedTabParams
        });
    MSXFuturesRepository(type: _coinType)
        .createStopProfitLoss(
      symbol: _symbolM.symbol,
      origQty: state.amounts,
      positionSide: widget.positionM.positionSide,
      triggerPriceType: state.priceType.triggerPriceType,
      closeType: _isAllTab ? "ALL" : "FIXED",
      stopPLParams: _isAllTab ? state.allTabParams : state.fixedTabParams,
    )
        .then((value) {
      MSXLoading.dismiss();
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      XCMToast.success(context.l10n().jc_operation_successful);
      // 刷新持仓数据
      ref.invalidate(refreshPositionDataProvoider);
      ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  @override
  void initState() {
    super.initState();

    // onInit();

    _symbolM =
        MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: widget.positionM.symbol);
    _tabController = MSX_CustomStopPlTabController(length: 2, vsync: this);
    _tabController.index = widget.isSelectedAll ? 1 : 0;
    // 如果是修改止盈止损数据, 禁止切换tab
    if (widget.isUpdate) {
      // _tabController.allowSwitching = false;
    }

    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      maintainBottomViewPadding: true,
      child: GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: Container(
          height: kJCScreenUtil.screenHeight * 0.9,
          padding: EdgeInsets.fromLTRB(
            0,
            0,
            0,
            kJCScreenUtil.sheetBottomPadding,
          ),
          decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _topWidget(),
              _headerWidget(),
              Expanded(
                  child: Container(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom > 100
                        ? (MediaQuery.of(context).viewInsets.bottom - 48)
                        : MediaQuery.of(context).viewInsets.bottom),
                child: _body(),
              )),
              Consumer(builder: (context, ref, child) {
                final isEnableConfirm = ref.watch(_isEnableConfirmProvider);
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: MSXCommonButton(
                    context.l10n().confirm,
                    btnStyle: MSXCommonButtonStyle.black,
                    height: 48,
                    borderRadius: 24,
                    enable: isEnableConfirm,
                    onTap: () {
                      _onTapConfirm();
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    return widget.isSelectedAll
        ? Container(
            color: context.cvColors().bgFirst,
            child: MSXFuturesStopPLSettingsFormWidget(
              key: _allFormKey,
              coinType: _coinType,
              tabType: MSXFuturesStopPLSettingsTabType.all,
              isUpdate: widget.isUpdate,
              positionM: widget.positionM,
              isEnableConfirmBlock: (value) {
                Future(() => ref.read(_isEnableConfirmProvider.notifier).state = value);
              },
            ),
          )
        : Container(
            color: context.cvColors().bgFirst,
            child: MSXFuturesStopPLSettingsFormWidget(
              key: _fixedFormKey,
              coinType: _coinType,
              tabType: MSXFuturesStopPLSettingsTabType.fixed,
              isUpdate: widget.isUpdate,
              positionM: widget.positionM,
              isEnableConfirmBlock: (value) {
                Future(() => ref.read(_isEnableConfirmProvider.notifier).state = value);
              },
            ),
          );
  }

  Widget _topWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: MSXCommonDialogHeaderWidget(
        title: context.l10n().futures_set_profit_loss,
        isShowCloseBtn: false,
        titleOnLeft: true,
        closeBtnCallBack: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
      ),
    );
  }

  Widget _headerWidget() {
    return Consumer(builder: (context, ref, child) {
      // 监听杠杆分层数据
      ref.watch(futuresStateProvider(type: _coinType).select((value) => value.allLeverList));
      // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
      final latestPrice = ref.watch(futuresStateProvider(type: _coinType)
          .select((v) => v.latestTradeOrTickerPriceFor(_symbolM.symbol)));
      final markPriceM = ref.watch(
          futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap));
      final markPriceForSymbol = futuresDialogPrice(markPriceM, _symbolM.symbol);
      final lever = widget.positionM.leverage.toString();

      final digits = _symbolM.pricePrecision;
      final entryPrice = widget.positionM.entryPrice.decimal.formatString(digits: digits);
      final newestPrice = futuresDialogPriceText(latestPrice, digits);
      final markPrice = futuresDialogPriceText(markPriceForSymbol?.p, digits);
      final forcePrice =
          MSXFuturesPositionMath(coinType: _coinType, position: widget.positionM).mathForcePrice();

      final entryPriceText = "$entryPrice ${_symbolM.priceUnit}";
      final newestPriceText = "$newestPrice ${_symbolM.priceUnit}";
      final markPriceText = "$markPrice ${_symbolM.priceUnit}";
      final forcePriceText = "$forcePrice ${_symbolM.priceUnit}";
      String leverTypeText = widget.positionM.isIsolated
          ? context.l10n().futures_isolated
          : context.l10n().full_warehouse;
      leverTypeText = "$leverTypeText ${lever}X";
      final lTextStyle = context
          .font12()
          .regular()
          .copyWith(color: context.cvColors().textThird, height: 1.333);
      final rTextStyle =
          context.font12().medium().copyWith(color: context.cvColors().textFirst, height: 1.333);
      String singleOnlyName = _symbolM.singleOnlyName(context);
      MSXLongShortDirection longshortType = widget.positionM.positionSide == "LONG"
          ? MSXLongShortDirection.LONG
          : MSXLongShortDirection.SHORT;

      return Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          children: [
            /// 持仓里面的，设置止盈止损
            MSXJCFuturesSymbolNameWidget(
              coinType: _coinType,
              singleShowName: singleOnlyName,
              futureType: _symbolM.futureType(context),
              direction: longshortType,
              leverTypeText: leverTypeText,
              isClose: true,
            ),

            ///
            Container(
              margin: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Text(context.l10n().jc_entry_price, style: lTextStyle),
                  const Spacer(),
                  Text(entryPriceText, style: rTextStyle),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Text(context.l10n().futures_mark_price, style: lTextStyle),
                  const Spacer(),
                  Text(markPriceText, style: rTextStyle),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Text(context.l10n().jc_last_price, style: lTextStyle),
                  const Spacer(),
                  Text(newestPriceText, style: rTextStyle),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Text(context.l10n().futures_forecast_liq_price, style: lTextStyle),
                  const Spacer(),
                  Text(forcePriceText, style: rTextStyle),
                ],
              ),
            ),

            Container(
              margin: const EdgeInsets.only(top: 6, bottom: 10),
              width: double.infinity,
              child: Text(
                context.l10n().futures_mark_force_tips,
                style: context
                    .font12()
                    .regular()
                    .copyWith(color: context.cvColors().orange, height: 1.333),
                textAlign: TextAlign.start,
              ),
            )
          ],
        ),
      );
    });
  }
}
