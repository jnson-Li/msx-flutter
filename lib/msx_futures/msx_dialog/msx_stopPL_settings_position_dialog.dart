import 'package:msx/msx_futures/msx_dialog/msx_futures_dialog_data.dart';
// ignore_for_file: file_names
import 'package:msx/msx_futures/msx_core/msx_futures_stopPL_valid.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_setting_dialog_mixin.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';

/// 合约“当前委托”列表中，单笔止盈止损委托的编辑弹窗。
///
/// 入口链路是 `msx_futures_history_list.dart` 的当前委托页，渲染
/// `MSXJCFuturesCurrentCell` 后，用户在止盈止损委托行点击修改按钮，调用
/// `MSXJCFuturesCurrentCell._showStopPLDialog`。调用方将被选中的委托转换为持仓模型，
/// 清空两类编辑草稿，再以 `isUpdate: true` 打开此弹窗；`closeType == ALL` 时选中“全部仓位”，
/// 否则选中“部分仓位”。因此它编辑的是当前选中的那一笔委托，不是主持仓行的止盈止损管理页。
///
/// 本弹窗复用止盈止损表单及 `fixed` / `all` 两份 `stopPLProvider` 草稿，但自行决定初始 Tab、
/// 编辑模式和提交/删除目标。确认前需要把当前可见表单的数量控制器同步到对应草稿状态，
/// 避免首次打开后未产生输入事件时，界面有数量而提交状态仍是 0。
Future<void> showPositionStopPLSettingDialog({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  required MSXFuturesPositionModel positionM,
  bool isSelectedAll = false,
  bool isUpdate = false,
}) async {
  if (!await ensureFuturesDialogConfig(context, coinType, positionM.symbol) || !context.mounted) return;
  final limitOnly = await loadRwaFuturesLimitOnly(context, market: coinType,
      symbols: [MSXFuturesDataCenter.getSymbolModel(coinType: coinType, symbol: positionM.symbol)]);
  if (limitOnly == null || !context.mounted) return;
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
  if (isEditAllData) {
    final allPL = MSXFuturesStopPLState.initPositionM(editAllData.toPostionModel());
    kGlobalRef
        .read(stopPLProvider(coinType: coinType, stopPLType: MSXFuturesStopPLSettingsTabType.all)
            .notifier)
        .update((state) => allPL);
  }
  kGlobalRef.read(stopPLIsCloseFixedTipsProvider.notifier).update((state) => false);

  final child = MSX_FuturesStopPLSettingsPositionDialog(
    limitOnly: limitOnly,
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
    enableDrag: false,
    context: context,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: context.cvColors().bgFirst,
    shape:
        const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
    builder: (context) => child,
  );
}

class MSX_FuturesStopPLSettingsPositionDialog extends ConsumerStatefulWidget {
  const MSX_FuturesStopPLSettingsPositionDialog({super.key, 
    required this.coinType,
    required this.positionM,
    required this.isSelectedAll,
    required this.isEditAll,
    required this.isUpdate,
    this.allTabModel,
    this.limitOnly = false,
  });
  final MSXKlineMarketType coinType;
  final bool limitOnly;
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
    with SingleTickerProviderStateMixin, MSXStopPLSettingMixin {
  // final _localDataStore = LocalDataStore();
  late MSX_CustomStopPlTabController _tabController;
  late MSXFuturesSymbolModel _symbolM;
  final _isEnableConfirmProvider = StateProvider((ref) => true);
  final _fixedFormKey = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();
  final _allFormKey = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();

  List<String> get _tabs =>
      [context.l10n().futures_partial_positions, context.l10n().futures_all_position];

  MSXKlineMarketType get _coinType => widget.coinType;
  bool get _isAllTab => _tabController.index == 1;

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
    MSXUserBehaviorTracker().trackButtonClick('futures_stopPL_order', screenName: 'futuresTradeMain');
    // 先同步当前选中 Tab 的文本控制器；EventBus 默认异步派发，不能依赖子表单监听器
    // 赶在父弹窗读取 Riverpod 状态前执行，尤其要覆盖表单初始值未触发 onChanged 的情况。
    (_isAllTab ? _allFormKey : _fixedFormKey).currentState?.syncQuantityInputToState();
    eventBus.fire(MSXFuturesStopPLConfirmEvent());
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
  // 提交前复核目标币对的时段；只限制部分仓位，校验期间切换 Tab 则取消本次提交。
  void _fetchCreate() async {
    final submittedAllTab = _isAllTab;
    final limitOnly = await loadRwaFuturesLimitOnly(context,
        market: _coinType, symbols: [_symbolM]);
    if (limitOnly == null || !mounted || submittedAllTab != _isAllTab) return;
    if (!_isAllTab && limitOnly &&
        ((ref.read(_stateProvider).isEnableP && ref.read(_stateProvider).isProfitDelegateMarket) ||
         (ref.read(_stateProvider).isEnableL && ref.read(_stateProvider).isLossDelegateMarket))) {
      _fixedFormKey.currentState?.requireLimitOrders();
    }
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
    // 提交时重新读取该持仓币对的触发参考价，防止行情变化后仍用弹窗打开时的价格。
    if (!MSXFuturesStopPLValid.validCurrentPrice(context,
      stopPL: state, isBuyLong: widget.positionM.isLong,
      price: MSXFuturesDataCenter.getMathPrice(
        coinType: _coinType, symbol: _symbolM.symbol, priceType: state.priceType),
    )) {
      return;
    }
    // 修改止盈止损接口
    if (_isUpdate(_isAllTab)) {
      MSXLoading.show();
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

    onInit();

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

    /// 判断是否弹出提示框
    // _localDataStore.getBool(kJCFuturesTpSlModeWidget).then((value) {
    //   bool result = value ?? false;
    //   if (!result) {
    //     showTpSlModeDialog(context: context, isShowCheckbox: true);
    //   }
    // });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      maintainBottomViewPadding: true,
      child: animatedContainer(
          child: GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: Container(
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
      )),
    );
  }

  Widget _body() {
    return NestedScrollView(
      floatHeaderSlivers: true,
      controller: scrollController,
      headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
        // 返回一个 Sliver 数组给外部可滚动组件。
        return [
          SliverToBoxAdapter(child: _headerWidget()),
          SliverToBoxAdapter(child: _tabBarWidget()),
        ];
      },
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(
            color: context.cvColors().bgFirst,
            child: MSXFuturesStopPLSettingsFormWidget(
              key: _fixedFormKey,
              coinType: _coinType,
              tabType: MSXFuturesStopPLSettingsTabType.fixed,
                  forceLimitOnly: widget.limitOnly,
              isUpdate: _isUpdate(false),
              positionM: widget.positionM,
              isEnableConfirmBlock: (value) {
                Future(() => ref.read(_isEnableConfirmProvider.notifier).state = value);
              },
            ),
          ),
          Container(
            color: context.cvColors().bgFirst,
            child: MSXFuturesStopPLSettingsFormWidget(
              key: _allFormKey,
              coinType: _coinType,
              tabType: MSXFuturesStopPLSettingsTabType.all,
              isUpdate: _isUpdate(true),
              positionM: widget.positionM,
              isEnableConfirmBlock: (value) {
                Future(() => ref.read(_isEnableConfirmProvider.notifier).state = value);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 固定数量  全部仓位
  Widget _tabBarWidget() {
    return Container(
      height: 43,
      alignment: Alignment.center,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: TabBar(
              dividerHeight: 0,
              tabAlignment: TabAlignment.start,
              controller: _tabController,
              isScrollable: true,
              padding: EdgeInsets.zero,
              unselectedLabelColor: context.cvColors().textThird,
              labelColor: context.cvColors().textFirst,
              // labelStyle:
              //     context.h3().copyWith(fontWeight: FontWeight.w600, height: 1),
              // unselectedLabelStyle:
              //     context.h3().copyWith(fontWeight: FontWeight.w600, height: 1),
              // labelPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              indicator: const MSXJCCustomIndicator(radius: 1),
              unselectedLabelStyle: context.font14().copyWith(fontWeight: MSXFontWeightXT.medium),
              labelStyle: context.font14().copyWith(fontWeight: MSXFontWeightXT.medium),
              labelPadding: const EdgeInsets.fromLTRB(20, 0, 0, 0),
              // indicatorWeight: 2,
              // indicatorColor: context.cvColors().main,
              indicatorSize: TabBarIndicatorSize.label,
              tabs: _tabs.map((e) => Tab(text: e)).toList(),
            ),
          ),
          // IconButton(
          //   onPressed: () {
          //     showTpSlModeDialog(context: context, isShowCheckbox: false);
          //   },
          //   padding: const EdgeInsets.only(right: 4),
          //   icon: SvgPicture.asset(
          //     context.asset(MsximageAsset.assetSvgMsxIconsCommonWarningIcon,
          //         noDark: true),
          //     width: 16,
          //     height: 16,
          //     colorFilter: ColorFilter.mode(
          //         context.cvColors().iconFillColor, BlendMode.srcIn),
          //   ),
          // ),
        ],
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
      // 按持仓币对读取盘口同源最新价，并订阅最近成交变化。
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
