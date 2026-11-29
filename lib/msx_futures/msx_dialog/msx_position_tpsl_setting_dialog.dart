import 'package:msx/msx_futures/msx_dialog/msx_futures_dialog_data.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_extension/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_home_futures/msx_widgets/msx_futures_empty_guide.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_position_tpsl_all_cell.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_position_tpsl_partial_cell.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_position_tpsl_title_view.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';

/// 主持仓列表的止盈止损管理弹窗，作用对象是一条当前持仓。
///
/// 入口位于 `msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart` 的持仓行。
/// 持仓行可从止盈止损入口打开，也可从持仓详情中的止盈止损操作打开。弹窗提供“部分仓位”
/// 与“全部仓位”两个 Tab：存在关联委托时展示对应委托列表；没有对应委托时展示表单以创建。
/// 两个 Tab 分别使用 `fixed`、`all` 两份 `stopPLProvider` 草稿状态，切换 Tab 不应混用数量
/// 或触发价；确认时只提交当前 Tab 的表单。表单数量可能仍在文本控制器中，确认前必须同步回
/// 当前 Tab 对应状态，避免 UI 显示了数量但提交读取到旧的 0。
///
/// 这一路由管理一条持仓关联的止盈止损委托；`showPositionStopPLSettingDialog` 则从合约
/// 当前委托列表进入，用于修改某一笔止盈止损委托，两者入口和业务范围不同。
Future<void> showPositionTpslSettingDialog({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  MSXKlineMarketType? displayMarket,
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
      .read(futuresStateProvider(type: displayMarket ?? coinType).select((value) => value.allStopPLEntrustList));
  final editAllData = allList.firstOrNullWhere((e) =>
      e.symbol == positionM.symbol &&
      e.positionSide == positionM.positionSide &&
      e.welfareAccount == positionM.welfareAccount &&
      (coinType.accountAssetType == null || e.assetType == coinType.accountAssetType) &&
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
  MSXUserBehaviorTracker()
      .trackPageView('仓位止盈止损弹框', isDialog: true, extraData: {
    "symbol": positionM.symbol,
    "isSelectedAll": isSelectedAll,
    "isUpdate": isUpdate,
  });
  final child = MSX_FuturesStopPLSettingsPositionDialog(
    limitOnly: limitOnly,
    coinType: coinType,
    positionM: positionM,
    displayMarket: displayMarket,
    isSelectedAll: isSelectedAll,
    isEditAll: false,
    isUpdate: isUpdate,
    allTabModel: null,
  );
  showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    useSafeArea: false,
    enableDrag: true,
    barrierColor: context.cvColors().toastBackground,
    context: context,
    backgroundColor: context.cvColors().bgFirst,
    shape:
        const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
    builder: (context) => child,
  );
}

class MSX_FuturesStopPLSettingsPositionDialog extends ConsumerStatefulWidget {
  const MSX_FuturesStopPLSettingsPositionDialog({super.key, 
    required this.coinType,
    this.displayMarket,
    required this.positionM,
    required this.isSelectedAll,
    required this.isEditAll,
    required this.isUpdate,
    this.allTabModel,
    this.limitOnly = false,
  });
  final MSXKlineMarketType coinType;
  final MSXKlineMarketType? displayMarket;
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
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late MSXFuturesSymbolModel _symbolM;
  final _isEnableConfirmProvider = StateProvider((ref) => true);
  final _fixedFormKey = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();
  final _allFormKey = GlobalKey<MSX_FuturesStopPLSettingsFormWidgetState>();

  List<String> _tabs = ['', ''];

  /// 是否显示底部按钮
  bool isShowSureBtn = false;

  // 持仓数据模型
  MSXFuturesPositionModel get _positionModel {
    return widget.positionM;
  }

  /// 所有止盈止损订单
  List<MSXFuturesOrderModel> allOriginalList = [];

  /// 全部仓位止盈止损数据
  List<MSXFuturesOrderModel> allOrderList = [];

  /// 部分仓位止盈止损数据
  List<MSXFuturesOrderModel> partialOrderList = [];

  /// 排序规则
  MSXFuturesTpslSortType sortType = MSXFuturesTpslSortType.commission;

  MSXKlineMarketType get _coinType => widget.coinType;
  MSXKlineMarketType get _displayMarket => widget.displayMarket ?? _coinType;
  bool get _isAllTab => _tabController.index == 1;

  MSXFuturesStopPLSettingsTabType get _tabType {
    return _isAllTab ? MSXFuturesStopPLSettingsTabType.all : MSXFuturesStopPLSettingsTabType.fixed;
  }

  /// 当前 Tab 与表单 provider 必须一一对应：部分仓位为 fixed，全部仓位为 all；
  /// 确认前通过对应 GlobalKey 同步可见表单的数量，避免读取另一 Tab 的状态。
  StateProvider<MSXFuturesStopPLState> get _stateProvider {
    return stopPLProvider(coinType: _coinType, stopPLType: _tabType);
  }

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
  }

  /// 排序
  void _sortOrderList({required List<MSXFuturesOrderModel> allList}) {
    /// 获取部分仓位列表
    final list = allList
        .where((e) =>
            e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
            e.positionSide == _positionModel.positionSide &&
            e.welfareAccount == _positionModel.welfareAccount &&
            (_coinType.accountAssetType == null || e.assetType == _coinType.accountAssetType) &&
            e.closeType == 'FIXED')
        .toList();

    switch (sortType) {
      case MSXFuturesTpslSortType.commission:
        break;
      case MSXFuturesTpslSortType.takeProfitTrigger:
        list.sort((a, b) {
          if (_positionModel.positionSide == 'LONG') {
            return a.triggerProfitPrice.decimal.compareTo(b.triggerProfitPrice.decimal);
          } else {
            return b.triggerProfitPrice.decimal.compareTo(a.triggerProfitPrice.decimal);
          }
        });
        break;

      case MSXFuturesTpslSortType.stopLossTrigger:
        list.sort((a, b) {
          if (_positionModel.positionSide == 'LONG') {
            return b.triggerStopPrice.decimal.compareTo(a.triggerStopPrice.decimal);
          } else {
            return a.triggerStopPrice.decimal.compareTo(b.triggerStopPrice.decimal);
          }
        });
        break;
      default:
    }

    setState(() {
      partialOrderList = list;
    });
  }

  void _onTapConfirm() {
    // 表单输入由 TextField 控制器持有；提交事件读取 Riverpod 草稿状态前，先将选中 Tab
    // 的最新输入同步进去，确保未触发 onChanged 的初始文本也会进入提交数据。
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
      // final state = ref.read(_stateProvider);
      // 当前为更新数据且数据清空时，删除订单
      // if (_isUpdate(_isAllTab) &&
      //     state.pTriggerPrice.decimal <= 0.decimal &&
      //     state.lTriggerPrice.decimal <= 0.decimal) {
      //   EasyThrottle.throttle(
      //       kFuturesSotpPLPositionDelete, const Duration(milliseconds: 500),
      //       () {
      //     _onTapDelete();
      //   });
      //   return;
      // }
      EasyThrottle.throttle(kFuturesSotpPLPositionAdd, const Duration(milliseconds: 500), () {
        _fetchCreate();
      });
    }
  }

  // void _onTapDelete() {
  //   MSXFuturesRepository(type: _coinType)
  //       .cancelStopPL(profitId: _currentProfitId)
  //       .then((value) {
  //     XCMToast.success(context.l10n().jc_operation_successful);
  //     // 刷新持仓数据
  //     ref.invalidate(refreshPositionDataProvoider);
  //     ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
  //     if (Navigator.of(context).canPop()) {
  //       Navigator.of(context).pop();
  //     }
  //   });
  // }

  /// 创建止盈止损委托
  // 提交前复核目标币对的时段；只限制部分仓位，校验期间切换 Tab 则取消本次提交。
  void _fetchCreate() async {
    final submittedAllTab = _isAllTab;
    final limitOnly = await loadRwaFuturesLimitOnly(context,
        market: _coinType, symbols: [_symbolM]);
    if (limitOnly == null || !mounted || submittedAllTab != _isAllTab) return;
    final state = ref.read(_stateProvider);
    if (!_isAllTab && limitOnly &&
        ((state.isEnableP && state.isProfitDelegateMarket) ||
         (state.isEnableL && state.isLossDelegateMarket))) {
      _fixedFormKey.currentState?.requireLimitOrders();
      showRwaFuturesMarketClosedTip(context);
      return;
    }
    // 仓位止盈止损请求参数按手工价格原值提交，需在网络边界逐项验证 tick。
    final stopPLParams = _isAllTab ? state.allTabParams : state.fixedTabParams;
    for (final key in const [
      'triggerProfitPrice',
      'profitDelegatePrice',
      'triggerStopPrice',
      'stopDelegatePrice',
    ]) {
      final rawPrice = stopPLParams[key];
      if (rawPrice == null) continue;
      final isValid = MSXFuturesPriceRule.isValid(
        price: rawPrice.decimal,
        tickSize: _symbolM.minStepPrice.decimal,
        precision: _symbolM.pricePrecision,
      );
      if (!isValid) {
        XCMToast.error(
          context.l10n().jc_price_tick_invalid.format([
            _symbolM.minStepPrice.toString(),
          ]),
        );
        return;
      }
    }
    // 固定数量止盈止损提交前检查整数张、品种最小张数和仓位上限。
    final quantity = state.amounts.decimal;
    if (!MSXFuturesOrderQuantity.isValid(quantity, minQty: _symbolM.minQty.decimal)) {
      XCMToast.error(MSXFuturesQuantityText.error(context, _symbolM, quantity));
      return;
    }
    if (quantity > widget.positionM.positionSize.decimal) {
      XCMToast.error(context.l10n().toast_num_can_close_max_error);
      return;
    }
    // // 修改止盈止损接口
    // if (_isUpdate(_isAllTab)) {
    //   MSXLoading.show();
    //   MSXFuturesRepository(type: _coinType)
    //       .updateStopProfitLoss(
    //     profitId: _currentProfitId,
    //     origQty: state.amounts,
    //     closeType: _isAllTab ? "ALL" : "FIXED",
    //     stopPLParams: _isAllTab ? state.allTabParams : state.fixedTabParams,
    //   )
    //       .then((value) {
    //     MSXLoading.dismiss();
    //     if (Navigator.of(context).canPop()) {
    //       Navigator.of(context).pop();
    //     }
    //     XCMToast.success(context.l10n().jc_operation_successful);
    //     // 刷新持仓数据
    //     ref.invalidate(refreshPositionDataProvoider);
    //     ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    //   }).onError((error, stackTrace) {
    //     MSXLoading.dismiss();
    //   });
    //   return;
    // }
    // 止盈止损都为空
    if (state.pTriggerPrice.decimal <= 0.decimal && state.lTriggerPrice.decimal <= 0.decimal) {
      XCMToast.error(context.l10n().futures_toast_trigger_profit);
      return;
    }
    MSXUserBehaviorTracker().trackButtonClick('仓位止盈止损确认按钮点击',
        screenName: '止盈止损弹框',
        extraData: {
          "symbol": _symbolM.symbol,
          "origQty": state.amounts,
          "positionSide": widget.positionM.positionSide,
          "triggerPriceType": state.priceType.triggerPriceType,
          "closeType": _isAllTab ? "ALL" : "FIXED",
          'stopPLParams': stopPLParams
        });
    MSXLoading.show();
    // 创建止盈止损接口
    MSXFuturesRepository(type: _coinType)
        .createStopProfitLoss(
      symbol: _symbolM.symbol,
      origQty: state.amounts,
      positionSide: widget.positionM.positionSide,
      triggerPriceType: state.priceType.triggerPriceType,
      closeType: _isAllTab ? "ALL" : "FIXED",
      stopPLParams: stopPLParams,
    )
        .then((value) {
      MSXLoading.dismiss();
      // if (Navigator.of(context).canPop()) {
      //   Navigator.of(context).pop();
      // }
      // XCMToast.success(context.l10n().jc_operation_successful);
      // 刷新持仓数据
      ref.invalidate(refreshPositionDataProvoider);
      ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  // 点击撤销全部
  void _onTapCancelAll() {
    String content = context.l10n().futures_order_cancel;
    MSXUserBehaviorTracker().trackButtonClick('仓位止盈止损撤销全部按钮点击',
        screenName: '止盈止损');
    showBasicDialog(
      context: context,
      // 批量撤单
      title: context.l10n().jc_batch_cancellation,
      content: content,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: () {
        Navigator.of(context).pop();
        _fetchCancelAllEntrust();
      },
    );
  }

  // 请求撤销全部委托
  void _fetchCancelAllEntrust() {
    // 止盈止损
    _apiServer
        .cancelProfitStopPL(
            symbol: _symbolM.symbol, positionSide: _positionModel.positionSide, closeType: 'FIXED')
        .then((value) {
      XCMToast.success(context.l10n().spot_all_order_cancel);
      // _refreshData();
    });
  }

  // 请求撤销委托
  void _fetchCancelEntrust({required MSXFuturesOrderModel orderM}) {
    // 止盈止损
    MSXLoading.show();
    _apiServer.cancelStopPL(profitId: orderM.profitId).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().spot_order_canceled);
      // 止盈止损撤销后没有收到ws消息，手动刷新
      ref.invalidate(refreshPositionDataProvoider);
      ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
      // widget.reloadDataBlcok?.call();
    });
  }

  @override
  void initState() {
    // onInit();
    _symbolM =
        MSXFuturesDataCenter.getSymbolModel(coinType: _coinType, symbol: widget.positionM.symbol);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.index = widget.isSelectedAll ? 1 : 0;
    // 如果是修改止盈止损数据, 禁止切换tab
    if (widget.isUpdate) {
      // _tabController.allowSwitching = false;
    }

    _tabController.addListener(() {
      if ((_tabController.index == 0 && partialOrderList.isEmptyOrNull) ||
          (_tabController.index == 1 && allOrderList.isEmptyOrNull)) {
        isShowSureBtn = true;
      } else {
        isShowSureBtn = false;
      }
      FocusScope.of(context).unfocus();
      setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 从全部止盈止损数据列表中查找对应的全部仓位数据
      final allList = ref.read(
          futuresStateProvider(type: _displayMarket).select((value) => value.allStopPLEntrustList));
      allOriginalList = allList;

      /// 当前仓位的部分委托
      partialOrderList = allList
          .where((e) =>
              e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
              e.positionSide == _positionModel.positionSide &&
              e.welfareAccount == _positionModel.welfareAccount &&
              (_coinType.accountAssetType == null || e.assetType == _coinType.accountAssetType) &&
              e.closeType == 'FIXED')
          .toList();

      allOrderList = allList
          .where((e) =>
              e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
              e.positionSide == _positionModel.positionSide &&
              e.welfareAccount == _positionModel.welfareAccount &&
              (_coinType.accountAssetType == null || e.assetType == _coinType.accountAssetType) &&
              e.closeType == 'ALL')
          .toList();

      // 更新 tabs 列表，包含实际的数量
      _tabs = [
        '${context.l10n().futures_partial_positions}(${partialOrderList.length})',
        '${context.l10n().futures_all_position}(${allOrderList.length})',
      ];
      if ((!widget.isSelectedAll && partialOrderList.isEmptyOrNull) ||
          (widget.isSelectedAll && allOrderList.isEmptyOrNull)) {
        isShowSureBtn = true;
      } else {
        isShowSureBtn = false;
      }
      setState(() {});
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(futuresStateProvider(type: _displayMarket).select((value) => value.allStopPLEntrustList),
        (previous, next) {
      /// 当前仓位的部分委托
      allOriginalList = next;
      _sortOrderList(allList: next);

      allOrderList = next
          .where((e) =>
              e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
              e.positionSide == _positionModel.positionSide &&
              e.welfareAccount == _positionModel.welfareAccount &&
              (_coinType.accountAssetType == null || e.assetType == _coinType.accountAssetType) &&
              e.closeType == 'ALL')
          .toList();

      // 列表刷新只更新已有委托和 Tab 展示；不能重置 fixed/all 草稿。
      // 空列表表示当前没有已挂委托，不代表用户正在填写的新建表单应该清空。

      // 更新 tabs 列表，包含实际的数量
      _tabs = [
        '${context.l10n().futures_partial_positions}(${partialOrderList.length})',
        '${context.l10n().futures_all_position}(${allOrderList.length})',
      ];
      if ((_tabController.index == 0 && partialOrderList.isEmptyOrNull) ||
          (_tabController.index == 1 && allOrderList.isEmptyOrNull)) {
        isShowSureBtn = true;
      } else {
        isShowSureBtn = false;
      }
      setState(() {});
    });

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
              _tabBarWidget(),
              Expanded(
                  child: Container(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom > 100
                        ? (MediaQuery.of(context).viewInsets.bottom - 48)
                        : MediaQuery.of(context).viewInsets.bottom),
                child: _buildContentWidget(),
              )),
              Consumer(builder: (context, ref, child) {
                final isEnableConfirm = ref.watch(_isEnableConfirmProvider);
                return Visibility(
                  visible: isShowSureBtn,
                  child: Padding(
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
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContentWidget() {
    return TabBarView(
      controller: _tabController,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        partialOrderList.isEmptyOrNull
            ? Container(
                color: context.cvColors().bgFirst,
                child: MSXFuturesStopPLSettingsFormWidget(
                  key: _fixedFormKey,
                  displayMarket: _displayMarket,
                  coinType: _coinType,
                  tabType: MSXFuturesStopPLSettingsTabType.fixed,
                  forceLimitOnly: widget.limitOnly,
                  isUpdate: false,
                  positionM: widget.positionM,
                  isEnableConfirmBlock: (value) {
                    Future(() => ref.read(_isEnableConfirmProvider.notifier).state = value);
                  },
                ),
              )
            : _getPartialWidget(),
        allOrderList.isEmptyOrNull
            ? Container(
                color: context.cvColors().bgFirst,
                child: MSXFuturesStopPLSettingsFormWidget(
                  key: _allFormKey,
                  displayMarket: _displayMarket,
                  coinType: _coinType,
                  tabType: MSXFuturesStopPLSettingsTabType.all,
                  isUpdate: false,
                  positionM: widget.positionM,
                  isEnableConfirmBlock: (value) {
                    Future(() => ref.read(_isEnableConfirmProvider.notifier).state = value);
                  },
                ),
              )
            : _getAllWidget(),
      ],
    );
  }

  /// 部分仓位列表
  Widget _getPartialWidget() {
    return ListView.builder(
        itemCount: partialOrderList.isEmptyOrNull ? 2 : partialOrderList.length + 1,
        itemBuilder: (context, index) {
          return _itemPartialBuilder(context, index);
        });
  }

  Widget? _itemPartialBuilder(BuildContext context, int index) {
    if (index == 0) {
      return MSXPositionTpslTitleView(
        coinType: _coinType,
        positionM: _positionModel,
        sortOnClick: (type) {
          if (mounted) {
            setState(() {
              sortType = type;
              _sortOrderList(allList: allOriginalList);
            });
          }
        },
        cancelAllBlock: () {
          _onTapCancelAll();
        },
        sortType: sortType,
      );
    }

    if (partialOrderList.isEmpty) {
      return MSXJCFuturesEmptyGuide(
        padding: const EdgeInsets.only(top: 80, bottom: 40, left: 32, right: 32),
      );
    }
    return MSXPartialTpslAllCell(
        positionM: _positionModel,
        orderM: partialOrderList[index - 1],
        coinType: _coinType,
        isLastCell: index == partialOrderList.length,
        cancelEntrustBlock: (orderM) {
          _fetchCancelEntrust(orderM: orderM);
        });
  }

  /// 全部仓位列表
  Widget _getAllWidget() {
    return ListView.builder(
        itemCount: allOrderList.isEmptyOrNull ? 1 : allOrderList.length, itemBuilder: _itemBuilder);
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (allOrderList.isEmpty) {
      return MSXJCFuturesEmptyGuide(
        padding: const EdgeInsets.only(top: 80, bottom: 40, left: 32, right: 32),
      );
    }
    return MSXPositionTpslAllCell(
        orderM: allOrderList[index],
        positionM: _positionModel,
        coinType: _coinType,
        cancelEntrustBlock: (orderM) {
          _fetchCancelEntrust(orderM: orderM);
        });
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
              indicator: const MSXJCCustomIndicator(radius: 1),
              unselectedLabelStyle: context.font14().copyWith(fontWeight: MSXFontWeightXT.medium),
              labelStyle: context.font14().copyWith(fontWeight: MSXFontWeightXT.medium),
              labelPadding: const EdgeInsets.fromLTRB(16, 0, 0, 0),
              indicatorSize: TabBarIndicatorSize.label,
              tabs: _tabs.map((e) => Tab(text: e)).toList(),
            ),
          ),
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
      ref.watch(futuresStateProvider(type: _displayMarket).select((value) => value.allLeverList));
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
          MSXFuturesPositionMath(coinType: _displayMarket, position: widget.positionM, symbolM: _symbolM).mathForcePrice();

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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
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
