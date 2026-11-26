import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_throttle_debounce.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_scope_filter.dart';
import 'package:msx/msx_coupon_center/msx_service/msx_rwa_coupon_account_status.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_filter_bar.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_filter_sheet.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_rule_sheet.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_widgets/msx_state_view.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

final _rwaCouponAccountStatus = MSXRwaCouponAccountStatus(
  currentSession: () => MSXUserInfoManager().isLogin()
      ? MSXUserInfoCase().sessionGeneration
      : null,
);

class MSXCouponCenterMyCouponPage extends StatefulWidget {
  /// 状态
  final MSXCouponCenterCouponStatus status;

  /// 刷新数据
  final ValueChanged<MSXCouponContractScope?>? onRefresh;
  final MSXCouponCenterRepository? repository;

  const MSXCouponCenterMyCouponPage(
      {super.key, required this.status, this.onRefresh, this.repository});

  @override
  State<MSXCouponCenterMyCouponPage> createState() =>
      MSX_CouponCenterMyCouponPageState();
}

class MSX_CouponCenterMyCouponPageState
    extends State<MSXCouponCenterMyCouponPage> with WidgetsBindingObserver {
  // 各状态页的节流互不影响，释放页面时也只清理当前实例。
  late final _throttlePrefix = 'myCoupon:${identityHashCode(this)}';
  late final _ruleDialogThrottleKey = '$_throttlePrefix:ruleDialog';
  late final _useThrottleKey = '$_throttlePrefix:use';
  late final _taskThrottleKey = '$_throttlePrefix:task';

  late List<MSXCouponCenterCouponModel> _list = [];

  /// 等待加载数据
  bool _isWaitingLoad = true;

  MSXCouponContractScope? _selectedScope;
  late final _repository = widget.repository ?? MSXCouponCenterRepository();
  int _listRequest = 0;
  bool _requestPending = false;

  /// 首次加载或刷新失败且没有可展示的券时为 true，列表区展示网络失败态。
  bool _loadFailed = false;
  String? _nextCursor;
  int? _listSession;
  MSXCouponContractScope? _listScope;
  int _taskRequest = 0;
  bool _redeemPending = false;
  bool _showingRedeemLoading = false;

  int get _session => MSXUserInfoCase().sessionGeneration;

  bool _isCurrentSession(int session) =>
      mounted && _session == session && MSXUserInfoManager().isLogin();

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  @override
  Widget build(BuildContext context) {
    // 类型筛选固定在列表上方，加载时预留相同空间，避免卡片位置跳动。
    return MSXKeepAliveWrapper(
      child: ColoredBox(
        color: context.cvColors().bgFirst,
        child: Column(
          children: [
            MSXFilterWidget(
              title: _selectedScope?.label(context) ??
                  context.l10n().coupon_center_coupon_all_type,
              tapAction: _isWaitingLoad ? null : _filterAction,
            ),
            Expanded(
              child: _isWaitingLoad
                  ? _shimmerWidget()
                  : SmartRefresher(
                      enablePullDown: true,
                      enablePullUp: true,
                      onRefresh: _onRefresh,
                      onLoading: _onLoading,
                      controller: _refreshController,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: _list.isEmpty ? 1 : _list.length,
                        itemBuilder: _itemBuilder,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _onRefresh();
    }
  }

  @override
  void dispose() {
    _dismissRedeemLoading();
    MSXEventFilter.remove(_ruleDialogThrottleKey);
    MSXEventFilter.remove(_useThrottleKey);
    MSXEventFilter.remove(_taskThrottleKey);
    WidgetsBinding.instance.removeObserver(this);
    _refreshController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _getData();
    _refreshController.loadNoData();
  }

  /// 激活/使用
  void _activeAction({
    required MSXCouponCenterCouponTaskModel task,
    required MSXCouponContractScope scope,
  }) {
    if (task.taskItemTypeConditions != null) {
      List<MSXCouponCenterTaskItemType> normalTask = [];
      bool hasKycTask = false;
      for (var element in task.taskItemTypeConditions ??
          <MSXCouponCenterTaskConditionModel>[]) {
        if (element?.isFinished == false) {
          final task = element?.taskItemType;
          switch (task) {
            case MSXCouponCenterTaskItemType.depositTotalNetAssets:
            case MSXCouponCenterTaskItemType.futuresFirstTradeVolume:
            case MSXCouponCenterTaskItemType.futuresNDayTradeVolume:
            case MSXCouponCenterTaskItemType.futuresFirstTransferInAssets:
            case MSXCouponCenterTaskItemType.futuresTransferInTotalAssets:
              if (task != null) {
                normalTask.add(task);
              }
              break;
            case MSXCouponCenterTaskItemType.kycPrimaryCertification:
            case MSXCouponCenterTaskItemType.kycAdvancedCertification:
            case MSXCouponCenterTaskItemType.kycEnterpriseCertification:
              hasKycTask = true;
              break;
            default:
              break;
          }
        }
      }
      final isRwa = scope == MSXCouponContractScope.rwa;
      if (normalTask.firstOrNull != null) {
        switch (normalTask.firstOrNull) {
          case MSXCouponCenterTaskItemType.depositTotalNetAssets:
            pushToDeposit();
            break;
          case MSXCouponCenterTaskItemType.futuresFirstTradeVolume:
          case MSXCouponCenterTaskItemType.futuresNDayTradeVolume:
            if (isRwa) {
              pushToRwaFuturesTrade();
            } else {
              pushToFuturesUsdMTrade(symbol: 'btc_usdt');
            }
            break;
          case MSXCouponCenterTaskItemType.futuresFirstTransferInAssets:
          case MSXCouponCenterTaskItemType.futuresTransferInTotalAssets:
            pushToTransfer(
              from: MSXTransferAccountTag.Spot.value,
              to: (isRwa
                      ? MSXTransferAccountTag.RwaContract
                      : MSXTransferAccountTag.USDTFutures)
                  .value,
              currency: 'usdt',
            );
            break;
          default:
            break;
        }
      } else if (hasKycTask) {
        pushToVerification(context);
      }
    }
  }

  void _filterAction() {
    const allKey = 'all';
    final l10n = context.l10n();

    // 适用合约的选项直接使用接口枚举值，全部对应无适用合约筛选。
    showMSXCouponFilterSheet(
      context: context,
      title: l10n.coupon_center_filter_type_title,
      options: [
        MSXCouponFilterOption(
          key: allKey,
          label: l10n.coupon_center_coupon_all_type,
        ),
        for (final scope in MSXCouponContractScope.values)
          MSXCouponFilterOption(
            key: scope.value,
            label: scope.label(context),
          ),
      ],
      selectedKey: _selectedScope?.value ?? allKey,
      onSelect: (key) {
        if (!mounted) return;
        setState(() => _selectedScope = MSXCouponContractScope.fromString(key));
        _onRefresh();
      },
    );
  }

  Future<void> _getCouponTask(
    MSXCouponCenterCouponModel coupon, {
    bool activate = false,
  }) async {
    final session = _session;
    final id = coupon.couponDistributeRecordId;
    if (id == null || !_isCurrentSession(session) || _listSession != session) {
      return;
    }
    final request = ++_taskRequest;
    final listRequest = _listRequest;
    try {
      final task = await _repository.welfareCouponTask(id);
      if (task == null ||
          !_isCurrentSession(session) ||
          request != _taskRequest ||
          listRequest != _listRequest) {
        return;
      }
      if (activate) {
        final scope = coupon.contractScope;
        if (scope != null) _activeAction(task: task, scope: scope);
      } else {
        _showTask(coupon: coupon, task: task);
      }
    } catch (error) {
      debugPrint('[MyWelfare] task request failed: ${error.runtimeType}');
    }
  }

  void _clearList() {
    _refreshController.refreshCompleted();
    _refreshController.loadNoData();
    setState(() {
      _list = [];
      _isWaitingLoad = false;
      _loadFailed = false;
      _nextCursor = null;
      _listSession = null;
      _listScope = null;
    });
  }

  /// 数据请求
  Future<void> _getData({bool isRefresh = true}) async {
    final session = _session;
    if (!_isCurrentSession(session)) {
      _listRequest++;
      _requestPending = false;
      _clearList();
      return;
    }
    if (!isRefresh &&
        (_requestPending ||
            _nextCursor == null ||
            _listSession != session ||
            _listScope != _selectedScope)) {
      return;
    }
    if (isRefresh && _listSession != null && _listSession != session) {
      setState(() {
        _list = [];
        _nextCursor = null;
      });
    }
    final requestedScope = _selectedScope;
    final request = ++_listRequest;
    _requestPending = true;
    try {
      // 接口误返回其他市场或客户端不识别的券时，仍使用原始页游标翻页。
      var cursor = isRefresh ? null : _nextCursor;
      final seenCursors = {cursor};
      final items = <MSXCouponCenterCouponModel>[];
      do {
        final value = await _repository.welfareUserCoupon(
          id: cursor,
          status: widget.status,
          contractScope: requestedScope,
        );
        if (!mounted || request != _listRequest) return;
        if (!_isCurrentSession(session)) {
          _clearList();
          return;
        }
        if (value == null) throw StateError('Missing coupon page');
        final page = value.items?.whereType<MSXCouponCenterCouponModel>() ?? [];
        items.addAll(page.where((coupon) {
          if (requestedScope != null) {
            return coupon.contractScope == requestedScope;
          }
          return coupon.contractScope != null ||
              coupon.couponType == MSXCouponCenterType.futureExperience ||
              coupon.couponType == MSXCouponCenterType.deduction;
        }));
        final nextId = page.lastOrNull?.couponDistributeRecordId;
        cursor = value.hasNext == true &&
                nextId != null &&
                nextId.isNotEmpty &&
                seenCursors.add(nextId)
            ? nextId
            : null;
      } while (items.isEmpty && cursor != null);
      setState(() {
        _isWaitingLoad = false;
        _loadFailed = false;
        _listSession = session;
        _listScope = requestedScope;
        _list = isRefresh ? items : [..._list, ...items];
        _nextCursor = cursor;
      });
      if (widget.status == MSXCouponCenterCouponStatus.active &&
          items.any((coupon) =>
              coupon.contractScope == MSXCouponContractScope.rwa &&
              coupon.userCouponStatus == MSXCouponCenterCouponStatus.active &&
              coupon.couponDistributeRecordId?.isNotEmpty == true)) {
        unawaited(_prefetchRwaAccountStatus());
      }
      if (isRefresh) {
        _refreshController.refreshCompleted(resetFooterState: true);
      }
      if (_nextCursor == null) {
        _refreshController.loadNoData();
      } else if (!isRefresh) {
        _refreshController.loadComplete();
      }
    } catch (error) {
      debugPrint('[MyWelfare] list request failed: ${error.runtimeType}');
      if (!mounted || request != _listRequest) return;
      if (!_isCurrentSession(session)) {
        _clearList();
        return;
      }
      // 只有刷新失败且没有券可展示时才显示失败态；翻页失败保留已加载的券。
      setState(() {
        _isWaitingLoad = false;
        _loadFailed = isRefresh && _list.isEmpty;
      });
      if (isRefresh) {
        _refreshController.refreshFailed();
        if (_listScope != requestedScope) _refreshController.loadNoData();
      } else {
        _refreshController.loadFailed();
      }
    } finally {
      if (request == _listRequest) _requestPending = false;
    }
  }

  Future<void> _prefetchRwaAccountStatus() async {
    try {
      final account =
          MSXFuturesAccountRepository(MSXKlineMarketType.rwaFutures);
      await _loadRwaAccountStatus(account);
    } catch (error) {
      debugPrint(
          '[MyWelfare] RWA account prefetch failed: ${error.runtimeType}');
    }
  }

  Future<bool?> _loadRwaAccountStatus(MSXFuturesAccountRepository account) =>
      _rwaCouponAccountStatus.load(account.isOpen);

  void _showRedeemLoading() {
    if (_showingRedeemLoading) return;
    _showingRedeemLoading = true;
    MSXLoading.show(blockTouches: true);
  }

  void _dismissRedeemLoading() {
    if (!_showingRedeemLoading) return;
    _showingRedeemLoading = false;
    MSXLoading.dismiss(animation: false);
  }

  Future<void> _onCouponAction(
    MSXCouponCenterCouponModel coupon, {
    MSXCouponCenterCouponTaskModel? task,
  }) async {
    final scope = coupon.contractScope;
    final session = _session;
    if (scope == null ||
        !_isCurrentSession(session) ||
        _listSession != session ||
        !_list.contains(coupon)) {
      return;
    }
    final status = coupon.userCouponStatus;
    if (status == MSXCouponCenterCouponStatus.using) {
      goToFuturesTradeForCoupon(context, scope);
      return;
    }
    final id = coupon.couponDistributeRecordId;
    if (id == null ||
        id.isEmpty ||
        (status != MSXCouponCenterCouponStatus.init &&
            status != MSXCouponCenterCouponStatus.active)) {
      return;
    }

    final isRedeeming = status == MSXCouponCenterCouponStatus.active;
    if (isRedeeming) {
      if (_redeemPending) return;
      _redeemPending = true;
    }
    final beforeDialog = isRedeeming ? _dismissRedeemLoading : null;

    // 券面和规则弹窗共用对应市场的开户校验，忽略换账号或刷新前的结果。
    final listRequest = _listRequest;
    bool isCurrent() =>
        _isCurrentSession(session) && listRequest == _listRequest;
    bool canShowRedemption() =>
        isCurrent() && ModalRoute.isCurrentOf(context) != false;

    try {
      if (isRedeeming) _showRedeemLoading();
      final accountCheck = scope == MSXCouponContractScope.rwa
          ? ensureRwaFuturesAccount(
              context,
              loadAccountStatus: isRedeeming ? _loadRwaAccountStatus : null,
              onBeforeOpenDialog: beforeDialog,
            )
          : checkIsOpenFutures(
              context: context,
              onBeforeOpenDialog: beforeDialog,
            );
      final isOpen = await accountCheck;
      if (!isOpen || !isCurrent()) return;
      if (!isRedeeming) {
        if (task == null) {
          await _getCouponTask(coupon, activate: true);
        } else {
          _activeAction(task: task, scope: scope);
        }
        return;
      }
      if (!mounted || !canShowRedemption()) return;
      _showRedeemLoading();
      await showRedemptionInstructionsDialog(
        context: context,
        couponDistributeRecordId: id,
        balanceLowerLimit: coupon.balanceLowerLimit,
        currencyName: coupon.currency,
        onRefresh: _onRefresh,
        contractScope: scope,
        canShow: canShowRedemption,
        onBeforeDialog: _dismissRedeemLoading,
      );
    } finally {
      if (isRedeeming) {
        _redeemPending = false;
        _dismissRedeemLoading();
      }
    }
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (_list.isEmpty) {
      // 失败和空数据使用统一的状态视图，失败时提供刷新入口。
      return _loadFailed
          ? MSXStateView.error(context, onRetry: _retryLoad)
          : MSXStateView.empty(context);
    }
    final value = _list.elementAtOrNull(index);
    if (value != null) {
      return MSXCouponCenterCouponWidget(
        model: value,
        useAction: MSXEventFilter.throttle(
          _useThrottleKey,
          () => _onCouponAction(value),
        ),
        taskAction: MSXEventFilter.throttle(_taskThrottleKey, () {
          _getCouponTask(value);
        }),
      );
    } else {
      return null;
    }
  }

  /// 失败态点击刷新：回到加载占位后重新请求第一页。
  void _retryLoad() {
    setState(() {
      _isWaitingLoad = true;
      _loadFailed = false;
    });
    _getData();
  }

  /// 加载更多
  void _onLoading() {
    _getData(isRefresh: false);
  }

  /// 刷新
  void _onRefresh() {
    widget.onRefresh?.call(_selectedScope);
    _getData();
  }

  Widget _shimmerWidget() {
    return const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      child: Column(
        children: [
          MSXCouponCenterCouponShimmerWidget(),
          MSXCouponCenterCouponShimmerWidget(),
          MSXCouponCenterCouponShimmerWidget(),
          MSXCouponCenterCouponShimmerWidget(),
          MSXCouponCenterCouponShimmerWidget()
        ],
      ),
    );
  }

  void _showTask(
      {required MSXCouponCenterCouponModel coupon,
      required MSXCouponCenterCouponTaskModel task}) {
    final status =
        coupon.contractScope == null ? null : coupon.userCouponStatus;
    String positiveText = context.l10n().confirm;
    switch (status) {
      case MSXCouponCenterCouponStatus.init:
        positiveText = context.l10n().coupon_center_to_active;
        break;
      case MSXCouponCenterCouponStatus.active:
        positiveText = context.l10n().go_redeem;
        break;
      default:
        break;
    }
    showCouponRuleSheet(
      context,
      coupon: coupon,
      task: task,
      confirmTitle: positiveText,
      onConfirm: MSXEventFilter.throttle(_ruleDialogThrottleKey, () {
        Navigator.of(context).pop();
        if (status == MSXCouponCenterCouponStatus.init ||
            status == MSXCouponCenterCouponStatus.active) {
          _onCouponAction(coupon, task: task);
        }
      }),
    );
  }
}
