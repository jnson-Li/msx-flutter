import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_uis/msx_futures_sheet_title_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_empty_guide.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_position_tpsl_all_cell.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_position_tpsl_partial_cell.dart';
import 'package:msx/msx_futures/msx_tpsl/msx_position_tpsl_title_view.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';

/// 合约持仓设置止盈止损弹出框
void showPositionTpslSettingDialog({
  required BuildContext context,
  required MSXKlineMarketType coinType,
  required MSXFuturesPositionModel positionM,
  bool isSelectedAll = false,
  bool isUpdate = false,
}) {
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
  MSXUserBehaviorTracker()
      .trackPageView('仓位止盈止损弹框', isDialog: true, extraData: {
    "symbol": positionM.symbol,
    "isSelectedAll": isSelectedAll,
    "isUpdate": isUpdate,
  });
  final child = MSX_FuturesStopPLSettingsPositionDialog(
    coinType: coinType,
    positionM: positionM,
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
  const MSX_FuturesStopPLSettingsPositionDialog({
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
  late TabController _tabController;
  late MSXFuturesSymbolModel _symbolM;
  final _isEnableConfirmProvider = StateProvider((ref) => true);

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
  bool get _isAllTab => _tabController.index == 1;

  MSXFuturesStopPLSettingsTabType get _tabType {
    return _isAllTab ? MSXFuturesStopPLSettingsTabType.all : MSXFuturesStopPLSettingsTabType.fixed;
  }

  StateProvider<MSXFuturesStopPLState> get _stateProvider {
    return stopPLProvider(coinType: _coinType, stopPLType: _tabType);
  }

  // 接口
  MSXFuturesRepository get _apiServer {
    return MSXFuturesRepository(type: _coinType);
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

  /// 排序
  void _sortOrderList({required List<MSXFuturesOrderModel> allList}) {
    /// 获取部分仓位列表
    final list = allList
        .where((e) =>
            e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
            e.positionSide == _positionModel.positionSide &&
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
    eventBus.fire(MSXFuturesStopPLConfirmEvent());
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
  void _fetchCreate() {
    final state = ref.read(_stateProvider);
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
          'stopPLParams': _isAllTab ? state.allTabParams : state.fixedTabParams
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
      stopPLParams: _isAllTab ? state.allTabParams : state.fixedTabParams,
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
      XCMToast.success(context.l10n().jc_operation_successful);
      // _refreshData();
    });
  }

  // 请求撤销委托
  void _fetchCancelEntrust({required MSXFuturesOrderModel orderM}) {
    // 止盈止损
    MSXLoading.show();
    _apiServer.cancelStopPL(profitId: orderM.profitId).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jc_operation_successful);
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
          futuresStateProvider(type: _coinType).select((value) => value.allStopPLEntrustList));
      allOriginalList = allList;

      /// 当前仓位的部分委托
      partialOrderList = allList
          .where((e) =>
              e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
              e.positionSide == _positionModel.positionSide &&
              e.closeType == 'FIXED')
          .toList();

      allOrderList = allList
          .where((e) =>
              e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
              e.positionSide == _positionModel.positionSide &&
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
    ref.listen(futuresStateProvider(type: _coinType).select((value) => value.allStopPLEntrustList),
        (previous, next) {
      /// 当前仓位的部分委托
      allOriginalList = next;
      _sortOrderList(allList: next);

      allOrderList = next
          .where((e) =>
              e.symbol.toLowerCase() == _positionModel.symbol.toLowerCase() &&
              e.positionSide == _positionModel.positionSide &&
              e.closeType == 'ALL')
          .toList();

      if (partialOrderList.isEmptyOrNull) {
        ref
            .read(
                stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.fixed)
                    .notifier)
            .state = MSXFuturesStopPLState.init();
      }

      if (allOrderList.isEmptyOrNull) {
        ref
            .read(stopPLProvider(coinType: _coinType, stopPLType: MSXFuturesStopPLSettingsTabType.all)
                .notifier)
            .state = MSXFuturesStopPLState.init();
      }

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
                      height: 48,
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
                  coinType: _coinType,
                  tabType: MSXFuturesStopPLSettingsTabType.fixed,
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
        pageType: MSXJCFuturesPageType.none,
        coinType: _coinType,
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
        pageType: MSXJCFuturesPageType.none,
        coinType: _coinType,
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
      ref.watch(futuresStateProvider(type: _coinType).select((value) => value.allLeverList));
      final tickerM = ref.watch(futuresStateProvider(type: _coinType)
          .select((v) => v.allCoinTickersMap))[_symbolM.symbol];
      final markPriceM = ref.watch(
          futuresStateProvider(type: _coinType).select((v) => v.allMarkPriceMap))[_symbolM.symbol];
      final lever = widget.positionM.leverage.toString();

      final digits = _symbolM.pricePrecision;
      final entryPrice = widget.positionM.entryPrice.decimal.formatString(digits: digits);
      final newestPrice = tickerM?.c.decimal.formatString(digits: digits);
      final markPrice = markPriceM?.p.decimal.formatString(digits: digits);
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
      String singleShowName = _symbolM.singleShowName(context);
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
              singleShowName: singleShowName,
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
