import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_write_guard.dart';
import 'dart:async';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_scope.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';

import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_empty_guide.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_biz/msx_futures/msx_dialogs/msx_futures_dialog.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_open_orders_cell.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_open_orders_title_view.dart';

class MSXJCFuturesCurrentDelegationPageWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesCurrentDelegationPageWidget({
    super.key,
    required this.coinType,
    required this.symbolChangeCallBack,
    this.onSymbolChanged,
    this.repositoryFor,
  });

  // 币种类型
  final MSXKlineMarketType coinType;

  // 点击了列表的交易对
  final Function(String) symbolChangeCallBack;
  final void Function(MSXKlineMarketType, MSXFuturesSymbolModel)? onSymbolChanged;
  final MSXFuturesRepository Function(MSXKlineMarketType)? repositoryFor;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesCurrentDelegationPageWidgetState();
  }
}

class MSXJCFuturesCurrentDelegationPageWidgetState
    extends ConsumerState<MSXJCFuturesCurrentDelegationPageWidget> {
  // 获取币种类型
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 列表数量 - 修复计算逻辑
  int get _itemsCount {
    return _showOrderList.isEmpty ? 2 : _showOrderList.length + 1;
  }

  // 接口
  MSXFuturesRepository _repositoryFor(MSXKlineMarketType market) =>
      widget.repositoryFor?.call(market) ?? MSXFuturesRepository(type: market);

  MSXKlineMarketType? _marketFor(MSXFuturesOrderModel order) =>
      futuresOrderMarket(order, _coinType,
          (market, symbol) => _catalogSymbol(market, symbol) != null);

  MSXFuturesSymbolModel? _catalogSymbol(MSXKlineMarketType market, String symbol) =>
      MSXFuturesDataCenter.findSymbolModel(coinType: market, symbol: symbol);

  final _cancelGuard = MSXFuturesFollowUpSubmissionGuard();

  // 数据源数组
  List<MSXFuturesOrderModel> _showOrderList = [];

  // 订单类型
  MSXFuturesEntrustTabType _tabType = MSXFuturesEntrustTabType.limit;

  // 同页追单互斥覆盖时段校验和提交，避免同单或跨委托并发下单。
  final _followUpSubmissionGuard = MSXFuturesFollowUpSubmissionGuard();

  Decimal _availableBalance = Decimal.zero;

  late MSXFuturesSymbolModel _symbolM;

  @override
  void initState() {
    super.initState();
    // 使用 WidgetsBinding 确保在下一帧执行，避免初始化时的状态问题
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshData(title: "initState");
    });
  }

  @override
  Widget build(BuildContext context) {
    _addDataListener();
    final stale = ref.watch(futuresStateProvider(type: _coinType)
        .select((state) => state.staleCurrentOrderKinds.contains(_tabType)));
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => _itemBuilder(context, index, stale),
        childCount: _itemsCount,
      ),
    );
  }

  Widget? _itemBuilder(BuildContext context, int index, bool stale) {
    if (index == 0) {
      final title = MSXJCOpenOrdersTitleView(
        coinType: _coinType,
        tabType: _tabType,
        sortButtonBlock: (tabType) {
          if (mounted) {
            setState(() {
              _tabType = tabType ?? MSXFuturesEntrustTabType.limit;
            });
          }
          _refreshData(title: "_sortButton");
        },
        cancelAllBlock: () {
          MSXUserBehaviorTracker().trackButtonClick('合约当前委托撤销全部订单按钮点击',
              screenName: '当前委托cell');
          _onTapCancelAll();
        },
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          if (stale)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(context.l10n().futures_current_orders_out_of_sync),
            ),
        ],
      );
    }

    // 如果没有数据，显示空状态
    if (_showOrderList.isEmpty) {
      if (!MSXUserInfoManager().isLogin() || _availableBalance > Decimal.zero) {
        return MSXJCFuturesEmptyGuide(
          text: context.l10n().spot_no_entrust,
          padding: const EdgeInsets.only(top: 80, bottom: 40, left: 32, right: 32),
        );
      }
      return MSXEmptyDataWidget(
        prompt: context.l10n().spot_no_entrust,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
        top: 40,
        bottom: 40,
      );
    }

    // 计算实际的数据索引
    final dataIndex = index - 1;

    // 添加数据边界检查
    if (dataIndex < 0 || dataIndex >= _showOrderList.length) {
      return const SizedBox.shrink();
    }

    // 品种不明或共享写接口无法区分的重号仅展示，防止提交到错误的委托。
    final order = _showOrderList[dataIndex];
    final market = _marketFor(order);
    final config = market == null ? null : _catalogSymbol(market, order.symbol);
    final kind = _tabType;
    final pageMarket = _coinType;
    return IgnorePointer(
      key: ValueKey(futuresOrderKey(order, kind)),
      ignoring: market == null || _hasCollision(order, kind),
      child: MSXJCOpenOrdersCell(
        orderM: order,
        coinType: market ?? _coinType,
        displayMarket: _coinType,
        repositoryFor: _repositoryFor,
        isCurrentOrder: () => mounted && _coinType == pageMarket &&
            market != null && _isCurrentLimitOrder(order, market),
        tabType: kind,
        symbolChangeCallBack: (symbol) {
          if (market == null) return;
          if (market == _coinType) {
            widget.symbolChangeCallBack(symbol);
          } else if (config != null) {
            widget.onSymbolChanged?.call(market, config);
          }
        },
        cancelEntrustBlock: (order) => _fetchCancelEntrust(order, kind),
        trackingOrdersBlock: (order) => _trackingOrders(orderM: order),
      ),
    );
  }

  // 添加监听
  void _addDataListener() {
    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.symbolM), (previous, next) {
      _refreshData(title: "symbolM");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allLimitMarketEntrustList),
        (previous, next) {
      _refreshData(title: "allLimitMarketEntrustList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allStopPLEntrustList),
        (previous, next) {
      _refreshData(title: "allStopPLEntrustList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allPlanEntrustList),
        (previous, next) {
      _refreshData(title: "allPlanEntrustList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.allTrackOrdersList),
        (previous, next) {
      _refreshData(title: "allTrackOrdersList");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.trackEntrust),
        (previous, next) {
      _refreshData(title: "trackEntrust");
    });

    ref.listen(hideOtherSymbolProvider, (previous, next) {
      _refreshData(title: "hideOtherSymbolProvider");
    });

    ref.listen(refreshPositionDataProvoider, (previous, next) {
      _refreshData(title: "refreshPositionDataProvoider");
    });

    ref.listen(futuresStateProvider(type: _coinType).select((v) => v.unitType), (previous, next) {
      _refreshData(title: "unitType");
    });
  }

  static const _currentKinds = [
    MSXFuturesEntrustTabType.limit,
    MSXFuturesEntrustTabType.plan,
    MSXFuturesEntrustTabType.tracking,
    MSXFuturesEntrustTabType.stopPL,
  ];

  List<MSXFuturesOrderModel> _ordersFor(MSXFuturesEntrustTabType kind) {
    final state = ref.read(futuresStateProvider(type: _coinType));
    switch (kind) {
      case MSXFuturesEntrustTabType.stopPL:
        return state.allStopPLEntrustList;
      case MSXFuturesEntrustTabType.plan:
        return state.allPlanEntrustList;
      case MSXFuturesEntrustTabType.tracking:
        final tracked = state.trackEntrust;
        return [
          for (final order in state.allTrackOrdersList)
            if (tracked.trackId.isNotEmpty &&
                futuresOrderKey(order, kind) == futuresOrderKey(tracked, kind))
              tracked
            else
              order,
        ];
      default:
        return state.allLimitMarketEntrustList;
    }
  }

  String? _filteredSymbol() => ref.read(hideOtherSymbolProvider)
      ? ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol
      : null;

  void _refreshData({String? title}) {
    if (!mounted) return;
    final state = ref.read(futuresStateProvider(type: _coinType));
    _symbolM = state.symbolM;
    final symbol = _filteredSymbol();
    final list = _ordersFor(_tabType)
        .where((order) => futuresOrderMatchesSymbol(order, symbol, _coinType))
        .toList();
    _availableBalance = MSXFuturesDataCenter.getRealAvailableBalanceValue(
        coinType: state.coinType, symbolM: _symbolM);
    setState(() => _showOrderList = list);
  }

  bool _hasCollision(MSXFuturesOrderModel order, MSXFuturesEntrustTabType kind) =>
      hasFuturesOrderIdCollision(order, kind, _ordersFor(kind));

  // 撤单接口成功后触发父级重新拉取四类未完成委托，弥补 WS 延迟或缺失。
  void _requestEntrustRefresh() {
    ref.invalidate(refreshPositionDataProvoider);
    ref.read(refreshPositionDataProvoider.notifier).update((state) => true);
  }

  bool _isCurrentAccount(String session) =>
      MSXUserInfoManager().isLogin() &&
      MSXUserInfoManager().getUserInfo()?.token == session;

  Future<void> _onTapCancelAll() => _cancelGuard.runAction(() async {
    final session = MSXUserInfoManager().getUserInfo()?.token;
    if (session == null || !_isCurrentAccount(session)) return;
    final pageMarket = _coinType;
    if (pageMarket.accountAssetType == null) {
      await _cancelCurrentCategory(session, pageMarket);
      return;
    }
    if (!_currentKinds.any((kind) => _ordersFor(kind).isNotEmpty)) return;
    final l10n = context.l10n();
    final navigator = Navigator.of(context, rootNavigator: true);
    var confirmed = false;
    final result = await showBasicDialog(
      context: context,
      title: l10n.jc_batch_cancellation,
      content: l10n.spot_cancel_all_ordering_tip,
      negativeText: l10n.no,
      positiveText: l10n.yes,
      positiveOnPressed: () {
        if (confirmed) return;
        confirmed = true;
        navigator.pop('confirmed');
      },
    );
    if (result != 'confirmed' || !mounted || !_isCurrentAccount(session) ||
        pageMarket != _coinType) {
      return;
    }

    MSXLoading.show();
    try {
      final results = await _repositoryFor(pageMarket).cancelAllOrdersAndEntrusts();
      if (!mounted || !_isCurrentAccount(session) || pageMarket != _coinType) return;
      showFuturesBatchCancellationResult(context, results);
    } catch (error) {
      logger.w('合约全撤请求失败：${error.runtimeType}');
    } finally {
      MSXLoading.dismiss();
      if (mounted && _isCurrentAccount(session) && pageMarket == _coinType) {
        _requestEntrustRefresh();
      }
    }
  });

  // 币本位和模拟盘保留按当前委托分类的全部撤单。
  Future<void> _cancelCurrentCategory(String session, MSXKlineMarketType market) async {
    if (_showOrderList.isEmpty) return;
    final kind = _tabType;
    final l10n = context.l10n();
    final navigator = Navigator.of(context, rootNavigator: true);
    final result = await showBasicDialog(
      context: context,
      title: l10n.jc_batch_cancellation,
      content: kind.title(context),
      negativeText: l10n.no,
      positiveText: l10n.yes,
      positiveOnPressed: () => navigator.pop('confirmed'),
    );
    if (result != 'confirmed' || !mounted || !_isCurrentAccount(session) ||
        market != _coinType || kind != _tabType) {
      return;
    }
    final api = _repositoryFor(market);
    try {
      switch (kind) {
        case MSXFuturesEntrustTabType.stopPL:
          await api.cancelAllStopPL();
          break;
        case MSXFuturesEntrustTabType.plan:
          await api.cancelAllPlanEntrust();
          break;
        case MSXFuturesEntrustTabType.tracking:
          await api.cancelAllTrack();
          break;
        default:
          await api.cancelAllEntrust();
      }
      if (!mounted || !_isCurrentAccount(session)) return;
      XCMToast.success(l10n.spot_all_order_cancel);
      _requestEntrustRefresh();
    } catch (error) {
      logger.w('撤销委托分类失败：${market.name} ${kind.name} ${error.runtimeType}');
    }
  }

  bool _canCancel(_FuturesCancellation target) =>
      target.market != null &&
      target.id.isNotEmpty &&
      target.id != '0' &&
      !_hasCollision(target.order, target.kind);

  Future<void> _fetchCancelEntrust(
    MSXFuturesOrderModel order,
    MSXFuturesEntrustTabType kind,
  ) => _cancelGuard.runAction(() async {
    final session = MSXUserInfoManager().getUserInfo()?.token;
    final market = _marketFor(order);
    final target = _FuturesCancellation(order, kind, market);
    if (session == null || !_isCurrentAccount(session) || market == null ||
        !_canCancel(target)) {
      return;
    }
    MSXLoading.show();
    try {
      final api = _repositoryFor(market);
      switch (kind) {
        case MSXFuturesEntrustTabType.stopPL:
          await api.cancelStopPL(profitId: target.id);
          break;
        case MSXFuturesEntrustTabType.tracking:
          await api.cancelTrack(trackId: target.id);
          break;
        case MSXFuturesEntrustTabType.plan:
        case MSXFuturesEntrustTabType.limit:
          await api.cancelEntrust(id: target.id,
              type: kind == MSXFuturesEntrustTabType.plan ? 'ENTRUST' : 'ORDER');
          break;
        default:
          return;
      }
    } catch (error) {
      logger.w('委托撤销失败：${market.name} ${kind.name} ${error.runtimeType}');
      return;
    } finally {
      MSXLoading.dismiss();
    }
    if (!mounted || !_isCurrentAccount(session)) return;
    XCMToast.success(context.l10n().spot_order_canceled);
    _requestEntrustRefresh();
  });

  bool _isCurrentLimitOrder(MSXFuturesOrderModel original, MSXKlineMarketType market) {
    final orders = _ordersFor(MSXFuturesEntrustTabType.limit);
    final matches = orders.where((order) => order.id == original.id).toList();
    if (matches.length != 1) return false;
    final current = matches.single;
    return isActiveFuturesLimitOrder(current) &&
        Decimal.tryParse(current.origQty) == Decimal.tryParse(original.origQty) &&
        current.symbol.toLowerCase() == original.symbol.toLowerCase() &&
        _marketFor(current) == market;
  }

  // 追单会以市价执行，先按委托自身交易对校验，休市时不打开确认弹窗。
  Future<void> _trackingOrders({required MSXFuturesOrderModel orderM}) async {
    final market = _marketFor(orderM);
    if (market == null) return;
    final pageMarket = _coinType;
    final target = FuturesOrderWriteTarget(market: market, order: orderM);
    bool isCurrent() => mounted && _coinType == pageMarket &&
        target.isCurrentAccount && _isCurrentLimitOrder(orderM, market);
    if (!await _canFollowUpOrder(target, isCurrent) || !mounted || !isCurrent()) return;
    showTrackingOrdersDialog(
        context: context,
        contractLabel:
            _catalogSymbol(market, target.symbol)?.historyShowName(context),
        positiveOnPressed: () {
          MSXUserBehaviorTracker()
              .trackButtonClick('futures_tracking_order', screenName: 'futuresTradeMain');
          _fetchFollowUpOrder(target, isCurrent);
        });
  }

  Future<bool> _canFollowUpOrder(FuturesOrderWriteTarget target, bool Function() isCurrent) {
    if (!isCurrent()) return Future.value(false);
    final config = _catalogSymbol(target.market, target.symbol);
    if (config == null) return Future.value(false);
    return canSubmitFuturesMarketAction(
      context, market: target.market, symbol: config, isCurrent: isCurrent,
    );
  }

  // 确认或免确认入口都使用打开弹窗时的账号，并重查委托。
  Future<void> _fetchFollowUpOrder(
    FuturesOrderWriteTarget target,
    bool Function() isCurrent,
  ) async {
    await _followUpSubmissionGuard.runAction(() async {
      if (!mounted) return;
      if (!isCurrent()) {
        XCMToast.warning(context.l10n().futures_order_write_target_changed);
        if (target.isCurrentAccount) _requestEntrustRefresh();
        return;
      }
      if (!await _canFollowUpOrder(target, isCurrent) || !isCurrent()) return;
      MSXLoading.show();
      try {
        final current = await target.validate(repositoryFor: _repositoryFor, isCurrent: isCurrent);
        if (!mounted) return;
        if (current == null || !isCurrent()) {
          XCMToast.warning(context.l10n().futures_order_write_target_changed);
          if (target.isCurrentAccount) _requestEntrustRefresh();
          return;
        }
        final config = _catalogSymbol(target.market, target.symbol);
        if (config == null) return;
        if (!MSXFuturesOrderQuantity.isValid(current.origQty.decimal,
            minQty: config.minQty.decimal)) {
          XCMToast.error(MSXFuturesQuantityText.error(context, config, current.origQty.decimal));
          return;
        }
        try {
          await _repositoryFor(target.market).followUpOrder(
            orderId: current.id,
            origQty: current.origQty.decimal,
            triggerProfitPrice: current.triggerProfitPrice.decimal,
            profitDelegatePrice: current.profitDelegatePrice.decimal,
            profitDelegateOrderType: current.profitDelegateOrderType,
            profitDelegateTimeInForce: current.profitDelegateTimeInForce,
            triggerStopPrice: current.triggerStopPrice.decimal,
            stopDelegatePrice: current.stopDelegatePrice.decimal,
            stopDelegateOrderType: current.stopDelegateOrderType,
            stopDelegateTimeInForce: current.stopDelegateTimeInForce,
            triggerPriceType: current.triggerPriceType,
          );
        } catch (error) {
          logger.w('合约追单请求失败：${error.runtimeType}');
          if (mounted && target.isCurrentAccount) {
            XCMToast.error(context.l10n().failed);
          }
          return;
        }
        if (!mounted || !target.isCurrentAccount) return;
        _requestEntrustRefresh();
        XCMToast.success(context.l10n().jc_operation_successful);
        eventBus.fire(const MSXJCFuturesOrderNotification(isSuccess: true));
      } finally {
        MSXLoading.dismiss();
      }
    });
  }
}


class _FuturesCancellation {
  const _FuturesCancellation(this.order, this.kind, this.market);

  final MSXFuturesOrderModel order;
  final MSXFuturesEntrustTabType kind;
  final MSXKlineMarketType? market;

  String get id => futuresOrderId(order, kind);
}
