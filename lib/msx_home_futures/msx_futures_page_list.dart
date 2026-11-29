import 'package:msx/msx_home_futures/msx_futures_trade_announcements.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';
import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_balance_diagnostics.dart';
import 'package:msx/msx_home_futures/msx_services/msx_perpetual_funding_refresh.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_perpetual_funding_countdown.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_repository.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_preference.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_layout_preference.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_scope.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_position_scope.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_market_order_preflight.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_rwa_futures_action_guard.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_order_layout.dart';
import 'package:msx/msx_k_line/msx_controller/msx_trade_kline_layout_state.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';
import 'package:msx/msx_k_line/msx_widget/msx_trade_kline_slot.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_home_futures/msx_futures_config_recovery.dart';
import 'package:msx/msx_apis/msx_config/msx_market_config_load_gate.dart';
import 'package:msx/msx_home_futures/msx_futures_symbol_selector.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_unavailable_panel.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'dart:async';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_position_reconciler.dart';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_ws_repository.dart';
import 'package:msx/msx_apis/msx_futures_api_repository.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_user_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_rwa_contract_balance_refresh_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';
import 'package:msx/msx_futures/msx_services/msx_futures_account_startup_policy.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_form_widget.dart';
import 'package:msx/msx_futures/msx_dialog/msx_stopPL_settings_order_dialog.dart';
import 'package:msx/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_controller.dart';
import 'package:msx/msx_common/msx_request/msx_order_outcome.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_request.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_refresh_diagnostics.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_confirm_dialog.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_open_soon_widget.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_settlement_view.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_book_stack.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_unavailable_form.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_views/msx_futures_subsidy_view.dart';
import 'package:msx/msx_k_line/msx_controller/msx_mini_k_line_market_controller.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_widget/msx_mini_k_line_widget.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_manager/msx_account_request_guard.dart';
import 'package:msx/msx_notifications/msx_utils/msx_notification_popular_activity_utils.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_main_tips_warning_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_untils/msx_trade_page_banner_utils.dart';
import 'package:msx/msx_widgets/msx_trade_announcement_widget.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_widgets/msx_futures_banner.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_home_futures/msx_futures_current_delegation_page.dart';
import 'package:msx/msx_home_futures/msx_futures_position_page.dart';
import 'package:msx/msx_home_futures/msx_track/msx_futures_trade_tracker.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_header_market.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_form_stack.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_tab_widget.dart';

import 'msx_widgets/msx_futures_coupons_tab.dart';

/// 暂存被较大时间水位拒绝的消息，供同一在途 HTTP 证明原水位异常后复核。
class _MSXRejectedPositionUpdate {
  const _MSXRejectedPositionUpdate(this.position, this.observation);
  final MSXFuturesPositionModel position;
  final int observation;
}

/// WS 实时更新，HTTP 在完整、不回退且反映请求前提交状态的契约下全量对账。
class MSXFuturesPositionSnapshotGuard {
  int _revision = 0;
  int _websocketRevision = 0;
  int _websocketObservation = 0;
  // 每仓只保留有限的异常时间和候选，不引入本机时间阈值或永久增长的历史。
  final Map<String, Set<int>> _invalidatedWsTimes = {};
  final Map<String, List<_MSXRejectedPositionUpdate>> _rejectedWsCandidates = {};
  int _requestSequence = 0;
  int _appliedRequest = 0;
  // 显示状态与时间水位分开：HTTP 缺仓移除显示；后发 HTTP 可纠正水位，旧 WS 仍需校验。
  final Map<String, MSXFuturesPositionModel> _positions = {};
  final Map<String, MSXFuturesPositionModel> _latestPositionStates = {};
  final Map<String, int> _websocketRevisions = {};
  // 并发 HTTP 在缺仓应用前已发出的正仓快照不能借无删除时间恢复，后发对账可恢复。
  final Map<String, int> _absenceRequests = {};

  void invalidate() {
    _revision++;
    _invalidatedWsTimes.clear();
    _rejectedWsCandidates.clear();
    _positions.clear();
    _latestPositionStates.clear();
    _websocketRevisions.clear();
    _absenceRequests.clear();
  }

  /// 拒绝旧/重复消息与 HTTP 已否定的时间；异常水位下的较低时间消息可被在途 HTTP 复核。
  bool updateFromWebsocket(MSXFuturesPositionModel position) {
    final key = _key(position);
    final current = _latestPositionStates[key];
    final observation = ++_websocketObservation;
    final comparison = _compareUpdatedTime(position, 'websocket');
    if (_invalidatedWsTimes[key]?.contains(position.updatedTime) == true) {
      _logWebsocketDecision(position, 'reject', 'http-invalidated-time');
      return false;
    }
    if (comparison != null && comparison < 0) {
      // 先拒绝旧消息；若在途 HTTP 随后证明水位超前，再复核请求期间的有效候选。
      final candidates = _rejectedWsCandidates.putIfAbsent(key, () => []);
      candidates.removeWhere((candidate) =>
          candidate.position.updatedTime == position.updatedTime);
      final captured = MSXFuturesPositionModel.fromMap(position.toMap())
        ..diagnosticWsTraceId = position.diagnosticWsTraceId;
      candidates.add(_MSXRejectedPositionUpdate(captured, observation));
      if (candidates.length > 8) candidates.removeAt(0);
    }
    if (comparison != null && comparison <= 0) {
      _logWebsocketDecision(position, 'reject', comparison < 0 ? 'older' : 'equal');
      return false;
    }
    if (current != null && current.updatedTime == null &&
        position.updatedTime == null && mapEquals(current.toMap(), position.toMap())) {
      // 无时间的完全重复状态不算新变化，不能反复使在途 HTTP 的正确结果失效。
      _logWebsocketDecision(position, 'reject', 'duplicate-unversioned');
      return false;
    }
    final reopens = current != null && !_positions.containsKey(key);
    _latestPositionStates[key] = position;
    _websocketRevisions[key] = ++_websocketRevision;
    _absenceRequests.remove(key);
    if (position.positionSize.decimal > Decimal.zero) {
      _positions[key] = position;
    } else {
      _positions.remove(key);
    }
    _logWebsocketDecision(position, 'apply',
        position.positionSize.decimal <= Decimal.zero ? 'close' :
        reopens ? 'reopen' : 'open-or-update');
    return true;
  }

  Future<void> refresh({
    required Future<List<MSXFuturesPositionModel>> Function() fetch,
    required bool Function() isActive,
    required void Function(List<MSXFuturesPositionModel>) apply,
  }) async {
    final revision = _revision;
    final request = ++_requestSequence;
    final wsRevisionAtStart = _websocketRevision;
    final observationAtStart = _websocketObservation;
    final positions = await fetch();
    // 账号退出再登录、页面销毁，以及较晚 HTTP 已应用的情况均拒绝旧返回。
    if (revision != _revision || request < _appliedRequest || !isActive()) return;
    _appliedRequest = request;
    final snapshot = <String, MSXFuturesPositionModel>{
      for (final position in positions) _key(position): position,
    };
    final merged = <String, MSXFuturesPositionModel>{};
    final keys = {..._latestPositionStates.keys, ...snapshot.keys};
    for (final key in keys) {
      final incoming = snapshot[key];
      final current = _positions[key];
      final known = _latestPositionStates[key];
      final changedDuringRequest = (_websocketRevisions[key] ?? 0) > wsRevisionAtStart;
      final comparison = incoming == null ? null : _compareUpdatedTime(incoming, 'http');
      MSXFuturesPositionModel? selected;
      String decision;
      // 请求前状态由读新 HTTP 接管，即使 HTTP 时间更小也不能被异常 WS 水位永久拦截。
      // 只有请求期间接受的新 WS 需要保护；HTTP 有明确更新的时间时仍可覆盖它。
      if (changedDuringRequest && (comparison == null || comparison <= 0)) {
        selected = current;
        decision = 'keep-ws-during-request';
      } else {
        selected = incoming;
        decision = incoming == null ? 'http-absent' :
            comparison != null && comparison > 0 ? 'use-newer-http' : 'use-http';
        if (!changedDuringRequest && comparison != null && comparison < 0) {
          final invalidTimes = _invalidatedWsTimes.putIfAbsent(key, () => <int>{});
          invalidTimes.add(known!.updatedTime!);
          if (invalidTimes.length > 8) invalidTimes.remove(invalidTimes.first);
          MSXFuturesRefreshDiagnostics.log('position.http.time-ahead-corrected', {
            'key': key,
            'request': request,
            'wsTrace': known.diagnosticWsTraceId,
            'currentUpdatedTime': known.updatedTime,
            'httpUpdatedTime': incoming!.updatedTime,
            'currentSize': known.positionSize,
            'httpSize': incoming.positionSize,
            'decision': 'use-http',
          });
          // HTTP 提供较低但可信的时间后，重新接纳期间被异常大时间误拒绝的真实新 WS。
          // 请求前候选和不晚于 HTTP 的旧消息都不能在复核中恢复。
          _MSXRejectedPositionUpdate? newest;
          for (final candidate in _rejectedWsCandidates[key] ?? <_MSXRejectedPositionUpdate>[]) {
            final time = candidate.position.updatedTime!;
            if (candidate.observation > observationAtStart &&
                time > incoming.updatedTime! && !invalidTimes.contains(time) &&
                (newest == null || time > newest.position.updatedTime!)) {
              newest = candidate;
            }
          }
          if (newest != null) {
            selected = newest.position;
            _websocketRevisions[key] = ++_websocketRevision;
            _absenceRequests.remove(key);
            decision = 'use-ws-after-http-rebase';
            MSXFuturesRefreshDiagnostics.log('position.websocket.revalidated-after-http', {
              'key': key, 'request': request,
              'wsTrace': selected.diagnosticWsTraceId,
              'updatedTime': selected.updatedTime,
              'httpUpdatedTime': incoming.updatedTime,
              'positionSize': selected.positionSize,
              'decision': decision,
            });
          }
        }
      }
      final absenceRequest = _absenceRequests[key];
      if (selected != null && selected.positionSize.decimal > Decimal.zero &&
          current == null && absenceRequest != null && request <= absenceRequest) {
        selected = null;
        decision = 'wait-post-absence-http';
      }
      if (selected != null) {
        if (identical(selected, incoming) && incoming!.updatedTime != null) {
          // 服务端真实时间追上后解除旧隔离，不能永久屏蔽未来合法消息。
          _invalidatedWsTimes[key]?.removeWhere((time) => time <= incoming.updatedTime!);
        }
        _latestPositionStates[key] = selected;
        _absenceRequests.remove(key);
        if (selected.positionSize.decimal > Decimal.zero) merged[key] = selected;
      } else if (incoming == null && !changedDuringRequest &&
          (current != null || absenceRequest != null)) {
        _absenceRequests[key] = _requestSequence;
      }
      MSXFuturesRefreshDiagnostics.log('position.snapshot.merge', {
        'key': key,
        'request': request,
        'wsTrace': known?.diagnosticWsTraceId,
        'httpSize': incoming?.positionSize ?? 'absent',
        'selectedSize': selected?.positionSize ?? 'absent',
        'wsDuringRequest': changedDuringRequest,
        'decision': decision,
      });
    }
    _positions
      ..clear()
      ..addAll(merged);
    apply(merged.values.toList());
  }

  /// 只比较双方有效时间，缺时间明确回退到请求期间的 WS 版本判断。
  int? _compareUpdatedTime(MSXFuturesPositionModel incoming, String source) {
    final key = _key(incoming);
    final currentTime = _latestPositionStates[key]?.updatedTime;
    final incomingTime = incoming.updatedTime;
    final comparable = currentTime != null && currentTime > 0 &&
        incomingTime != null && incomingTime > 0;
    final comparison = comparable ? incomingTime.compareTo(currentTime) : null;
    MSXFuturesRefreshDiagnostics.log('position.updated-time.compare', {
      'source': source,
      'wsTrace': incoming.diagnosticWsTraceId,
      'currentWsTrace': _latestPositionStates[key]?.diagnosticWsTraceId,
      'key': key,
      'positionSize': incoming.positionSize,
      'currentPositionSize': _latestPositionStates[key]?.positionSize,
      'wasClosed': _latestPositionStates.containsKey(key) && !_positions.containsKey(key),
      'incomingUpdatedTime': incomingTime,
      'currentUpdatedTime': currentTime,
      'comparison': comparison == null ? 'unknown' :
          comparison > 0 ? 'newer' : comparison < 0 ? 'older' : 'equal',
      'decision': comparison == null ? 'fallback' :
          comparison > 0 ? 'use-incoming' : 'keep-current',
    });
    return comparison;
  }

  void _logWebsocketDecision(MSXFuturesPositionModel position,
      String decision, String reason) {
    MSXFuturesRefreshDiagnostics.log('position.websocket.decision', {
      'wsTrace': position.diagnosticWsTraceId,
      ...MSXFuturesRefreshDiagnostics.positionIdentityMetadata(position.toMap()),
      'updatedTime': position.updatedTime,
      'decision': decision,
      'reason': reason,
    });
  }

  // 同一状态对象只服务一个市场和账号代次，口袋与方向必须独立更新。
  static String _key(MSXFuturesPositionModel position) =>
      futuresPositionKey(position);
}

/// 已校验的张数原样序列化，禁止提交时静默截断或补足一张。
String formatFuturesOrderQuantity(Decimal zhang) =>
    MSXFuturesOrderQuantity.serialize(zhang);

class MSXJCHomeFuturesPageList extends ConsumerStatefulWidget {
  const MSXJCHomeFuturesPageList({
    super.key,
    required this.coinType,
    required this.openFuturesDrawer,
    required this.symbolChangeController,
  });

  // 币种类型
  final MSXKlineMarketType coinType;

  // 左边的菜单栏
  final ValueChanged<MSXKlineMarketType> openFuturesDrawer;

  // 顶部菜单栏
  final MSXSymbolChangeController symbolChangeController;

  @override
  ConsumerState<MSXJCHomeFuturesPageList> createState() =>
      MSX_JCHomeFuturesPageListState();
}

/// 页面子widget获取coinType
class MSXJCHomeFuturesPageState extends InheritedWidget {
  const MSXJCHomeFuturesPageState(
      {super.key, required this.coinType, required Widget child})
      : super(child: child);

  ///
  final MSXKlineMarketType coinType;

  /// 创建of方法从子树中的widget获取共享数据
  static MSXJCHomeFuturesPageState? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MSXJCHomeFuturesPageState>();
  }

  @override
  bool updateShouldNotify(covariant MSXJCHomeFuturesPageState oldWidget) {
    return coinType != oldWidget.coinType;
  }
}

class MSX_JCHomeFuturesPageListState
    extends ConsumerState<MSXJCHomeFuturesPageList>
    with
        // SingleTickerProviderStateMixin,
        TickerProviderStateMixin,
        LifecycleAware,
        LifecycleMixin
    implements
        MSXFuturesUserListener,
        MSXFuturesHomeListener {
  // 结算时间定时器
  Timer? _settleTimer;
  final _fundingRefresh = MSXPerpetualFundingRefreshCoordinator();

  // 用户ws数据
  MSXFuturesUserRepository? _futuresUserRepository;

  // 非用户ws数据
  MSXFuturesHomeWSRepository? _futuresHomeWs;

  // 刷新组件
  RefreshController? _refreshController;
  ScrollController? _scrollController;

  // 顶部菜单栏
  late TabController _tabController;

  // 是否选择了止盈止损
  late bool _isSelectedTpSl = false;

  // 是否选择了激活价格
  late bool _isSelectedActivatePrice = false;

  // 侧边栏交易对
  late MSXSymbolChangeController _symbolChangeController;

  // 小K线
  MSXMiniKlineMarketController? _miniKlineController;

  // 交易对数据model
  MSXFuturesSymbolModel? _symbolM;

  // 接口
  MSXFuturesRepository? _apiServer;

  // 获取自选的
  MSXFuturesQuotaRepo? _quotaServer;

  // 获取自选的
  MSXInvitationRepository? _invitationRepository;

  // 现货
  MSXSpotRepository? _spotRepository;

  // 状态通知中心
  MSXFuturesSateNotifier get _stateNotifier {
    return ref.read(futuresStateProvider(type: widget.coinType).notifier);
  }

  // 获取维护提示的接口数据
  MSXSpotTradeRepository? _spotTradeRepository;

  // 获取本地缓存

  // 头部的网络和系统提示
  MSXJCFuturesTopViewType _topViewType = MSXJCFuturesTopViewType.none;

  // 维护提示
  MSXMaintenanceTips? _maintenanceTips;

  // 开仓和平仓的选中状态
  late MSXPositionDirection _orderSide = MSXPositionDirection.OPEN;

  // 是否交割结算中
  late bool _isInSettlement = false;

  // 是否显示禁止开仓提示
  late bool _isShowForbid = false;

  // 是否开仓
  late bool _isOpenSoon = true;

  // 当前系统时间
  late int _currentTime = 0;

  // 开盘时间
  late int _openTime = 0;

  // 获取点击k线填充价格
  late bool _canClickInputPrice = false;

  // 交易页展示K线图表
  MSXTradeKlinePreference? _miniKlinePreference;
  final _miniKlineLayout = MSXTradeKlineLayoutState();

  void _onMiniKlinePreferenceChanged() {
    if (!mounted) return;
    setState(() => _miniKlineLayout.applySavedPosition(
        MSXTradeKlinePreference.instance.value));
  }

  MSXJCMiniKlinePosition get _jcMiniKlinePosition => _miniKlineLayout.position;
  bool get miniKlineExpand => _miniKlineLayout.expanded;
  set miniKlineExpand(bool value) => _miniKlineLayout.setExpanded(value);

  // 交易对
  String get _symbol {
    String? symbol = _symbolM?.symbol;
    if (symbol.isNullOrEmpty || symbol == null) {
      if (widget.coinType == MSXKlineMarketType.rwaFutures) return '';
      symbol = widget.coinType.isUBased ? "btc_usdt" : "btc_usd";
    }
    return symbol;
  }

  var _acivityList = <MSXNotificationPopularActivityModel>[];
  bool _announcementEntryPrepared = false;
  List<MSXHomeBannerModel> bannerList = [];

  //
  int _tabIndex = 0;
  int _couponTabRefreshVersion = 0;
  bool _refreshCouponsOnReturn = false;

  // 是否显示可用体验金券
  bool _isShowValidCoupons = false;

  // 页面级偏好与确认弹窗共享；兼容旧下单参数时只镜像当前标的服务端已保存状态。
  late final _feeDeductionController = MSXFeeDeductionController(
    source: MSXFeeDeductionRepository(), accountIdentity: _currentAccountIdentity,
  )..addListener(_onFeeDeductionChanged);

  void _onFeeDeductionChanged() {
    if (!mounted) return;
    final overview =
        _feeDeductionController.visible ? _feeDeductionController.overview : null;
    ref.read(msxFeeDeductionProvider(widget.coinType).notifier).state =
        overview?.enabled == true;
    ref.read(msxFeeDiscountPercentProvider(widget.coinType).notifier).state =
        double.tryParse(overview?.discountPercent ?? '') ?? 0;
  }

  bool get _useMsxFee => ref.read(msxFeeDeductionProvider(widget.coinType));

  // 是否显示合约补贴计划
  bool _isShowFutureSubsidy = false;

  // 用户信息
  MSXUserInfoManager? _userInfoManager;

  // 是否登录
  bool get _isLogin => isUserLoggedIn;

  /// 保留账户门禁，允许页面回归在隔离原生/网络初始化时提供同一登录态来源。
  @protected
  bool get isUserLoggedIn => _userInfoManager?.isLogin() ?? false;

  // RWA 行情可公开浏览，余额、持仓、委托和私有订阅只在开户确认后加载。
  bool get _canLoadAccountData => canLoadFuturesAccountData(
      market: widget.coinType,
      loggedIn: _isLogin,
      opened: ref.read(openFutureProvider).isOpenFor(widget.coinType));

  // 是否是主账户
  bool get _isMasterAccount {
    return _userInfoManager?.isMasterAccount() ?? false;
  }

  // 收到登录成功的事件后, 会先弹窗通行秘钥, 需要延迟判断是否开通合约
  bool _needValidOpen = false;

  // 是否为路由打开交易对
  bool _isRouteOpenSymbol = false;

  // 是否显示市场提示内容
  bool _isShowMarketTips = true;

  // 当为 true 时，_loadSymbolModel 仅更新本地状态，不触发符号级网络请求与订阅
  bool _suppressSymbolAutoFetch = false;

  // Provider 订阅句柄（使用全局 kGlobalRef.listen 在 init 中注册）
  var _subOpenFuture;
  var _subMarketSymbolM;
  var _subMarketAllPositionList;
  var _subGetHttpPositions;
  var _subCouponNum;
  var _subIsShowLiqPrice;
  var _subIsEnabledProfitLoss;
  var _subHideOtherSymbol;
  var _subRefreshEntrustData;

  // 委托列表请求序号：撤单后的新请求返回后，忽略更早的旧请求结果。
  int _entrustFetchGeneration = 0;
  final _orderEventRevision = <MSXFuturesEntrustTabType, int>{};
  int _tickerFetchGeneration = 0;
  int _allLeverFetchGeneration = 0;
  final Set<String> _positionTickerRequests = {};
  bool _loadingPublicQuoteCatalogs = false;
  // 两种市场的详情/列表共用在途槽；WS 或结算信号使更早的 HTTP 快照失效。
  int _balanceRevision = 0;
  int _balanceWsCount = 0;
  int _balanceFetchGeneration = 0;
  Timer? _balanceRefreshTimer;
  Timer? _balanceConfirmationTimer;
  Object? _balanceScheduledContext;
  int? _balanceConfirmationWsStartCount;
  Future<void>? _balanceRequest;
  Object? _balanceRequestKey;
  bool _balanceRefreshPending = false;
  bool _balanceListPending = false;
  StreamSubscription<MSXRwaContractBalanceRefreshEvent>? _rwaBalanceSubscription;
  String? _tickerRequestKey;
  Future<void>? _tickerRequest;
  String? _tradeRequestKey;
  Future<void>? _tradeRequest;
  Timer? _entrustPollTimer;
  late final _positionPolling = MSXFuturesPositionPolling(
    refresh: () => _fetchAllPositionList(trigger: 'poll-5s'),
    isActive: () => mounted && _canLoadAccountData,
  );
  bool _entrustRequesting = false;
  bool _entrustRefreshPending = false;
  String? _entrustPendingFlowTraceId;
  bool _positionRequesting = false;
  bool _positionRefreshPending = false;
  String? _positionPendingFlowTraceId;
  // 用本地接收序号标记 WS/HTTP 到达顺序，检测 HTTP 请求期间是否发生过更新。
  int _positionWsRevision = 0;
  DateTime? _lastPositionWsAt;
  // 页面、杠杆和保证金入口共用同一份保护，避免旁路 HTTP 恢复已平仓数据。
  MSXFuturesPositionSnapshotGuard get _positionSnapshotGuard =>
      _stateNotifier.positionSnapshotGuard;
  late final _positionReconciler = MSXFuturesPositionReconciler(
    refresh: () async {
      if (!mounted || !_canLoadAccountData) return;
      try {
        await _fetchAllPositionList(trigger: 'close-event-reconcile');
      } catch (error) {
        MSXFuturesRefreshDiagnostics.log('position.reconcile.error', {
          'errorType': error.runtimeType,
        });
      }
    },
  );
  final _accountRequestGuard = MSXAccountRequestGuard();
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;
  StreamSubscription<MSXUserInfoUpdateEvent>? _userInfoUpdateSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final _configRecovery = MSXFuturesConfigRecovery();
  final _configLoadGate = MSXMarketConfigLoadGate();

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  /// build
  @override
  Widget build(BuildContext context) {
    // ref.listen 已迁移到 initState 中通过 kGlobalRef.listen 注册
    _trackLoadTime();

    return MSXJCHomeFuturesPageState(
      coinType: widget.coinType,
      child: GestureDetector(
        child: Container(
          // padding: const EdgeInsets.only(top: 0),
          color: context.cvColors().bgFirst,
          child: _getBody(),
        ),
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        onPanDown: (_) {
          FocusManager.instance.primaryFocus?.unfocus();
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    final pageTypes = visibleFuturesPages(
      MSXJCFuturesPageType.none.defaultSort,
    );
    _tabController = TabController(length: pageTypes.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _tabIndex = _tabController.index;
      });
    });
    initializeTradingPage();
  }

  void _refreshCouponTab() => setState(() => _couponTabRefreshVersion++);

  @protected
  void initializeTradingPage() {
    // 首次构建使用当前偏好，缓存页面则通过同一个通知源实时更新。
    _miniKlineLayout.applySavedPosition(MSXTradeKlinePreference.instance.value);
    _miniKlinePreference = MSXTradeKlinePreference.instance;
    _miniKlinePreference!.addListener(_onMiniKlinePreferenceChanged);
    _acivityList = MSXFuturesTradeAnnouncements.instance.snapshot();
    unawaited(MSXFuturesTradeAnnouncements.instance.prefetch());
    _initData();
    _accountRequestGuard.updateIdentity(_currentAccountIdentity());
    _initAddListeners();
    _initRefListeners();
    // 分阶段加载：先确定 symbol，再并行拉取其余数据
    _initPageData();

    /// 获取本地是否支持止盈止损
    _getPLStatus();
  }

  /// 分阶段加载入口：
  /// 阶段A（串行）：确定/加载 symbolM
  /// 阶段B（并行）：基于 symbolM 的符号级接口 + 全量/用户态数据
  // RWA 首次进入/重新选中时复用首页的有效目录；显式重试才跳过缓存。
  // 普通合约保留原有初始化刷新策略，配置未就绪时仍禁止启动后续行情请求。
  Future<void> _initPageData({bool forceConfigRefresh = false}) => _configRecovery.run(
    isActive: () => mounted,
    hasUsableConfig: () => _hasUsableConfig,
    loadConfig: () async {
      try {
        _suppressSymbolAutoFetch = true;
        await _refreshAllSymbolList(
          noCache: shouldRefreshFuturesDirectory(
            widget.coinType,
            forceRefresh: forceConfigRefresh,
          ),
        );
      } finally {
        _suppressSymbolAutoFetch = false;
      }
    },
    onReady: loadConfiguredMarketData,
  );

  /// 配置完成后的请求边界，供页面测试隔离网络和账户订阅，恢复时序仍由页面负责。
  @protected
  void loadConfiguredMarketData() => _runPhaseBParallelFetches();

  /// 外层交易 Tab 重新选中 RWA 合约时刷新配置和依赖当前币对的数据。
  void refreshRwaPageConfig() {
    _getBannerList();
    _fetchBannerAd();
    if (widget.coinType == MSXKlineMarketType.rwaFutures) {
      _initPageData();
    }
  }

  /// 显式选中保活合约 Tab 时补刷抵扣概览与公开轮播图，避免嵌套生命周期漏发；同时重新尝试开户。
  void validateAccountOnTradeTabSelected() {
    if (!mounted) return;
    _getBannerList();
    _fetchBannerAd();
    _fetchTradeDeductionFee();
    widget.coinType.setIsRefuseOpenFuture(false);
    _validOpenFutures();
  }

  /// 底部资产页返回交易时主动补刷，复用划转通知的合并窗口与在途请求保护。
  void refreshRwaBalanceOnReturn() {
    if (!mounted || widget.coinType != MSXKlineMarketType.rwaFutures || !_isLogin) return;
    MSXFuturesRefreshDiagnostics.log('balance.refresh.trade-return', {
      'market': widget.coinType.name,
    });
    _scheduleRwaBalanceRefresh();
  }

  /// 阶段B：在 symbolM 确定后并行触发网络请求，降低首屏等待时间
  void _runPhaseBParallelFetches() {
    if (!mounted || !_hasUsableConfig) return;
    _checkIsOpen();
    _fetchStepRate();
    _fetchFundRate();
    _fetchIndexPrice();
    _fetchMarkPrice();
    _fetchTicker();
    _getMainTipsData();
    _fetchMarketTipsConfig();
    _fetchPositionAdlList();
    _fetchSymbolLeverList();
    _fetchCoinBalance();
    _getOptionalList();
    // 启动 symbol 订阅
    _futuresHomeWs?.startSymbolFollow(symbol: _symbol);

    // 全量市场/配置（可后台并行）
    unawaited(_loadPublicQuoteCatalogs());
    _fetchAllCoinTicker();
    _fetchAllIndexPrice();
    _fetchAllMarkPrice();
    refreshLeverageBrackets();

    // 用户态（需登录）
    if (_isLogin) {
      _fetchUserBalance();
      _fetchAllPositionList(trigger: 'initial-load');
      _startPositionPolling();
      _fetchAllEntrustList(trigger: 'initial-load');
      _startEntrustPolling();
      _getProfileInfo();
      _fetchUserBonusConfig();
      _fetchUserValidCoupon();
      _fetchTradeDeductionFee();
    }

    // 其他（登录与未登录态均拉取轮播图与合约广告）
    _fetchBannerAd();
    _getBannerList();
    _getPowerInfo();
    _getOpenFutures();
    _validOpenFutures();
  }

  void _initData() {
    // 本地数据
    // _localDataStore = LocalDataStore();
    // 用户信息
    _userInfoManager = MSXUserInfoManager();
    // 现货
    _spotRepository = MSXSpotRepository();
    //
    _invitationRepository = MSXInvitationRepository();
    // 交易
    _quotaServer = MSXFuturesQuotaRepo();
    // 刷新
    _refreshController = RefreshController(initialRefresh: false);
    // 小K线
    _miniKlineController = MSXMiniKlineMarketController();
    // 交易
    _spotTradeRepository = MSXSpotTradeRepository();

    // 用户ws数据
    _futuresUserRepository = MSXFuturesUserRepository(
        onUserTrade: didReceiveFuturesUserTradeData,
        type: widget.coinType, delegate: this,
        onUserConnectionRestored: _restoreFuturesUserSnapshot);
    // 非用户ws数据
    _futuresHomeWs =
        MSXFuturesHomeWSRepository(type: widget.coinType, delegate: this);
    // 接口数据
    _apiServer = MSXFuturesRepository(type: widget.coinType);

    _scrollController = ScrollController();
  }

  /// 合约使用自己的概览；模拟、预测等不在本次接入范围，不能回退读取现货配置。
  void _fetchTradeDeductionFee() {
    final productLine = futuresFeeDeductionProductLine(widget.coinType);
    final symbol = _symbolM;
    _feeDeductionController.load(productLine == null ||
        !_isLogin || symbol == null || symbol.id <= 0 ? null
        : MSXFeeDeductionTarget(
            productLine: productLine,
            symbolId: '${symbol.id}', symbol: symbol.symbol,
            displayName: (symbol.pair.isNotEmpty ? symbol.pair : symbol.symbol)
                .replaceAll('_', '').toUpperCase(),
            scope: widget.coinType.name,
            underlyingType: widget.coinType.isCoinMode ? 'COIN_BASED' : 'U_BASED',
          ));
  }

  /// 获取本地止盈止损状态
  void _getPLStatus() {
    if (widget.coinType == MSXKlineMarketType.uType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseUType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseUType);
      bool result = value ?? false;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else if (widget.coinType == MSXKlineMarketType.cType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseCType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseCType);
      bool result = value ?? false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else if (widget.coinType == MSXKlineMarketType.simUType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseSimUType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseSimUType);
      bool result = value ?? false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else if (widget.coinType == MSXKlineMarketType.simCType) {
      // _localDataStore!.getBool(kJCFuturesTpSlBoxChooseSimCType).then((value) {
      //   bool result = value ?? false;
      //   _stateNotifier.updateIsEnabledProfitLoss(result);
      // });

      final value = MSXMMKVUtil.getBool(kJCFuturesTpSlBoxChooseSimCType);
      bool result = value ?? false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(result);
        }
      });
    } else {
      // _stateNotifier.updateIsEnabledProfitLoss(false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _stateNotifier.updateIsEnabledProfitLoss(false);
        }
      });
    }
  }

  @override
  void dispose() {
    _feeDeductionController.removeListener(_onFeeDeductionChanged);
    _feeDeductionController.dispose();
    _connectivitySubscription?.cancel();
    _miniKlinePreference?.removeListener(_onMiniKlinePreferenceChanged);
    _cancelTimer();
    _entrustPollTimer?.cancel();
    _positionPolling.cancel();
    _positionReconciler.cancel();
    _loginStatusSubscription?.cancel();
    _userInfoUpdateSubscription?.cancel();
    _rwaBalanceSubscription?.cancel();
    _cancelBalanceRefresh();
    _futuresUserRepository?.dispose();
    _futuresHomeWs?.dispose();
    _tabController.dispose();
    _scrollController?.dispose();
    // 释放 Provider 订阅
    _subOpenFuture?.close();
    _subMarketSymbolM?.close();
    _subMarketAllPositionList?.close();
    _subGetHttpPositions?.close();
    _subCouponNum?.close();
    _subIsShowLiqPrice?.close();
    _subIsEnabledProfitLoss?.close();
    _subHideOtherSymbol?.close();
    _subRefreshEntrustData?.close();
    super.dispose();
  }

  /// 将原先 build 中的 ref.listen
  void _initRefListeners() {
    // RWA 只响应自己的开户结果，成功后恢复账户订阅并刷新交易数据。
    _subOpenFuture = ref.listenManual(
        openFutureProvider.select((v) => v.isOpenFor(widget.coinType)),
        (previous, next) {
      // 开通合约后刷新数据
      if (previous != true && next == true) {
        _futuresUserRepository?.startUserFollow();
        _loadDataOfAllSymbols();
        _refreshAllSymbolList();
        if (widget.coinType == MSXKlineMarketType.rwaFutures) {
          _fetchStepRate();
          _fetchPositionAdlList();
          _fetchUserValidCoupon();
          ref.read(leverModelProvider(widget.coinType).notifier).getLeverageMode();
        }
      }
    }, fireImmediately: false);

    _subMarketSymbolM = ref.listenManual(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.symbolM), (previous, next) {
      _startTimer();
    }, fireImmediately: false);

    _subMarketAllPositionList = ref.listenManual(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.allPositionList), (previous, next) {
      final symbolList = next.map((e) => e.symbol).toList();
      _futuresHomeWs?.startAllPositionFollow(symbolList: symbolList);
      _refreshMissingPositionPrices();
    }, fireImmediately: false);

    _subGetHttpPositions =
        ref.listenManual(getHttpPositionsProvoider, (previous, next) {
      if (next == true) {
        _fetchAllPositionList(trigger: 'provider-position-refresh');
      }
    }, fireImmediately: false);

    _subCouponNum = ref.listenManual(couponNumProvider, (previous, next) {
      if (next == true) {
        Future.delayed(const Duration(seconds: 1)).then((value) {
          _fetchUserValidCoupon();
          _fetchUserBonusConfig();
        });
      }
    }, fireImmediately: false);

    _subIsShowLiqPrice = ref.listenManual(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.isShowLiqPrice), (previous, next) {
      if (!mounted) return;
      setState(() {});
    }, fireImmediately: false);

    _subIsEnabledProfitLoss = ref.listenManual(
        futuresStateProvider(type: widget.coinType)
            .select((v) => v.isEnabledProfitLoss), (previous, next) {
      if (!mounted) return;
      setState(() {
        _isSelectedTpSl = next;
      });
    }, fireImmediately: false);

    _subHideOtherSymbol =
        ref.listenManual(hideOtherSymbolProvider, (previous, next) {
      _fetchAllPositionList(trigger: 'hide-other-symbol-change');
    }, fireImmediately: false);

    _subRefreshEntrustData = ref.listenManual(
        refreshPositionDataProvoider, (previous, next) {
      if (next == true && _isLogin) {
        _fetchAllEntrustList(trigger: 'provider-entrust-refresh');
      }
    }, fireImmediately: false);
  }

  /// 在切换入口同步应用已取得的公告，当前访问不接收网络回调造成的插入。
  void prepareAnnouncementsForEntry() {
    if (!mounted || _announcementEntryPrepared) return;
    _announcementEntryPrepared = true;
    setState(() {
      _acivityList = MSXFuturesTradeAnnouncements.instance.snapshot();
    });
    unawaited(MSXFuturesTradeAnnouncements.instance.prefetch());
  }

  int _bannerRequestSeq = 0;

  /// 获取热门活动
  void _getBannerList() {
    final int seq = ++_bannerRequestSeq;
    MSXTradePageBannerUtils().getBannerList(2).then((value) {
      if (!mounted || seq != _bannerRequestSeq) return;
      setState(() {
        bannerList = value ?? [];
      });
    }).onError((error, stackTrace) {
      logger.w('Futures _getBannerList failed: $error');
    });
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXFuturesTradeTracker.trackFuturesStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        pageId: 'USDT_M_futures',
      );
      _visibleTimestamp = null;
    }
  }

  void _trackLoadTime() {
    // 仅上报一次加载时长
    if (!_hasReportedLoadTime &&
        _visibleTimestamp != null &&
        _symbolM != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXFuturesTradeTracker.trackFuturesLoadTime(
        pageId: 'USDT_M_futures',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible || event == LifecycleEvent.active) {
      // 路由返回会在 Navigator 构建期间同步分发生命周期事件，此时不能更新 Provider。
      scheduleMicrotask(() {
        if (!mounted ||
            currentLifecycleState == LifecycleEvent.invisible ||
            currentLifecycleState == LifecycleEvent.pop) {
          return;
        }
        _resumeTradingPage(event);
      });
    } else if (event == LifecycleEvent.invisible) {
      _refreshCouponsOnReturn = true;
      _announcementEntryPrepared = false;
      if (_symbol.isEmpty) return;
      _trackStayTime();
      // 生命周期可能在 dispose 期间分发。仍需用全局 Provider 读取持仓以停止订阅。
      final allPositionList = kGlobalRef
          .read(futuresStateProvider(type: widget.coinType))
          .allPositionList;
      final symbolList = allPositionList.map((e) => e.symbol).toList();
      _stopAllFollow(symbolList: symbolList);
    }
  }

  void _resumeTradingPage(LifecycleEvent event) {
    final becameVisible = event == LifecycleEvent.visible;
    // 即使行情配置尚未加载，仍需恢复布局及公开轮播图。
    if (becameVisible) {
      // 首次挂载由卡券列表自行加载，只有页面离开后再显示才通知已挂载的列表。
      if (_refreshCouponsOnReturn) {
        _refreshCouponsOnReturn = false;
        final pages = visibleFuturesPages(
            ref.read(futuresStateProvider(type: widget.coinType)).futuresPageTypes);
        if (_hasUsableConfig &&
            pages.indexOf(MSXJCFuturesPageType.coupons) == _tabIndex) {
          _refreshCouponTab();
        }
      }
      _refreshMiniKlineLayout();
      WidgetsBinding.instance.ensureVisualUpdate();
      _getBannerList();
      _fetchBannerAd();
    }
    if (_symbol.isNullOrEmpty) return;
    _fetchTradeDeductionFee();

    if (becameVisible) {
      _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
      _localAllDataStore();

      // 从后台返回时恢复持仓订阅。
      _dealPositionList();
      MSXEventsTrackUtil.track(eventContractDetailsPageView, properties: {
        'contract_name': _symbol,
        'contract_type': 'USDT本位',
      });
      if (widget.coinType.accountAssetType != null) {
        unawaited(_fetchAllEntrustList(trigger: 'resume-visible'));
      }
      _validOpenFutures();
      _announcementEntryPrepared = true;
      _fetchUserBalance();
      _fetchLatestTrades();
      if (widget.coinType == MSXKlineMarketType.rwaFutures) _fetchTicker();
      _fetchUserValidCoupon();
      MSXUserBehaviorTracker().trackPageView('合约主页面显示');
    } else {
      _fetchLatestTrades();
      _refreshMissingPositionPrices();
      if (widget.coinType == MSXKlineMarketType.rwaFutures) {
        _fetchTicker();
        // 划转页返回时可能只触发 active，仍需刷新余额详情。
        _fetchCoinBalance();
      }
    }
  }

  // 开始所有的订阅
  void _startAllFollow({required List<String> symbolList}) {
    if (_canLoadAccountData) {
      _futuresUserRepository?.startUserFollow();
    }
    _futuresHomeWs?.removeListener();
    _futuresHomeWs?.addListener();
    _futuresHomeWs?.startSymbolFollow(symbol: _symbol);
    _futuresHomeWs?.startAllPositionFollow(symbolList: symbolList);
  }

  // 停止所有的订阅
  void _stopAllFollow({required List<String> symbolList}) {
    if (_isLogin) {
      _futuresUserRepository?.stopUserFollow();
    }
    _futuresHomeWs?.removeListener();
    _futuresHomeWs?.stopSymbolFollow(symbol: _symbol);
    _futuresHomeWs?.stopAllPositionFollow(list: symbolList);
  }

  /// 所有的监听 写在 initState
  void _initAddListeners() {
    // 划转可从资产页发起，成功通知直接刷新已保留的 RWA 面板，不依赖嵌套 Tab 生命周期。
    if (widget.coinType == MSXKlineMarketType.rwaFutures) {
      _rwaBalanceSubscription = eventBus
          .on<MSXRwaContractBalanceRefreshEvent>()
          .listen((_) => _scheduleRwaBalanceRefresh());
    }
    /// 监听网络变化
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      if (!mounted) return;
      final ConnectivityResult result = results.isNotEmpty
          ? results.firstWhere(
              (result) => result != ConnectivityResult.none,
              orElse: () => ConnectivityResult.none,
            )
          : ConnectivityResult.none;
      _updateTopViewType(connectivityResult: result);
      // RWA 首次弱网失败时尚无币对；恢复连接先补配置，不能直接用空币对刷行情。
      if (widget.coinType == MSXKlineMarketType.rwaFutures &&
          result != ConnectivityResult.none && !_hasUsableConfig) {
        _initPageData(forceConfigRefresh: true);
      }
    });
    Connectivity()
        .checkConnectivity()
        .then(((List<ConnectivityResult> results) {
      if (!mounted) return;
      final ConnectivityResult result = results.isNotEmpty
          ? results.firstWhere(
              (result) => result != ConnectivityResult.none,
              orElse: () => ConnectivityResult.none,
            )
          : ConnectivityResult.none;
      _updateTopViewType(connectivityResult: result);
    }));
    eventBus.on<MSXCollectEvent>().listen((event) {
      // 自选变更按市场刷新，接收行情和 K 线共用的 RWA 收藏通知。
      final page = widget.coinType == MSXKlineMarketType.rwaFutures
          ? MSXRwaFuturesStarRepository.eventPage
          : 'futureList';
      if (mounted && event.page == page) {
        _getOptionalList();
      }
    });

    eventBus.on<MSXJCFuturesPositionNotification>().listen((event) {
      if (mounted && event.isSuccess == true) {
        MSXFuturesRefreshDiagnostics.log('position.refresh.eventbus', {
          'symbol': _symbol,
          'coinType': widget.coinType,
        });
        _dealPositionList();
      }
    });

    /// 用户登录状态
    // 监听切换到合约tab的事件，自动切换到「我的卡券」tab
    eventBus.on<MSXAppTabSelectEvent>().listen((event) {
      if (event.type == 'futures') {
        // 切换到合约tab
        // 如果气泡之前正在显示，自动切换到「我的卡券」tab
        if (event.shouldAutoSwitchToCoupons == true &&
            widget.coinType != MSXKlineMarketType.rwaFutures) {
          // 延迟一下，确保页面已经切换到合约tab
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted) {
              final futuresPageTypes = List<MSXJCFuturesPageType>.from(
                ref
                    .read(futuresStateProvider(type: widget.coinType))
                    .futuresPageTypes,
              );
              final couponsIndex =
                  futuresPageTypes.indexOf(MSXJCFuturesPageType.coupons);
              if (couponsIndex >= 0 && couponsIndex < _tabController.length) {
                _tabController.animateTo(couponsIndex);
              }
            }
          });
        }
      }
    });

    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        // 登录后补启轮询，覆盖首次以未登录状态进入页面的场景。
        _handleAccountIdentityChange();
        _startPositionPolling();
        _refreshData(refreshCoupons: false);
        Future.delayed(const Duration(milliseconds: 1000)).then((value) {
          _needValidOpen = true;
        });
      } else {
        // 用户退出登录
        widget.coinType.setIsOpenFuture(false);
        widget.coinType.setIsRefuseOpenFuture(false);
        if (mounted) {
          setState(() {
            _isShowFutureSubsidy = false;
          });
        }
        // 先使用订阅时保存的旧 token 退订，再清空账号私有状态。
        _accountRequestGuard.updateIdentity(null);
        _clearUserData();
      }
      _getBannerList();
      _fetchBannerAd();
    });

    _userInfoUpdateSubscription =
        eventBus.on<MSXUserInfoUpdateEvent>().listen((_) {
      if (_handleAccountIdentityChange()) {
        if (_isLogin) _startPositionPolling();
        _refreshData();
      }
    });

    /// 路由跳转进来的
    eventBus.onSticky<MSXFuturesTabSelectEvent>().listen((event) {
      if (!msxFuturesTabEventMatches(widget.coinType, event.type)) {
        return;
      }

      /// 开仓还是平仓
      final String? side = event.side;
      MSXPositionDirection orderSide = side!.toLowerCase() == "close"
          ? MSXPositionDirection.CLOSE
          : MSXPositionDirection.OPEN;
      _stateNotifier.updateOrderSide(orderSide);
      setState(() {
        _orderSide = orderSide;
      });

      ///
      String symbol = event.symbol.isNullOrEmpty ? _symbol : event.symbol!;
      _isRouteOpenSymbol = true;

      Future.delayed(const Duration(milliseconds: 200), () {
        final allPositionList = kGlobalRef
            .read(futuresStateProvider(type: widget.coinType))
            .allPositionList;
        _changeSymbolData(symbol: symbol);
        final symbolList = allPositionList.map((e) => e.symbol).toList();
        _startAllFollow(symbolList: symbolList);
      });
    });

    /// 侧边栏交易对切换了
    _symbolChangeController = widget.symbolChangeController;
    _symbolChangeController.addListener(() {
      late MSXFuturesSymbolModel? infoItem = _symbolChangeController.infoItem;
      final selectedMarketType = _symbolChangeController.futuresMarketType;
      if (selectedMarketType != null && selectedMarketType != widget.coinType) {
        return;
      }
      // 抽屉会同时触发U本位和币本位，判断页面是否可见
      if (selectedMarketType == null && currentLifecycleState == LifecycleEvent.invisible) {
        return;
      }
      // 缓存选中的交易对名字
      // _localDataStore!.setString(keyFuturesSymbolName(widget.coinType), infoItem?.symbol ?? "");
      MSXMMKVUtil.setString(
          keyFuturesSymbolName(widget.coinType), infoItem?.symbol ?? "");
      MSXUserBehaviorTracker().trackButtonClick('侧边栏选中点击',
          screenName: '底部侧边栏页面', extraData: {'symbol': infoItem?.symbol});
      _clearDataWhenChangeSymbol();
      // 校验开通合约的相关弹窗
      _validOpenFutures();
      Future.delayed(const Duration(milliseconds: 200), () {
        //  _changeSymbolData(symbol: symbol);
        // 加载交易对数据
        _loadSymbolData(infoItem: infoItem);
        final allPositionList = kGlobalRef
            .read(futuresStateProvider(type: widget.coinType))
            .allPositionList;
        final symbolList = allPositionList.map((e) => e.symbol).toList();
        _stopAllFollow(symbolList: symbolList);
        _startAllFollow(symbolList: symbolList);
      });
    });
  }

  void _clearUserData() {
    _feeDeductionController.clear();
    // 使正在执行的账号请求失效，并清空账号私有状态；保留交易对和行情等公共数据。
    _accountRequestGuard.invalidate();
    _cancelBalanceRefresh();
    _positionReconciler.cancel();
    _positionPolling.cancel();
    _entrustFetchGeneration++;
    _positionRefreshPending = false;
    _entrustRefreshPending = false;
    _positionPendingFlowTraceId = null;
    _entrustPendingFlowTraceId = null;
    MSXFuturesUserRepository.stopAllUserFollows();
    _stateNotifier.clearAccountScopedData();
    ref.read(msxFeeDiscountPercentProvider(widget.coinType).notifier).state = 0;
    if (mounted) {
      setState(() {
        _isShowValidCoupons = false;
        _isShowFutureSubsidy = false;
      });
    }
    // 清空杠杆模式数据
    ref.read(leverModelProvider(widget.coinType).notifier).clearData();
    // 清空余额提示状态
    ref.invalidate(uFuturesBalanceNeedAlertProvider);
    ref.invalidate(cFuturesBalanceNeedAlertProvider);
    ref.invalidate(futuresBalanceTipsValidProvider);
    // 重置开通合约状态
    ref.invalidate(openFutureProvider);
  }

  String? _currentAccountIdentity() {
    final user = _userInfoManager?.getUserInfo();
    if (user?.token?.isNotEmpty != true) return null;
    final accountId = user!.getUID();
    if (accountId == null || accountId == 'null') return user.token;
    return '${user.userAccountLevel ?? 0}:$accountId';
  }

  bool _isCurrentAccountRequest(int generation, String? identity) {
    return _accountRequestGuard.accepts(
      generation: generation,
      identity: identity,
    );
  }

  /// 账号身份变化时先清理旧账号私有数据；请求结果由 generation 防止串写。
  bool _handleAccountIdentityChange() {
    final nextIdentity = _currentAccountIdentity();
    if (!_accountRequestGuard.updateIdentity(nextIdentity)) return false;
    _clearUserData();
    return true;
  }

  void _refreshMiniKlineLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // 与现货共用位置偏好；位置改变时重置迷你 K 线展开状态。
      setState(() => _miniKlineLayout.applySavedPosition(
          MSXMMKVUtil.getInt(kTradePageShowKchartPosition)));
    });
  }

  /// 加载本地数据
  void _localAllDataStore() {
    if (_canLoadAccountData) {
      ref.read(leverModelProvider(widget.coinType).notifier).getLeverageMode();
    }

    /// 获取数量单位类型

    final coinTypeValue = MSXMMKVUtil.getInt(widget.coinType.appLocalKey);
    final defaultUnit =
        widget.coinType.isUBased ? MSXUnitType.amount : MSXUnitType.cont;
    final unitType =
        MSXUnitType.fromInt(coinTypeValue, defaultUnit: defaultUnit);
    _stateNotifier.updateUnitType(unitType);

    /// 获取点击k线填充价格

    /// 获取点击k线填充价格
    final KlineValue = MSXMMKVUtil.getBool(kFuturesSettingsKlineIsOn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _canClickInputPrice = KlineValue ?? true);
      }
    });

    /// 交易页展示K线图表

    _refreshMiniKlineLayout();

  }

  // 切换交易对时清空数据
  void _clearDataWhenChangeSymbol() {
    /// 清空止盈止损数据并弹窗
    ref
        .read(stopPLProvider(
                coinType: widget.coinType,
                stopPLType: MSXFuturesStopPLSettingsTabType.order)
            .notifier)
        .state = MSXFuturesStopPLState.init();
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_settleTimer != null) {
      _settleTimer?.cancel();
      _settleTimer = null;
    }
  }

  /// 开启定时器
  void _startTimer() {
    _cancelTimer();
    _settleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // 抽屉会同时触发U本位和币本位，判断页面是否可见
      if (currentLifecycleState == LifecycleEvent.invisible) {
        return;
      }

      /// 显示交割结算中(交割时间小于<0)
      int time = _symbolM!.deliveryDate ~/ 1000;
      int timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      int diffTime = time - timestamp;
      bool isInSettlement = _symbolM!.isDelivery && diffTime < 0;
      if (_isInSettlement != isInSettlement) {
        setState(() {
          _isInSettlement = isInSettlement;
        });
      }

      /// 结算中是不可以下单的，没有开盘也是不可以下单的
      _stateNotifier.updateIsCanPlaceOrder(!_isInSettlement && _isOpenSoon);

      /// 显示/隐藏禁止开仓提示 (交割) 交割时间小于<=10分钟
      bool showForbid = _symbolM!.isDelivery && (diffTime <= (10 * 60));
      if (_isShowForbid != showForbid) {
        setState(() {
          _isShowForbid = showForbid;
        });
      }

      /// 更新交易区的高度，已结算,刷新数据
      if (isInSettlement) {
        _refreshAllSymbolList();
      }
    });
  }

  /// 更新头部状态
  void _updateTopViewType({
    ConnectivityResult? connectivityResult,
    MSXMaintenanceTips? maintenanceTips,
  }) {
    if (connectivityResult == ConnectivityResult.none) {
      _topViewType = MSXJCFuturesTopViewType.noNetwork;
      _maintenanceTips = MSXMaintenanceTips(
          content: context.l10n().futures_contract_error);
    } else if (maintenanceTips != null && maintenanceTips.isEmpty == false) {
      _maintenanceTips = maintenanceTips;
      _topViewType = MSXJCFuturesTopViewType.sysTips;
    } else {
      _maintenanceTips = null;
      _topViewType = MSXJCFuturesTopViewType.none;
    }
    setState(() {});
  }

  /// 加载数据 (所有交易对)
  Future<void> _loadDataOfAllSymbols() async {
    _fetchUserBalance();
    _fetchAllCoinTicker();
    _fetchAllIndexPrice();
    _fetchAllMarkPrice();
    refreshLeverageBrackets();
    _loadPositionAreaData();
  }

  /// 加载持仓区数据
  Future<void> _loadPositionAreaData({
    int delayMS = 0,
    bool getPosition = true,
    bool getEntrust = true,
  }) async {
    Future.delayed(Duration(milliseconds: delayMS)).then((_) {
      if (getPosition) {
        _fetchAllPositionList(trigger: 'position-area-refresh');
      }
      if (getEntrust) {
        _fetchAllEntrustList(trigger: 'position-area-refresh');
      }
      // 体验金券
      _fetchUserValidCoupon();
      _fetchUserBonusConfig();
    });
  }

  /// symbol改变了加载数据
  void _changeSymbolData({required String symbol}) async {
    if (symbol == _symbol) {
      return;
    }
    final symbolM = MSXFuturesDataCenter.getSymbolModel(
        coinType: widget.coinType, symbol: symbol);
    // 缓存选中的交易对名字
    // await _localDataStore!.setString(keyFuturesSymbolName(widget.coinType), symbol);
    MSXMMKVUtil.setString(keyFuturesSymbolName(widget.coinType), symbol);
    _loadSymbolModel(symbolM: symbolM);
    // 校验开通合约的相关弹窗
    _validOpenFutures();
  }

  /// 刷新所有交易对列表
  bool _isConfigLoading = true;
  bool _configRequestPending = false;
  bool get _hasUsableConfig => hasUsableConfiguration;

  @protected
  bool get hasUsableConfiguration => isUsableFuturesConfig(_symbolM);

  // 首次加载和点击重试共用入口，合并并发请求并保证失败后退出加载态。
  Future<void> _refreshAllSymbolList({bool noCache = true}) =>
      _configLoadGate.run(() => _reloadAllSymbolList(noCache: noCache));

  Future<void> _reloadAllSymbolList({required bool noCache}) async {
    if (_configRequestPending || !mounted) return;
    _configRequestPending = true;
    setState(() => _isConfigLoading = true);
    try {
      await loadSymbolDirectory(noCache: noCache);
    } catch (error) {
      debugPrint('Futures config load failed: ${error.runtimeType}');
    } finally {
      _configRequestPending = false;
      if (mounted) setState(() => _isConfigLoading = false);
    }
  }

  /// 保留页面的加载态、异常收敛和并发门控，仅允许替换目录请求边界。
  @protected
  Future<void> loadSymbolDirectory({required bool noCache}) =>
      _loadAllSymbolList(noCache: noCache);

  Future<void> _loadAllSymbolList({bool noCache = true}) async {
    // 模拟盘数据
    if (widget.coinType.isDemoFutures()) {
      var list = (await _apiServer!.allSymbolList())
          .where(isUsableFuturesConfig).toList();
      if (!mounted) return;
      if (list.isEmpty) {
        return;
      }
      // 查询是否包含本地缓存过的交易对

      final cacheSymbol =
          MSXMMKVUtil.getString(keyFuturesSymbolName(widget.coinType));
      var symbolM = list.firstWhereOrNull((e) => e.symbol == cacheSymbol);
      symbolM ??=
          list.firstWhereOrNull((e) => e.symbol.contains("btc_")) ?? list[0];
      _loadSymbolModel(symbolM: symbolM);
      // 模拟盘配置直接来自网络接口，视为本市场完整配置。
      _stateNotifier.updateAllSymbolList(list, complete: true);
      return;
    }
    // 实盘数据
    // RWA 与行情、独立详情共用 Repository；noCache 保留强制刷新语义，
    // 成功后仍更新交易页状态，其它 U/币本位继续走原配置缓存。
    var list = widget.coinType == MSXKlineMarketType.rwaFutures
        ? await MSXFuturesMarketDataRepository.instance
            .load(widget.coinType, refresh: noCache)
        : await (widget.coinType.isUBased
            ? MSXFuturesCoreRepository()
                .getFuturesUMarketConfigList(noCache: noCache)
            : MSXFuturesCoreRepository()
                .getFuturesBMarketConfigList(noCache: noCache));

    if (!mounted) return;
    list = list?.where(isUsableFuturesConfig).toList();
    if (list == null || list.isEmpty) {
      if (_symbolM != null) {
        _loadSymbolModel(symbolM: _symbolM!);
      }
      return;
    }
    // RWA Repository 保存网络完整配置；普通合约读本地缓存时可能缺少新上线
    // 交易对，标记为不完整，可用余额遇到列表外的仓位仍保持未知，不跳过。
    _stateNotifier.updateAllSymbolList(list,
        complete: noCache || widget.coinType == MSXKlineMarketType.rwaFutures);
    // 查询是否包含本地缓存过的交易对

    final cacheSymbol =
        MSXMMKVUtil.getString(keyFuturesSymbolName(widget.coinType));
    MSXFuturesSymbolModel? infoItem;
    if (cacheSymbol != null && cacheSymbol.isNotEmpty) {
      infoItem = list.firstWhereOrNull((e) => e.symbol == cacheSymbol);
    }
    // 如果是交割合约, 显示可交易未交割的合约
    if (infoItem?.isDisplay == true && infoItem?.isDelivery == true) {
      final m = infoItem!;
      final time = m.deliveryDate.timeIntervalSinceNow;
      // 结算后获取新的交易对
      if (time <= 0) {
        final next = list.firstWhereOrNull((e) {
          return e.pair == infoItem?.pair &&
              e.contractType == "CURRENT_WEEK" &&
              e.isDisplay == true;
        });
        if (next != null) {
          infoItem = null;
        }
      }
    }
    if (widget.coinType == MSXKlineMarketType.rwaFutures) {
      // 可展示的历史选择优先；无有效缓存时优先 AAPL/USDT，缺失则按接口顺序兜底。
      infoItem = selectDefaultRwaFuturesSymbol(list, cachedSymbol: cacheSymbol);
    } else {
      // 默认取永续btc, 否则取第一个永续合约
      infoItem ??= list.firstWhereOrNull(
          (e) => e.contractType == "PERPETUAL" && e.symbol.contains("btc"));
      infoItem ??= list.firstWhereOrNull(
          (e) => e.contractType == "PERPETUAL" && e.isDisplay == true);
      infoItem ??= list.first;
    }
    _loadSymbolData(infoItem: infoItem);
  }

  /// 加载交易对数据(桥接类FutureInfoItem)
  void _loadSymbolData({
    required MSXFuturesSymbolModel? infoItem,
  }) {
    if (infoItem == null) {
      return;
    }
    // 路由打开交易对时，不重复更新
    if (_isRouteOpenSymbol) {
      _isRouteOpenSymbol = false;
      if (_symbolM != null) {
        return;
      }
    }
    var symbolM = MSXFuturesSymbolModel.fromNativeModel(infoItem);
    _loadSymbolModel(symbolM: symbolM);
  }

  /// 加载交易对数据(MSXFuturesSymbolModel)
  void _loadSymbolModel({
    required MSXFuturesSymbolModel symbolM,
  }) {
    if (!mounted || !isUsableFuturesConfig(symbolM)) return;
    applySymbolConfiguration(symbolM);
    _fetchTradeDeductionFee();
    // Tab 选中时配置可能尚未返回；在有效配置落地后补查开户，避免首次校验被跳过后不重试。
    // 保活页面已有配置时仍由 Tab 入口立即校验；离页、拒绝和并发去重沿用统一入口。
    _validOpenFutures();

    if (!_suppressSymbolAutoFetch) {
      _checkIsOpen();
      _fetchStepRate();
      _fetchFundRate();
      _fetchIndexPrice();
      _fetchMarkPrice();
      _fetchTicker();
      _getMainTipsData();
      _fetchMarketTipsConfig();

      _fetchPositionAdlList();
      _fetchSymbolLeverList();
      _fetchCoinBalance();
      _fetchUserBonusConfig();
      _fetchUserValidCoupon();
      _getProfileInfo();
      _getOptionalList();
      // 开始交易对订阅
      _futuresHomeWs?.startSymbolFollow(symbol: symbolM.symbol);
    }
    // 更新底部K线视图
    _miniKlineController!
        .changeMiniKChartSymbol(widget.coinType.value, _symbol);
    //
    setState(() {
      // _isSelectedTpSl = false;
    });
  }

  /// 需要下拉刷新的数据都写在这里
  Future<void> _refreshData({bool refreshCoupons = true}) async {
    if (!mounted) return;
    refreshTradeBanners();
    // 首次配置未就绪或失败时，重走配置恢复链路；成功前不发币对行情和深度请求。
    if (!_hasUsableConfig) {
      await _initPageData(forceConfigRefresh: true);
      return;
    }
    EasyDebounce.cancelAll();
    if (_canLoadAccountData) {
      ref.read(leverModelProvider(widget.coinType).notifier).getLeverageMode();
    }
    _validOpenFutures();
    // 为当前页面时, 验证是否已开通合约
    // Future.delayed(const Duration(milliseconds: 500)).then((value) {
    //   if (currentLifecycleState == LifecycleEvent.visible ||
    //       currentLifecycleState == LifecycleEvent.active) {
    //     //减少多次重复请求
    //     //_validOpenFutures();
    //   }
    // });
    _getPowerInfo();
    _checkIsOpen();
    _fetchIndexPrice();
    _fetchMarkPrice();
    _fetchTicker();
    _fetchFundRate();
    // 盘口由独立仓库维护，下拉刷新需要显式通知其重建深度快照与增量同步。
    ref.read(futuresDepthRefreshProvider(widget.coinType).notifier).state++;
    // RWA 下拉刷新当前结算币余额；详情结果会同步余额列表并触发可用金额重算。
    if (_isLogin && widget.coinType == MSXKlineMarketType.rwaFutures) {
      _fetchCoinBalance();
    }
    if (_isLogin && widget.coinType != MSXKlineMarketType.rwaFutures) {
      _fetchUserBalance();
      _fetchAllPositionList(trigger: 'pull-to-refresh');
    }
    if (_isLogin) unawaited(refreshCurrentEntrusts());

    /// 下拉刷新重新订阅
    final allPositionList = kGlobalRef
        .read(futuresStateProvider(type: widget.coinType))
        .allPositionList;
    final symbolList = allPositionList.map((e) => e.symbol).toList();
    _startAllFollow(symbolList: symbolList);
    if (refreshCoupons) {
      eventBus.fire(MSXFuturesCouponsRefreshEvent(coinType: widget.coinType));
    }
  }

  /// 下拉刷新入口和页面 State 回归测试共用同一条实际刷新链路。
  Future<void> refreshTradingData() => _refreshData();

  @protected
  void refreshTradeBanners() {
    _getBannerList();
    _fetchBannerAd();
  }

  // 校验是否开通合约
  void _getOpenFutures() {
    // RWA 由统一开户校验查询并发布状态，避免并发的第二次账户查询抢先放行私有请求。
    if (widget.coinType == MSXKlineMarketType.rwaFutures) return;
    if (_isLogin) {
      _apiServer!.isOpenFutures().then((value) {
        if (value == true) {
          widget.coinType.setIsOpenFuture(true);
          // _futuresUserRepository?.startUserFollow();
        }
      });
    }
  }

  /// 是否是特邀用户
  void _getPowerInfo() {
    if (_isLogin) {
      _apiServer!.getPowInfo().then((value) {
        setState(() {
          _isShowFutureSubsidy = value?.status ?? false;
        });
      });
    }
  }

  /// 校验开通合约的相关弹窗
  Future<void> _validOpenFutures() async {
    if (mounted && _hasUsableConfig && widget.coinType.isRefuseOpenFuture == false) {
      await validIsOpenFutures(context, _symbolM, coinType: widget.coinType);
    }
  }

  /// 获取系统时间，判断是否开盘
  Future<void> _checkIsOpen() async {
    final MSXFuturesSymbolModel symbolM =
        ref.read(futuresStateProvider(type: widget.coinType)).symbolM;
    var isOpen = false;
    int openTime = symbolM.onboardDate;
    final currentTime =
        await _spotRepository!.time() ?? DateTime.now().millisecondsSinceEpoch;
    if (openTime < currentTime) {
      isOpen = true;
    }
    setState(() {
      _isOpenSoon = isOpen;
      _openTime = openTime;
      _currentTime = currentTime;
    });

    /// 结算中是不可以下单的，没有开盘也是不可以下单的
    _stateNotifier.updateIsCanPlaceOrder(!_isInSettlement && _isOpenSoon);
  }

  // 获取维护提示的接口数据
  void _getMainTipsData() {
    _spotTradeRepository!.getMaintainTips(widget.coinType.module).then((value) {
      _updateTopViewType(maintenanceTips: value);
    }).onError((error, stackTrace) {});
  }

  //
  void _fetchMarketTipsConfig() {
    if (!mounted || !_hasUsableConfig) return;
    _apiServer?.marketTipsConfig(symbol: _symbol).then((value) {
      _stateNotifier.updateMarketTipsConfig(value);
    });
  }

  /// 合约广告
  Future<void> _fetchBannerAd() async {
    MSXHomeRepository().getAppFloatAd(code: "1005").then((value) {
      ref.read(futuresAdProvider.notifier).update((state) => value);
    }).onError((error, stackTrace) {
      // do somthing
    });
  }

  /// 用户阶梯费率
  void _fetchStepRate() {
    if (_canLoadAccountData) {
      final requestGeneration = _accountRequestGuard.generation;
      final requestAccountIdentity = _currentAccountIdentity();
      _apiServer!.userStepRate().then((value) {
        if (_isCurrentAccountRequest(requestGeneration, requestAccountIdentity)) {
          _stateNotifier.updateStepRateM(value);
        }
      });
    }
  }

  /// 首次加载与手动刷新使用相同保护；重试由可见的倒计时组件负责。
  void _fetchFundRate() {
    _refreshFundRate().catchError((Object error) {
      logger.w('Funding initial/manual refresh failed: error=${error.runtimeType}');
    });
  }

  Future<void> _refreshFundRate() {
    if (!mounted || !_hasUsableConfig) return Future<void>.value();
    final symbol = _symbol;
    final generation = _tickerFetchGeneration;
    return _fundingRefresh.run(
      symbol: symbol,
      generation: generation,
      fetch: fundingRateLoader,
      isCurrent: () => mounted && _hasUsableConfig &&
          generation == _tickerFetchGeneration && _symbol == symbol,
      apply: (value) => _stateNotifier.updateFundRateM(value),
    );
  }

  // 与正常切币共用配置落地和代次更新，允许隔离交易账户请求验证资金费异步边界。
  @protected
  void applySymbolConfiguration(MSXFuturesSymbolModel symbolM) {
    if (!mounted || !isUsableFuturesConfig(symbolM)) return;
    if (_symbolM?.symbol != symbolM.symbol) {
      _tickerFetchGeneration++;
      _cancelBalanceRefresh();
    }
    _stateNotifier.clearLastSymbolData(symbolM);
    _stateNotifier.updateSymbol(symbolM);
    _stateNotifier.updateOrderSide(_orderSide);
    _symbolM = symbolM;
  }

  @protected
  Future<MSXFuturesFundRateModel> Function(String)? get fundingRateLoader =>
      _apiServer == null
          ? null
          : (symbol) => _apiServer!.symbolFundRate(symbol: symbol);

  @protected
  Future<void> refreshFundingRate() => _refreshFundRate();

  /// 体验金配置
  void _fetchUserBonusConfig() {
    final isSimType = (widget.coinType == MSXKlineMarketType.simUType ||
        widget.coinType == MSXKlineMarketType.simCType);
    if (isSimType &&
        MSXUserInfoManager().isLogin() &&
        ref.read(openFutureProvider).simIsOpen == true) {
      final requestGeneration = _accountRequestGuard.generation;
      final requestAccountIdentity = _currentAccountIdentity();
      // if (MSXUserInfoManager().isLogin() && widget.coinType.isOpenFuture == true) {
      _apiServer!.getMockBonusConfig().then((value) {
        if (_isCurrentAccountRequest(requestGeneration, requestAccountIdentity)) {
          _stateNotifier.updateBonusConfigList(value);
        }
      });
    }
  }

  /// 可用体验金券
  void _fetchUserValidCoupon() {
    if (mounted && _hasUsableConfig && _canLoadAccountData) {
      final requestGeneration = _accountRequestGuard.generation;
      final requestAccountIdentity = _currentAccountIdentity();
      _apiServer!.validCoupons(symbol: _symbol).then((value) {
        if (!mounted ||
            !_isCurrentAccountRequest(requestGeneration, requestAccountIdentity)) {
          return;
        }
        _stateNotifier.updateValidCouponList(value);
        bool flag = value.isNotEmpty;
        setState(() {
          _isShowValidCoupons = flag;
        });
      });
    }
  }

  /// 指数价格
  void _fetchIndexPrice() => fetchIndexPrice();

  @protected
  void fetchIndexPrice() {
    if (!mounted || !_hasUsableConfig) return;
    final symbol = _symbol;
    final market = widget.coinType;
    final snapshotBase = _stateNotifier.beginBenchmarkSnapshot(mark: false);
    _apiServer!.oneIndexPrice(symbol: symbol).then((value) {
      if (mounted && widget.coinType == market && symbol == _symbol &&
          value.s.toLowerCase() == symbol.toLowerCase()) {
        _stateNotifier.updateIndexPrice(value, snapshotBase: snapshotBase);
      }
    }).catchError((Object error) {
      logger.w('合约指数价加载失败：${market.name} ${error.runtimeType}');
    });
  }

  /// 所有标记价格
  void _fetchAllMarkPrice() => _fetchMarketPriceLists(mark: true);

  void _fetchMarketPriceLists({required bool mark}) {
    final market = widget.coinType;
    final peer = market.unifiedFuturesPeer;
    for (final repository in [
      _apiServer!,
      if (peer != null) MSXFuturesRepository(type: peer),
    ]) {
      final notifier = _quoteNotifier(repository.type);
      final snapshotBase = notifier.beginBenchmarkSnapshot(mark: mark);
      final request = mark ? repository.allMarkPrice() : repository.allIndexPrice();
      unawaited(request.then((prices) {
        if (!mounted || widget.coinType != market) return;
        if (mark) {
          notifier.updateAllMarkPriceList(prices, snapshotBase: snapshotBase);
        } else {
          notifier.updateAllIndexPriceList(prices, snapshotBase: snapshotBase);
        }
      }).catchError((Object error) {
        logger.w('合约价格快照加载失败：${repository.type.name} ${error.runtimeType}');
      }));
    }
  }

  /// 标记价格
  void _fetchMarkPrice() {
    if (!mounted || !_hasUsableConfig) return;
    final symbol = _symbol;
    final market = widget.coinType;
    final snapshotBase = _stateNotifier.beginBenchmarkSnapshot(mark: true);
    _apiServer!.oneMarkPrice(symbol: symbol).then((value) {
      if (mounted && widget.coinType == market && symbol == _symbol &&
          value.s.toLowerCase() == symbol.toLowerCase()) {
        _stateNotifier.updateMarkPrice(value, snapshotBase: snapshotBase);
      }
    }).catchError((Object error) {
      logger.w('合约标记价加载失败：${market.name} ${error.runtimeType}');
    });
  }

  /// 单个交易对的行情(最新价)
  Future<void> _fetchTicker() {
    if (!mounted || _symbol.isEmpty || _apiServer == null) return Future.value();
    _fetchLatestTrades();
    final symbol = _symbol;
    final generation = _tickerFetchGeneration;
    final key = '$generation:$symbol';
    if (_tickerRequestKey == key && _tickerRequest != null) return _tickerRequest!;
    _tickerRequestKey = key;
    final request = _loadTickerSnapshot(symbol, generation);
    _tickerRequest = request;
    return request;
  }

  // 同一币对合并并发快照；切换币对后丢弃旧响应。单币和批量 HTTP 共用版本保护，
  // 请求期间该币对有更新且无法比较时间时保留现值；日志仅记录公开行情。
  Future<void> _loadTickerSnapshot(String symbol, int generation) async {
    final snapshotRequest = _stateNotifier.beginTickerSnapshot();
    try {
      final value = await _apiServer!.symbolTicker(symbol: symbol)
          .timeout(const Duration(seconds: 10));
      if (!mounted || generation != _tickerFetchGeneration || symbol != _symbol) {
        MSXFuturesRefreshDiagnostics.log('ticker.snapshot.ignored', {
          'symbol': symbol, 'reason': 'page-disposed-or-symbol-changed',
        });
        return;
      }
      if (value == null) return;
      final accepted = _stateNotifier.updateTicker(value, snapshotRequest: snapshotRequest);
      MSXFuturesRefreshDiagnostics.log('ticker.snapshot.result', {
        'symbol': symbol, 'source': 'http', 'dataSymbol': value.s,
        'time': value.t, 'accepted': accepted,
      });
      if (!accepted) return;
      _fillLatestPriceIfEmpty();
    } catch (error) {
      MSXFuturesRefreshDiagnostics.log('ticker.snapshot.failed', {
        'symbol': symbol, 'errorType': error.runtimeType.toString(),
      });
    } finally {
      if (_tickerRequestKey == '$generation:$symbol') {
        _tickerRequestKey = null;
        _tickerRequest = null;
      }
    }
  }

  // 首屏、币对切换和手动刷新与 ticker 并行加载成交快照；同代次请求去重。
  // 代次隔离 A→B→A 的旧请求，超时或失败保留现有价格，不伪造空快照。
  Future<void> _fetchLatestTrades() {
    if (!mounted || _symbol.isEmpty || _apiServer == null) return Future.value();
    final symbol = _symbol;
    final generation = _tickerFetchGeneration;
    final key = '$generation:$symbol';
    if (_tradeRequestKey == key && _tradeRequest != null) return _tradeRequest!;
    _tradeRequestKey = key;
    if (_unscopedQuoteMarket(symbol) != widget.coinType) {
      _tradeRequestKey = null;
      return Future.value();
    }
    final request = _loadTradeSnapshot(symbol, generation);
    _tradeRequest = request;
    return request;
  }

  Future<void> _loadTradeSnapshot(String symbol, int generation) async {
    try {
      final trades = await _apiServer!.deal(symbol: symbol, num: 30)
          .timeout(const Duration(seconds: 10));
      if (!mounted || generation != _tickerFetchGeneration || symbol != _symbol ||
          _unscopedQuoteMarket(symbol) != widget.coinType || trades == null) {
        return;
      }
      final accepted = _stateNotifier.updateLatestTrades(trades, snapshot: true);
      MSXFuturesRefreshDiagnostics.log('trade.snapshot.result', {
        'symbol': symbol, 'count': trades.length, 'accepted': accepted,
      });
      if (accepted) _fillLatestPriceIfEmpty();
    } catch (error) {
      MSXFuturesRefreshDiagnostics.log('trade.snapshot.failed', {
        'symbol': symbol, 'errorType': error.runtimeType.toString(),
      });
    } finally {
      if (_tradeRequestKey == '$generation:$symbol') {
        _tradeRequestKey = null;
        _tradeRequest = null;
      }
    }
  }

  // 仅提供初始填价值，不覆盖用户已经输入或点击选择的价格。
  void _fillLatestPriceIfEmpty() {
    final state = ref.read(futuresStateProvider(type: widget.coinType));
    final price = Decimal.tryParse(state.latestTradeOrTickerPrice);
    if (price == null || price <= Decimal.zero || state.priceInputFillValue.isNotEmpty ||
        state.priceInputValue.isNotEmpty || state.isUserClick) {
      return;
    }
    _stateNotifier.updatePriceInputFillValue(
        price.formatString(digits: state.symbolM.pricePrecision)
            .removeGroupingSeparator().toString(), false);
  }

  /// RWA 划转等失效信号也进入同一固定合并窗口。
  void _scheduleRwaBalanceRefresh() =>
      scheduleTradingBalanceRefresh(trigger: 'rwa-balance-invalidated');

  @protected
  bool get canRefreshTradingBalance => _canLoadAccountData;

  // 会话 token 仅用于内存中的相等比较，不输出日志；同账号重新登录也隔离旧响应。
  @protected
  Object get balanceSessionKey => <Object?>[
    _accountRequestGuard.generation,
    _currentAccountIdentity(),
    _userInfoManager?.getUserInfo()?.token,
  ];

  Object get _balanceContext => <Object?>[
    balanceSessionKey, widget.coinType, _tickerFetchGeneration,
    _symbolM?.symbol, _symbolM?.quoteCoin, _symbolM?.baseCoin,
  ];

  bool _sameBalanceContext(Object? a, Object b) =>
      const DeepCollectionEquality().equals(a, b);

  @protected
  Future<MSXFuturesBalanceModel> loadTradingCoinBalance(String coin) =>
      _apiServer!.coinBanlance(coin: coin, forTradingRefresh: true);

  @protected
  Future<List<MSXFuturesBalanceModel>> loadTradingBalanceList() =>
      _apiServer!.allBanlanceList(forTradingRefresh: true);

  /// 成交/下单先合并刷新，再有限补查一次以容忍短暂落库延迟，无常驻轮询。
  @protected
  void scheduleTradingBalanceRefresh({
    bool confirmSettlement = false,
    String trigger = 'unspecified',
  }) {
    if (!mounted || !canRefreshTradingBalance) return;
    final context = _balanceContext;
    // token 刷新等上下文变化可能没有经过清理入口；不能复用旧上下文占用的定时器。
    if (_balanceScheduledContext != null &&
        !_sameBalanceContext(_balanceScheduledContext, context)) {
      _cancelBalanceRefresh();
    }
    _balanceScheduledContext = context;
    _balanceRevision++;
    MSXFuturesRefreshDiagnostics.log('balance.refresh.signal', {
      'market': widget.coinType.name, 'trigger': trigger,
      'revision': _balanceRevision, 'merged': _balanceRefreshTimer != null,
      'confirmationPending': _balanceConfirmationTimer != null,
    });
    bool isCurrent() => mounted && canRefreshTradingBalance &&
        _sameBalanceContext(context, _balanceContext);
    _balanceRefreshTimer ??= Timer(const Duration(milliseconds: 200), () {
      _balanceRefreshTimer = null;
      if (isCurrent()) {
        unawaited(refreshTradingBalances(includeList: true, trigger: 'event-merge'));
      }
    });
    if (confirmSettlement) {
      // 延后定时器不丢弃已收到的余额证据，统计从本轮首个结算信号起累计。
      final receivedWsCount = _balanceConfirmationWsStartCount ??= _balanceWsCount;
      // 近期刷新保持固定窗口，最终补查从最后一次成交信号计时，覆盖较晚的成交。
      _balanceConfirmationTimer?.cancel();
      _balanceConfirmationTimer = Timer(const Duration(milliseconds: 3500), () {
        _balanceConfirmationTimer = null;
        _balanceConfirmationWsStartCount = null;
        if (isCurrent()) {
          MSXFuturesRefreshDiagnostics.log('balance.settlement.confirmation', {
            'market': widget.coinType.name, 'trigger': trigger,
            'balanceWsReceived': _balanceWsCount > receivedWsCount,
            'balanceWsCount': _balanceWsCount - receivedWsCount,
            'delayAfterLastSignalMs': 3500,
            'wsCountScope': 'since-first-pending-signal',
          });
          unawaited(refreshTradingBalances(
              includeList: true, trigger: 'settlement-confirmation'));
        }
      });
    }
  }

  void _cancelBalanceRefresh() {
    _balanceRefreshTimer?.cancel();
    _balanceConfirmationTimer?.cancel();
    _balanceRefreshTimer = null;
    _balanceConfirmationTimer = null;
    _balanceScheduledContext = null;
    _balanceConfirmationWsStartCount = null;
    _balanceRevision++;
    _balanceRequest = null;
    _balanceRequestKey = null;
    _balanceRefreshPending = false;
    _balanceListPending = false;
  }

  /// 详情和普通合约列表串行协调，密集请求只在完成后再补一次最新快照。
  @protected
  Future<void> refreshTradingBalances({
    bool includeList = false,
    String trigger = 'direct-refresh',
  }) {
    if (!mounted || !canRefreshTradingBalance) return Future.value();
    final needsList = includeList && widget.coinType != MSXKlineMarketType.rwaFutures;
    if (!_hasUsableConfig && !needsList) return Future.value();
    final context = _balanceContext;
    if (_balanceRequest != null && _sameBalanceContext(_balanceRequestKey, context)) {
      _balanceRefreshPending = true;
      _balanceListPending |= needsList;
      MSXFuturesRefreshDiagnostics.log('balance.http.coalesced', {
        'request': _balanceFetchGeneration,
        'market': widget.coinType.name, 'trigger': trigger,
        'includeListPending': _balanceListPending,
      });
      return _balanceRequest!;
    }
    _balanceRequestKey = context;
    _balanceRefreshPending = false;
    _balanceListPending = false;
    final revision = _balanceRevision;
    final requestId = ++_balanceFetchGeneration;
    final coin = !_hasUsableConfig ? null :
        (widget.coinType.isUBased ? _symbolM!.quoteCoin : _symbolM!.baseCoin);
    bool isCurrent() => mounted && canRefreshTradingBalance &&
        _sameBalanceContext(context, _balanceContext) && revision == _balanceRevision;
    bool accepts(String kind) {
      final current = isCurrent();
      MSXFuturesRefreshDiagnostics.log('balance.http.$kind.${current ? 'applied' : 'ignored'}', {
        'market': widget.coinType.name, 'request': requestId,
        'mounted': mounted, 'superseded': revision != _balanceRevision,
        'trigger': trigger,
        'reason': current ? 'current' : !mounted ? 'disposed' :
            !canRefreshTradingBalance ? 'account-not-ready' :
            !_sameBalanceContext(context, _balanceContext) ? 'context-changed' :
            'newer-balance-event',
      });
      return current;
    }
    Future<T?> load<T>(String kind, Future<T> Function() request) async {
      MSXFuturesRefreshDiagnostics.log('balance.http.$kind.start', {
        'market': widget.coinType.name, 'request': requestId, 'trigger': trigger,
        if (coin != null) 'coin': coin,
      });
      try {
        return await request().timeout(const Duration(seconds: 15));
      } catch (error) {
        MSXFuturesRefreshDiagnostics.log('balance.http.$kind.error', {
          'market': widget.coinType.name, 'errorType': error.runtimeType,
          'request': requestId, 'trigger': trigger,
        });
        return null;
      }
    }
    Map? refBalanceSnapshot() => mounted &&
        _sameBalanceContext(context, _balanceContext) ?
        ref.read(futuresStateProvider(type: widget.coinType)).balanceM.toMap() : null;
    late final Future<void> request;
    // 同轮有效详情优先于列表，成功但无余额时清理旧数据。
    // 两个来源都失败时保留上次余额并标记，较新的 WS 仍可使整轮 HTTP 失效。
    request = (() async {
      MSXFuturesBalanceModel? currentDetail;
      var detailSucceeded = false;
      var listSucceeded = false;
      await Future.wait<void>([
        if (coin != null)
          load('detail', () => loadTradingCoinBalance(coin)).then((balance) {
            if (balance == null) return;
            MSXFuturesBalanceDiagnostics.log('balance.http.detail.response',
              fieldsMap: balance.toMap(),
              previous: refBalanceSnapshot(),
              context: {'market': widget.coinType.name, 'request': requestId});
            if (!accepts('detail')) return;
            detailSucceeded = true;
            final matchesCoin = balance.coin.toLowerCase() == coin.toLowerCase();
            if (matchesCoin &&
                Decimal.tryParse(balance.availableBalanceBase) != null) {
              currentDetail = balance;
              _stateNotifier.updateBalanceM(balance);
            } else if (!listSucceeded) {
              _stateNotifier.clearTradingCoinBalance(coin);
            }
          }),
        if (needsList)
          load('list', loadTradingBalanceList).then((balances) {
            MSXFuturesRefreshDiagnostics.log('balance.http.list.response', {
              'market': widget.coinType.name, 'request': requestId,
              'count': balances?.length,
            });
            if (MSXFuturesRefreshDiagnostics.enabled && balances != null) {
              for (final balance in balances) {
                MSXFuturesBalanceDiagnostics.log('balance.http.list.item',
                  fieldsMap: balance.toMap(), previous: refBalanceSnapshot(),
                  context: {'market': widget.coinType.name, 'request': requestId});
              }
            }
            if (balances == null || !accepts('list')) return;
            listSucceeded = true;
            _stateNotifier.applyTradingBalanceSnapshot(
              balances,
              coin: coin,
              detail: currentDetail,
            );
          }),
      ]);
      if (coin != null && !detailSucceeded && !listSucceeded && isCurrent()) {
        _stateNotifier.markTradingBalanceRefreshFailed(coin);
      }
    })().whenComplete(() {
      // 旧会话或旧币对完成时，不能清除新一轮在途槽和待刷新标记。
      if (!identical(_balanceRequest, request)) return;
      _balanceRequest = null;
      if (_balanceRefreshPending && mounted && canRefreshTradingBalance &&
          _sameBalanceContext(context, _balanceContext)) {
        final includeListAgain = _balanceListPending;
        _balanceRefreshPending = false;
        _balanceListPending = false;
        unawaited(refreshTradingBalances(
            includeList: includeListAgain, trigger: 'pending-refresh'));
      }
    });
    _balanceRequest = request;
    return request;
  }

  void _fetchCoinBalance() =>
      unawaited(refreshTradingBalances(trigger: 'coin-detail'));

  /// 交易对的杠杆分层
  void _fetchSymbolLeverList() {
    if (!mounted || !_hasUsableConfig) return;
    _apiServer!.symbolLeverBracket(symbol: _symbol).then((value) {
      _stateNotifier.updateSymbolLeverList(value.leverageBrackets);
    });
  }

  /// 统一 U 本位交易页只查一次混合档位，两个市场都按原始 symbol 读取同一快照。
  @protected
  Future<void> refreshLeverageBrackets() async {
    final market = widget.coinType;
    final peer = market.unifiedFuturesPeer;
    final generation = ++_allLeverFetchGeneration;
    final List<MSXFuturesLeverageResult> tiers;
    try {
      tiers = await MSXFuturesRepository(type: market)
          .allSymbolLeverList(includeAllAssetTypes: peer != null);
    } catch (error) {
      logger.w('合约杠杆档位加载失败：${market.name} ${error.runtimeType}');
      return;
    }
    if (!mounted || widget.coinType != market ||
        generation != _allLeverFetchGeneration) {
      return;
    }
    final snapshot = List<MSXFuturesLeverageResult>.unmodifiable(tiers);
    _stateNotifier.updateAllLeverList(snapshot);
    if (peer != null) {
      _quoteNotifier(peer).updateAllLeverList(snapshot);
    }
  }

  /// 持仓列表
  Future<void> _fetchAllPositionList({
    String trigger = 'unspecified',
    String? flowTraceId,
  }) async {
    if (!_canLoadAccountData) {
      _stateNotifier.updateAllPositionList([]);
      return;
    }
    if (_positionRequesting) {
      _positionRefreshPending = true;
      if (flowTraceId != null) _positionPendingFlowTraceId = flowTraceId;
      MSXFuturesRefreshDiagnostics.log('position.http.coalesced', {
        'trigger': trigger,
        'flowTrace': flowTraceId ?? 'none',
        'symbol': _symbol,
        'pending': true,
      });
      return;
    }
    final requestAccountIdentity = _currentAccountIdentity();
    final traceId = MSXFuturesRefreshDiagnostics.nextTraceId('position-http');
    final stopwatch = Stopwatch()..start();
    final wsRevisionAtStart = _positionWsRevision;
    final positionsAtStart = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allPositionList
        .where((item) => item.symbol == _symbol)
        .toList();
    final positionsAtStartDigest = _positionRefreshDigest(positionsAtStart);
    _positionRequesting = true;
    MSXFuturesRefreshDiagnostics.log('position.http.start', {
      'trace': traceId,
      'flowTrace': flowTraceId ?? 'none',
      'trigger': trigger,
      'symbol': _symbol,
      'coinType': widget.coinType,
      'wsRevision': wsRevisionAtStart,
      'lastWsAtStart': _lastPositionWsAt?.toIso8601String() ?? 'none',
      'positionsAtStart': positionsAtStartDigest,
    });
    // final isHide = ref.read(hideOtherSymbolProvider);
    // final symbol = isHide ? _symbol : null;
    try {
      await _positionSnapshotGuard.refresh(
        fetch: () async {
          try {
            final value = await _apiServer!.allPositionList();
            for (final position in value) {
              _resolvePositionAssetType(position);
            }
            MSXFuturesRefreshDiagnostics.log('position.http.response', {
              'trace': traceId,
              'flowTrace': flowTraceId ?? 'none',
              'elapsedMs': stopwatch.elapsedMilliseconds,
              'wsRevisionAtStart': wsRevisionAtStart,
              'wsRevisionAtResponse': _positionWsRevision,
              'wsUpdatesDuringRequest': _positionWsRevision - wsRevisionAtStart,
              'lastWsAt': _lastPositionWsAt?.toIso8601String() ?? 'none',
              'count': value.length,
              'positions': value.take(20).map((item) =>
                  '${item.symbol}:${item.positionSide}:size=${item.positionSize}:close=${item.closeOrderSize}:available=${item.availableCloseSize}:openOrder=${item.openOrderSize}').join(','),
              'omitted': value.length > 20 ? value.length - 20 : 0,
            });
            return value;
          } catch (error) {
            MSXFuturesRefreshDiagnostics.log('position.http.error', {
              'trace': traceId,
              'flowTrace': flowTraceId ?? 'none',
              'elapsedMs': stopwatch.elapsedMilliseconds,
              'errorType': error.runtimeType,
            });
            rethrow;
          }
        },
        isActive: () => mounted &&
            requestAccountIdentity == _currentAccountIdentity(),
        apply: (value) {
          // Guard 已将 WS 覆盖合入 HTTP；这里应用的是合并结果，并非原始 HTTP 快照。
          final positionsBeforeApply = ref
              .read(futuresStateProvider(type: widget.coinType))
              .allPositionList
              .where((item) => item.symbol == _symbol)
              .toList();
          final positionsBeforeApplyDigest =
              _positionRefreshDigest(positionsBeforeApply);
          final incomingDigest = _positionRefreshDigest(
              value.where((item) => item.symbol == _symbol));
          final symbolList = value.map((e) => e.symbol).toList();
          _futuresHomeWs?.startAllPositionFollow(symbolList: symbolList);
          _stateNotifier.updateAllPositionList(value);
          MSXFuturesRefreshDiagnostics.log('position.http.applied', {
            'trace': traceId,
            'flowTrace': flowTraceId ?? 'none',
            'elapsedMs': stopwatch.elapsedMilliseconds,
            'count': value.length,
            'wsRevisionAtStart': wsRevisionAtStart,
            'wsRevisionAtApply': _positionWsRevision,
            'wsUpdatesDuringRequest': _positionWsRevision - wsRevisionAtStart,
            'positionsAtRequestStart': positionsAtStartDigest,
            'positionsBeforeApply': positionsBeforeApplyDigest,
            'mergedPositionsApplied': incomingDigest,
            'changedFromCurrent': positionsBeforeApplyDigest != incomingDigest,
          });
        },
      );
      if (!mounted || requestAccountIdentity != _currentAccountIdentity()) {
        MSXFuturesRefreshDiagnostics.log('position.http.discarded', {
          'trace': traceId,
          'flowTrace': flowTraceId ?? 'none',
          'elapsedMs': stopwatch.elapsedMilliseconds,
          'reason': 'page-or-account-changed',
        });
      }
    } on FormatException catch (error) {
      // 格式错误保留已有仓位与覆盖缓存，由下一次刷新重试；避免轮询抛出未处理异常。
      debugPrint('Futures position snapshot rejected: ${error.runtimeType}');
      MSXFuturesRefreshDiagnostics.log('position.http.rejected', {
        'trace': traceId,
        'trigger': trigger,
        'reason': 'invalid-snapshot',
        'errorType': error.runtimeType,
      });
    } finally {
      _positionRequesting = false;
      if (_positionRefreshPending && mounted) {
        _positionRefreshPending = false;
        final pendingFlowTraceId = _positionPendingFlowTraceId;
        _positionPendingFlowTraceId = null;
        _fetchAllPositionList(
          trigger: 'coalesced-pending',
          flowTraceId: pendingFlowTraceId,
        );
      }
    }
  }

  /// 诊断全量 HTTP 快照是否覆盖了 WS 后的当前交易对仓位数量。
  String _positionRefreshDigest(Iterable<MSXFuturesPositionModel> positions) {
    final values = positions
        .map((item) =>
            '${item.positionSide}:size=${item.positionSize}:close=${item.closeOrderSize}:available=${item.availableCloseSize}:openOrder=${item.openOrderSize}')
        .toList()
      ..sort();
    return values.join(',');
  }

  void _startPositionPolling() {
    _positionPolling.start();
  }

  /// 处理持仓列表优化
  Future<void> _dealPositionList({String? flowTraceId}) async {
    final allPositionList = kGlobalRef
        .read(futuresStateProvider(type: widget.coinType))
        .allPositionList;
    final symbolList = allPositionList.map((e) => e.symbol).toList();
    final traceId = MSXFuturesRefreshDiagnostics.nextTraceId('position-refresh');
    MSXFuturesRefreshDiagnostics.log('position.refresh.websocket-follow', {
      'trace': traceId,
      'flowTrace': flowTraceId ?? 'none',
      'symbolCount': symbolList.length,
      'symbols': symbolList.take(20).join(','),
      'positionCount': allPositionList.length,
    });
    _startAllFollow(symbolList: symbolList);
    // 下单后等待短暂时间再请求全量持仓，日志记录实际延迟以对比 WS 到达顺序。
    final delayWatch = Stopwatch()..start();
    await Future.delayed(const Duration(milliseconds: 600));
    MSXFuturesRefreshDiagnostics.log('position.refresh.http-kickoff', {
      'trace': traceId,
      'flowTrace': flowTraceId ?? 'none',
      'delayMs': delayWatch.elapsedMilliseconds,
    });
    _fetchAllPositionList(
      trigger: 'post-order-delay',
      flowTraceId: flowTraceId,
    );
  }

  /// 当前委托列表数据
  void _startEntrustPolling() {
    _entrustPollTimer?.cancel();
    _entrustPollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && _isLogin &&
          (widget.coinType.accountAssetType == null ||
              (currentLifecycleState != LifecycleEvent.invisible &&
                  currentLifecycleState != LifecycleEvent.pop))) {
        MSXFuturesRefreshDiagnostics.log('entrust.refresh.poll', {
          'intervalSeconds': 5,
          'symbol': _symbol,
        });
        _fetchAllEntrustList(trigger: 'poll-5s');
        if (widget.coinType.unifiedFuturesPeer != null) {
          _refreshMissingPositionPrices(refreshUnscoped: true);
        }
      }
    });
  }

  @protected
  Future<void> refreshCurrentEntrusts() => _fetchAllEntrustList(trigger: 'pull-to-refresh');

  Future<void> _fetchAllEntrustList({
    String trigger = 'unspecified',
    String? flowTraceId,
  }) async {
    if (_entrustRequesting) {
      _entrustRefreshPending = true;
      if (flowTraceId != null) _entrustPendingFlowTraceId = flowTraceId;
      MSXFuturesRefreshDiagnostics.log('entrust.http.coalesced', {
        'trigger': trigger,
        'flowTrace': flowTraceId ?? 'none',
        'symbol': _symbol,
        'pending': true,
      });
      return;
    }
    final requestGeneration = ++_entrustFetchGeneration;
    if (!_canLoadAccountData) {
      _stateNotifier.updateAllLimitMarketEntrustList([]);
      _stateNotifier.updateAllStopPLEntrustList([]);
      _stateNotifier.updateAllPlanEntrustList([]);
      _stateNotifier.updateAllTrackOrdersList([]);
      return;
    }
    _entrustRequesting = true;
    final traceId = MSXFuturesRefreshDiagnostics.nextTraceId('entrust-http');
    final stopwatch = Stopwatch()..start();
    MSXFuturesRefreshDiagnostics.log('entrust.http.start', {
      'trace': traceId,
      'flowTrace': flowTraceId ?? 'none',
      'trigger': trigger,
      'symbol': _symbol,
      'generation': requestGeneration,
      'sources': 'order,stopPL,plan,track',
    });
    try {
      await Future.wait<void>([
        _refreshCurrentOrders(MSXFuturesEntrustTabType.limit, requestGeneration,
            flowTraceId, 'order', _stateNotifier.updateAllLimitMarketEntrustList),
        _refreshCurrentOrders(MSXFuturesEntrustTabType.stopPL, requestGeneration,
            flowTraceId, 'stopPL', _stateNotifier.updateAllStopPLEntrustList),
        _refreshCurrentOrders(MSXFuturesEntrustTabType.plan, requestGeneration,
            flowTraceId, 'plan', _stateNotifier.updateAllPlanEntrustList),
        _refreshCurrentOrders(MSXFuturesEntrustTabType.tracking, requestGeneration,
            flowTraceId, 'track', _stateNotifier.updateAllTrackOrdersList),
      ]);
      MSXFuturesRefreshDiagnostics.log('entrust.http.complete', {
        'trace': traceId,
        'flowTrace': flowTraceId ?? 'none',
        'elapsedMs': stopwatch.elapsedMilliseconds,
        'generation': requestGeneration,
      });
    } catch (error) {
      MSXFuturesRefreshDiagnostics.log('entrust.http.failed', {
        'trace': traceId,
        'flowTrace': flowTraceId ?? 'none',
        'elapsedMs': stopwatch.elapsedMilliseconds,
        'errorType': error.runtimeType,
      });
      rethrow;
    } finally {
      _entrustRequesting = false;
      if (_entrustRefreshPending && mounted) {
        _entrustRefreshPending = false;
        final pendingFlowTraceId = _entrustPendingFlowTraceId;
        _entrustPendingFlowTraceId = null;
        _fetchAllEntrustList(
          trigger: 'coalesced-pending',
          flowTraceId: pendingFlowTraceId,
        );
      }
    }
  }

  Future<void> _loadOrderCatalog(
      MSXKlineMarketType market, List<MSXFuturesOrderModel> orders) async {
    if (!orders.any((order) => order.symbol.isNotEmpty &&
        MSXFuturesDataCenter.findSymbolModel(
            coinType: market, symbol: order.symbol) == null)) {
      return;
    }
    try {
      // 两个交易入口和四个委托分类复用目录 Repository 的在途请求与缓存。
      await MSXFuturesMarketDataRepository.instance.load(market);
    } catch (error) {
      logger.w('委托币对配置加载失败：${market.name} ${error.runtimeType}');
    }
  }

  @protected
  Future<List<MSXFuturesOrderModel>> requestCurrentOrders(
      MSXFuturesEntrustTabType kind) {
    switch (kind) {
      case MSXFuturesEntrustTabType.limit:
        return _apiServer!.entrustList(state: 'UNFINISHED', type: 'ORDER');
      case MSXFuturesEntrustTabType.stopPL:
        return _apiServer!.stopProfitLossList(state: 'UNFINISHED');
      case MSXFuturesEntrustTabType.plan:
        return _apiServer!.entrustList(state: 'UNFINISHED', type: 'ENTRUST');
      case MSXFuturesEntrustTabType.tracking:
        return _apiServer!.trackList(state: 'UNFINISHED');
      default:
        throw ArgumentError.value(kind, 'kind');
    }
  }

  Future<List<MSXFuturesOrderModel>> _loadCurrentOrders(MSXFuturesEntrustTabType kind) async {
    final market = widget.coinType;
    final peer = market.unifiedFuturesPeer;
    final orders = await requestCurrentOrders(kind);
    if (peer == null) return orders;
    // 两个 U 本位入口共享当前委托快照。品种仅用于加载合约配置，
    // 回包缺少品种时按币对目录补齐，目录暂不可用的委托仍留在快照中。
    if (mounted && widget.coinType == market) {
      await Future.wait([
        for (final type in [market, peer])
          _loadOrderCatalog(
            type,
            orders
                .where((order) =>
                    order.assetType == null ||
                    order.assetType == type.accountAssetType)
                .toList(),
          ),
      ]);
      for (final order in orders) {
        order.assetType ??= futuresOrderMarket(
          order,
          market,
          (type, symbol) => MSXFuturesDataCenter.findSymbolModel(
              coinType: type, symbol: symbol) != null,
        )?.accountAssetType;
      }
    }
    final byKey = {
      for (final order in orders) futuresOrderKey(order, kind): order,
    };
    return byKey.values.toList()
      ..sort((left, right) => right.createdTime.compareTo(left.createdTime));
  }

  Future<void> _refreshCurrentOrders(
    MSXFuturesEntrustTabType kind,
    int requestGeneration,
    String? flowTraceId,
    String source,
    void Function(List<MSXFuturesOrderModel>) applySnapshot,
  ) async {
    final trace = MSXFuturesRefreshDiagnostics.nextTraceId('$source-list');
    final watch = Stopwatch()..start();
    final account = _currentAccountIdentity();
    final market = widget.coinType;
    bool isCurrent() => mounted && widget.coinType == market &&
        account == _currentAccountIdentity() &&
        requestGeneration == _entrustFetchGeneration;

    try {
      // WS 先更新列表时，补查一次快照，兼顾本地推送和仅在 HTTP 中出现的订单。
      for (var attempt = 0; attempt < 2; attempt++) {
        final wsRevision = _orderEventRevision[kind];
        final orders = await _loadCurrentOrders(kind);
        if (!isCurrent()) return;
        final applied = wsRevision == _orderEventRevision[kind];
        MSXFuturesRefreshDiagnostics.log('entrust.http.$source.response', {
          'trace': trace,
          'flowTrace': flowTraceId ?? 'none',
          'elapsedMs': watch.elapsedMilliseconds,
          'generation': requestGeneration,
          'attempt': attempt + 1,
          'applied': applied,
          'count': orders.length,
          'orders': orders.take(20).map((item) =>
              '${item.symbol}:${item.positionSide}:${item.orderSide}:qty=${item.origQty}:filled=${item.executedQty}:state=${item.state}').join(','),
        });
        if (applied) {
          applySnapshot(orders);
          _stateNotifier.setCurrentOrdersStale(kind, false);
          return;
        }
        _stateNotifier.setCurrentOrdersStale(kind, true);
      }
    } catch (error) {
      if (isCurrent()) _stateNotifier.setCurrentOrdersStale(kind, true);
      MSXFuturesRefreshDiagnostics.log('entrust.http.$source.error', {
        'trace': trace,
        'flowTrace': flowTraceId ?? 'none',
        'elapsedMs': watch.elapsedMilliseconds,
        'errorType': error.runtimeType,
      });
    }
  }

  /// 获取ADL信息（自动减仓）
  void _fetchPositionAdlList() {
    if (_canLoadAccountData) {
      final requestGeneration = _accountRequestGuard.generation;
      final requestAccountIdentity = _currentAccountIdentity();
      _apiServer!
          .getPositionAdl(symbol: _symbol, welfareAccountVersion: true)
          .then((value) {
        if (_isCurrentAccountRequest(requestGeneration, requestAccountIdentity)) {
          _stateNotifier.updatePositionAdlList(value);
        }
      });
    }
  }

  /// 接口获取当前用户返佣信息
  void _getProfileInfo() {
    if (_isLogin && _isMasterAccount) {
      final requestGeneration = _accountRequestGuard.generation;
      final requestAccountIdentity = _currentAccountIdentity();
      _invitationRepository!.getProfileInfo().then((value) {
        if (_isCurrentAccountRequest(requestGeneration, requestAccountIdentity)) {
          _stateNotifier.updateProfileInfo(value!);
        }
      }).onError((error, stackTrace) {});
    }
  }

  /// 请求所有余额，和详情、成交补查共用并发保护。
  void _fetchUserBalance() => unawaited(refreshTradingBalances(
      includeList: true, trigger: 'balance-list'));

  /// 请求行情列表-用来获取最新价的
  void _fetchAllCoinTicker() {
    final snapshotRequest = _stateNotifier.beginTickerSnapshot();
    _apiServer!.allCoinTicker().then((value) {
      if (!mounted) return;
      _stateNotifier.updateAllCoinTickerList(value, snapshotRequest: snapshotRequest);
      _refreshMissingPositionPrices();
    }).onError((error, stackTrace) {
      MSXFuturesRefreshDiagnostics.log('position.tickers.snapshot.error', {
        'market': widget.coinType.name, 'errorType': error.runtimeType,
      });
      _refreshMissingPositionPrices();
    });
  }

  MSXFuturesSateNotifier _quoteNotifier(MSXKlineMarketType market) =>
      ref.read(futuresStateProvider(type: market).notifier);

  bool _hasPublicQuoteCatalog(MSXKlineMarketType market) =>
      ref.read(futuresStateProvider(type: market)).allSymbolListComplete ||
      MSXFuturesMarketDataRepository.instance.cachedSymbols(market).isNotEmpty;

  Future<void> _loadPublicQuoteCatalogs() async {
    final market = widget.coinType;
    final peer = market.unifiedFuturesPeer;
    if (peer == null || _loadingPublicQuoteCatalogs) return;
    _loadingPublicQuoteCatalogs = true;
    try {
      await Future.wait([
        for (final type in [market, peer])
          if (!_hasPublicQuoteCatalog(type))
            MSXFuturesMarketDataRepository.instance.load(type),
      ]);
    } catch (error) {
      logger.w('合约行情目录加载失败：${market.name} ${error.runtimeType}');
    } finally {
      _loadingPublicQuoteCatalogs = false;
    }
  }

  // 普通和 RWA 合约的展示名称可以相同，后端原始 symbol 跨两类唯一。
  // 公共单币推送用原始 symbol 查目录，目录未就绪或数据异常时等待 HTTP 快照。
  MSXKlineMarketType? _unscopedQuoteMarket(String symbol) {
    final market = widget.coinType;
    final peer = market.unifiedFuturesPeer;
    if (peer == null) return market;
    if (!_hasPublicQuoteCatalog(market) || !_hasPublicQuoteCatalog(peer)) return null;
    final inMarket = MSXFuturesDataCenter.findSymbolModel(coinType: market, symbol: symbol) != null;
    final inPeer = MSXFuturesDataCenter.findSymbolModel(coinType: peer, symbol: symbol) != null;
    if (inMarket == inPeer) return null;
    return inMarket ? market : peer;
  }

  // 快照和并发键按品种隔离，无法归属的推送通过分市场 HTTP 快照补齐。
  void _refreshMissingPositionPrices({bool refreshUnscoped = false}) {
    if (!mounted || !_isLogin || _apiServer == null) return;
    final market = widget.coinType;
    final state = ref.read(futuresStateProvider(type: market));
    final generation = _accountRequestGuard.generation;
    final contracts = <MSXKlineMarketType, Set<String>>{};
    for (final position in state.allPositionList) {
      if (position.positionSize.decimal <= Decimal.zero) continue;
      final type = MSXFuturesDataCenter.positionQuoteMarket(market, position);
      if (type != null) {
        contracts.putIfAbsent(type, () => {}).add(position.symbol.trim().toLowerCase());
      }
    }
    if (refreshUnscoped && _symbol.isNotEmpty) {
      contracts.putIfAbsent(market, () => {}).add(_symbol.trim().toLowerCase());
    }
    for (final entry in contracts.entries) {
      final type = entry.key;
      final quotes = ref.read(futuresStateProvider(type: type));
      for (final symbol in entry.value) {
        final needsFallback = refreshUnscoped && _unscopedQuoteMarket(symbol) != type;
        final needsLatest = quotes.latestTradeOrTickerPriceFor(symbol).isEmpty;
        if (symbol.isEmpty || (!needsFallback && !needsLatest)) continue;
        final key = '$generation:${type.name}:$symbol';
        if (_positionTickerRequests.add(key)) {
          final repository = type == market ? _apiServer! : MSXFuturesRepository(type: type);
          unawaited(_loadMissingPositionPrice(repository, symbol, key, generation,
              refreshBenchmarks: needsFallback));
        }
      }
    }
    if (refreshUnscoped) unawaited(_loadPublicQuoteCatalogs());
  }

  Future<void> _loadMissingPositionPrice(
    MSXFuturesRepository repository,
    String symbol,
    String key,
    int generation, {
    required bool refreshBenchmarks,
  }) async {
    final pageMarket = widget.coinType;
    final type = repository.type;
    bool isActive() {
      if (!mounted || !_isLogin || widget.coinType != pageMarket ||
          generation != _accountRequestGuard.generation) {
        return false;
      }
      if (refreshBenchmarks && pageMarket == type && _symbol.toLowerCase() == symbol) {
        return true;
      }
      return ref.read(futuresStateProvider(type: pageMarket)).allPositionList.any(
          (position) => position.symbol.trim().toLowerCase() == symbol &&
              position.positionSize.decimal > Decimal.zero &&
              MSXFuturesDataCenter.positionQuoteMarket(pageMarket, position) == type);
    }

    final notifier = _quoteNotifier(type);
    bool isSelected() => ref.read(futuresStateProvider(type: type))
        .symbolM.symbol.toLowerCase() == symbol;

    Future<void> loadBenchmark({required bool mark}) async {
      final snapshotBase = notifier.beginBenchmarkSnapshot(mark: mark);
      final request = mark
          ? repository.oneMarkPrice(symbol: symbol)
          : repository.oneIndexPrice(symbol: symbol);
      final value = await request.timeout(const Duration(seconds: 10));
      if (!isActive() || value.s.trim().toLowerCase() != symbol) return;
      if (mark) {
        if (isSelected()) {
          notifier.updateMarkPrice(value, snapshotBase: snapshotBase);
        } else {
          notifier.updateAllMarkPriceList([value], snapshotBase: snapshotBase);
        }
      } else if (isSelected()) {
        notifier.updateIndexPrice(value, snapshotBase: snapshotBase);
      } else {
        notifier.updateAllIndexPriceList([value], snapshotBase: snapshotBase);
      }
    }

    Future<void> loadLatest() async {
      final snapshotRequest = notifier.beginTickerSnapshot();
      try {
        final ticker = await repository.symbolTicker(symbol: symbol)
            .timeout(const Duration(seconds: 10));
        if (isActive() && ticker != null && ticker.s.trim().toLowerCase() == symbol) {
          if (isSelected()) {
            notifier.updateTicker(ticker, snapshotRequest: snapshotRequest);
          } else {
            notifier.updateAllCoinTickerList([ticker], snapshotRequest: snapshotRequest);
          }
        }
      } catch (error) {
        logger.w('合约最新价快照加载失败：${type.name} ${error.runtimeType}');
      }
      if (!isActive() || _unscopedQuoteMarket(symbol) != type ||
          ref.read(futuresStateProvider(type: type)).latestTradeOrTickerPriceFor(symbol).isNotEmpty) {
        return;
      }
      final trades = await repository.deal(symbol: symbol, num: 30)
          .timeout(const Duration(seconds: 10));
      if (isActive() && _unscopedQuoteMarket(symbol) == type && trades != null) {
        notifier.updateLatestTrades(trades, snapshot: true, positionSymbol: symbol);
      }
    }

    try {
      await Future.wait([
        loadLatest(),
        if (refreshBenchmarks) loadBenchmark(mark: true),
        if (refreshBenchmarks) loadBenchmark(mark: false),
      ]);
    } catch (error) {
      logger.w('合约持仓价格快照加载失败：${type.name} ${error.runtimeType}');
    } finally {
      _positionTickerRequests.remove(key);
    }
  }

  /// 获取所有的指数价格
  void _fetchAllIndexPrice() => _fetchMarketPriceLists(mark: false);

  /// 获取收藏列表
  void _getOptionalList() {
    final requestGeneration = _accountRequestGuard.generation;
    final requestAccountIdentity = _currentAccountIdentity();
    if (widget.coinType.isDemoFutures()) {
      _apiServer!.collectionList().then((value) {
        if (_isCurrentAccountRequest(requestGeneration, requestAccountIdentity)) {
          _stateNotifier.updateOptionalList(value ?? []);
        }
      });
    } else {
      _quotaServer!.getOptionalList(marketType: widget.coinType).then((value) {
        if (!_isCurrentAccountRequest(requestGeneration, requestAccountIdentity)) {
          return;
        }
        final optionalSymbols =
            value?.map((e) => e.symbol ?? '').toList() ?? [];
        _stateNotifier.updateOptionalList(optionalSymbols);
      });
    }
  }

  // 点击高级按钮 设置止盈止损
  void _onTapSenior() {
    // 限价和只做maker委托，校验价格是否输入。价格未输入，弹出提示：请输入价格；
    final state = ref.read(futuresStateProvider(type: widget.coinType));
    final orderType = state.orderType;
    if (orderType == MSXFuturesOrderType.LIMIT ||
        orderType == MSXFuturesOrderType.POST_ONLY ||
        (orderType == MSXFuturesOrderType.TRIGGER &&
            state.isPlanMarketPrice == false)) {
      if (state.priceInputValue.decimal <= 0.decimal) {
        XCMToast.error(context.l10n().jc_enter_price);
        return;
      }
    }
    // 计划委托, 校验触发价
    if (orderType == MSXFuturesOrderType.TRIGGER &&
        state.triggerPriceInputValue.decimal <= 0.decimal) {
      XCMToast.error(context.l10n().jc_enter_trigger_price);
      return;
    }

    // 校验数量是否输入。数量若未输入，弹出提示：请输入数量；
    if (state.isCountValid(context) == false) {
      return;
    }
    // 当用户在下单页面输入止盈止损触发价后点击高级,在止盈止损弹窗中回显交易页面设置的止盈止损触发价
    final stopProvider = stopPLProvider(
        coinType: widget.coinType,
        stopPLType: MSXFuturesStopPLSettingsTabType.order);
    final stopPL = ref.read(stopProvider);
    if (stopPL.pTriggerNormalPrice.decimal > 0.decimal) {
      ref.read(stopProvider.notifier).update(
          (state) => state.copyWith(pTriggerPrice: stopPL.pTriggerNormalPrice));
    }
    if (stopPL.lTriggerNormalPrice.decimal > 0.decimal) {
      ref.read(stopProvider.notifier).update(
          (state) => state.copyWith(lTriggerPrice: stopPL.lTriggerNormalPrice));
    }
    // 未设置高级数据时，初始化价格类型
    if (stopPL.isHighSettings == false) {
      stopPL.initPriceType();
      ref
          .read(stopProvider.notifier)
          .update((state) => state.copyWith(isBuyLong: true));
    }
    showStopPLSettingDialog(context: context, coinType: widget.coinType);
  }

  final _addOrderGuard = MSXFuturesFollowUpSubmissionGuard();

  @protected
  Future<void> submitOrderFromForm(bool isBuy) {
    final market = widget.coinType;
    final symbolId = _symbolM?.id;
    final generation = _accountRequestGuard.generation;
    final identity = _currentAccountIdentity();
    bool isCurrent() =>
        mounted &&
        widget.coinType == market &&
        _symbolM?.id == symbolId &&
        _currentAccountIdentity() == identity &&
        _isCurrentAccountRequest(generation, identity);

    return _addOrderGuard.runOrder(
      isCurrent: isCurrent,
      confirm: () => confirmAddOrder(isBuy, isCurrent),
      preflight: () => canSubmitAddOrder(isCurrent),
      submit: () => submitAddOrder(isBuy, isCurrent),
    );
  }

  /// 从点击起到校验、确认和请求结束，共用同一次提交。
  @protected
  Future<bool> confirmAddOrder(bool isBuy, bool Function() isCurrent) async {
    if (!(MSXUserInfoManager().getUserInfo()?.isCreatLoginPwd ?? false)) {
      await showBasicDialog(
          context: context,
          title: context.l10n().tips,
          content: context.l10n().creat_password_tips,
          negativeText: context.l10n().cancel,
          positiveText: context.l10n().go_create,
          positiveOnPressed: () {
            context.popHybrid();
            MSXSecurityCenterRouters.pushToCreatePasswordPage(context);
          });
      return false;
    }

    MSXFuturesState state =
        ref.read(futuresStateProvider(type: widget.coinType));
    // 是否开通合约
    if (widget.coinType.isOpenFuture != true) {
      await validIsOpenFutures(context, state.symbolM,
          coinType: widget.coinType, showStatusFailure: true);
      return false;
    } else if (_symbolM?.isInnovation == true) {
      // 创新区的校验是否同意风险协议
      final res = await validIsOpenFutures(context, state.symbolM,
          coinType: widget.coinType);
      if (res == false) {
        return false;
      }
    }
    if (!mounted || !isCurrent()) {
      return false;
    }
    // 校验价格、数量、保证金
    if (state.isPriceValid(context, isBuy: isBuy) == false) {
      return false;
    }
    if (state.isCountValid(context, isBuy: isBuy) == false) {
      return false;
    }
    if (state.isCostMarginsValid(context,
            isBuy: isBuy, coinType: widget.coinType) ==
        false) {
      return false;
    }
    if (state.isNominalValid(context, isBuy: isBuy) == false) {
      return false;
    }
    // 校验止盈止损
    if (state.isStopPLValid(context, isBuy: isBuy, coinType: widget.coinType) ==
        false) {
      return false;
    }
    // 校验跟踪委托
    if (state.trackOrderValid(context) == false) {
      return false;
    }
    // 判断是否弹确认窗口。
    final String confirmationSetting;
    switch (state.orderType) {
      case MSXFuturesOrderType.LIMIT:
      case MSXFuturesOrderType.POST_ONLY:
        confirmationSetting = kFuturesSettingsLimitOrderIsOn;
        break;
      case MSXFuturesOrderType.MARKET:
        confirmationSetting = kFuturesSettingsMarketOrderIsOn;
        break;
      case MSXFuturesOrderType.TRIGGER:
        confirmationSetting = kFuturesSettingsPlanOrderIsOn;
        break;
      case MSXFuturesOrderType.TRACKING:
        confirmationSetting = kFuturesSettingsTrackOrderIsOn;
        break;
    }
    if (MSXMMKVUtil.getBool(confirmationSetting) == false) {
      return true;
    }
    return await showOrderConfirmSheet(
          context,
          coinType: widget.coinType,
          isBuy: isBuy,
        ) ==
        true;
  }

  /// 所有确认/免确认入口汇入此处，市价单在实际请求前读取最新合约 session。
  @protected
  Future<bool> canSubmitAddOrder(bool Function() isCurrent) async {
    final state = ref.read(futuresStateProvider(type: widget.coinType));
    if (!needsRwaMarketOrderSessionCheck(widget.coinType, state.orderType)) {
      return true;
    }
    if (!_isLogin) {
      pushToLogin();
      return false;
    }
    final market = widget.coinType;
    final symbol = state.symbolM;
    MSXFuturesMarketOrderDraft snapshot(MSXFuturesState value) =>
        MSXFuturesMarketOrderDraft(
          symbolId: value.symbolM.id,
          side: value.orderSide,
          quantity: value.countInputValue,
          slider: value.sliderValue,
        );
    final draft = snapshot(state);
    bool isCurrentDraft() {
      if (!isCurrent() || !_isLogin) return false;
      final current = ref.read(futuresStateProvider(type: widget.coinType));
      return current.orderType == MSXFuturesOrderType.MARKET &&
          draft.matches(snapshot(current));
    }

    final allowed = await canSubmitFuturesMarketAction(
      context,
      market: market,
      symbol: symbol,
      isCurrent: isCurrentDraft,
    );
    return allowed && isCurrentDraft();
  }

  /// 时段检查通过后执行原有参数校验与下单请求。
  @protected
  Future<void> submitAddOrder(bool isBuy, bool Function() isCurrent) async {
    MSXFuturesState state =
        ref.read(futuresStateProvider(type: widget.coinType));
    final sideType = state.orderSide;
    final orderType = state.orderType;
    final strategyType = state.strategyType;
    final newestPrice = state.latestTradeOrTickerPrice;
    final price = state.priceInputValue.decimal.toString();

    if (!_isLogin) {
      pushToLogin();
      return;
    }
    // 买卖方向
    String orderSide = isBuy ? "BUY" : "SELL";
    // 仓位方向和类型
    String positionSide = "";
    String positionEventSide = "";
    var longShortType = MSXLongShortDirection.LONG;
    if (sideType == MSXPositionDirection.OPEN && isBuy) {
      positionSide = "LONG";
      positionEventSide = '买入开多';
    } else if (sideType == MSXPositionDirection.OPEN && !isBuy) {
      positionSide = "SHORT";
      longShortType = MSXLongShortDirection.SHORT;
      positionEventSide = '卖出开空';
    } else if (sideType == MSXPositionDirection.CLOSE && isBuy) {
      positionSide = "SHORT";
      longShortType = MSXLongShortDirection.SHORT;
      positionEventSide = '买入平空';
    } else if (sideType == MSXPositionDirection.CLOSE && !isBuy) {
      positionSide = "LONG";
      positionEventSide = '卖出平多';
    }
    // 订单生效方式
    var timeInForce = strategyType.title;
    if (orderType == MSXFuturesOrderType.MARKET) {
      timeInForce = "IOC";
    } else if (orderType == MSXFuturesOrderType.POST_ONLY) {
      timeInForce = "GTX";
    }
    // 跟踪委托
    MSXLongShortDirection direction =
        isBuy ? MSXLongShortDirection.LONG : MSXLongShortDirection.SHORT;
    MSXLeverageType leverType = state.getLeverType(direction);
    // count转为张数
    final zhang = ref
        .read(futuresStateProvider(type: widget.coinType))
        .getZhang(longShortType);
    // 确认弹窗期间状态可能改变，提交前再次校验，不能在这里改变数量。
    if (!state.isCountValid(context, isBuy: isBuy) ||
        !state.isPriceValid(context, isBuy: isBuy) ||
        !state.isCostMarginsValid(context, isBuy: isBuy, coinType: widget.coinType) ||
        !state.isNominalValid(context, isBuy: isBuy)) {
      return;
    }
    final orderQuantity = formatFuturesOrderQuantity(zhang);
    final submitTrace = MSXFuturesRefreshDiagnostics.nextTraceId('submit');
    // 止盈止损数据
    final isEnabledStopPL = _isSelectedTpSl;
    final stopState = ref.read(stopPLProvider(
        coinType: widget.coinType,
        stopPLType: MSXFuturesStopPLSettingsTabType.order));
    MSXEventsTrackUtil.track(futuresOrderSubmitClick, properties: {
      'contract_type': widget.coinType.eventTrackType,
      'symbol': _symbol,
      'order_type': orderType.eventName(),
      'trade_direction': positionEventSide,
      'position_type': leverType.positionEventType,
      'trade_rate': state.sliderValue,
      'price': price,
      'quantity': zhang.toDouble(),
      'is_profit_loss': isEnabledStopPL,
      'loss_trigger_price':
          isEnabledStopPL ? stopState.orderTabParams['triggerStopPrice'] : null,
      'profit_trigger_price': isEnabledStopPL
          ? stopState.orderTabParams['triggerProfitPrice']
          : null,
    });

    MSXUserBehaviorTracker().trackButtonClick('合约下单按钮点击，买入开多，卖出开空',
        screenName: '合约主页面',
        extraData: {
          'contract_name': _symbol,
          'trade_mode': orderType.eventName(),
          'trade_direction': positionEventSide,
          'position_type': leverType.positionEventType,
          'trade_rate': state.sliderValue,
          'commission_price': price,
          'commission_number': zhang.toDouble(),
          'is_profit_loss': isEnabledStopPL,
          'loss_trigger_price': isEnabledStopPL
              ? stopState.orderTabParams['triggerStopPrice']
              : null,
          'profit_trigger_price': isEnabledStopPL
              ? stopState.orderTabParams['triggerProfitPrice']
              : null,
          'activationPrice': state.activationPrice.decimal == 0.decimal
              ? null
              : state.activationPrice,
        });
    MSXFuturesRefreshDiagnostics.log('order.submit.start', {
      'trace': submitTrace,
      'symbol': _symbol,
      'coinType': widget.coinType,
      'orderType': orderType,
      'side': orderSide,
      'positionSide': positionSide,
      'positionAction': sideType,
      'quantity': orderQuantity,
      'quantityZhang': zhang,
      'price': orderType == MSXFuturesOrderType.MARKET ? 'market' : price,
      'timeInForce': timeInForce,
      'stopPL': isEnabledStopPL,
    });
    void completeConditionalOrder(String kind) {
      if (!isCurrent()) return;
      MSXFuturesRefreshDiagnostics.log('order.submit.success', {
        'trace': submitTrace,
        'kind': kind,
        'symbol': _symbol,
        'quantity': orderQuantity,
      });
      XCMToast.success(context.l10n().delegated_successfully);
      scheduleTradingBalanceRefresh(
          confirmSettlement: true, trigger: 'post-order-success');
      _dealPositionList(flowTraceId: submitTrace);
      _fetchAllEntrustList(
        trigger: 'post-order-success',
        flowTraceId: submitTrace,
      );
      _clearOrderStopPLDraft();
      eventBus.fire(const MSXJCFuturesOrderNotification(
        isSuccess: true,
        clearOrderStopPL: true,
      ));
    }

    // 下单接口
    if (orderType == MSXFuturesOrderType.TRIGGER) {
      // 计划委托
      final triggerPrice = state.triggerPriceInputValue.decimal;
      final lastPrice = newestPrice.decimal;
      /* 委托类型：
      TAKE_PROFIT(止盈限价单)；STOP(止损限价单)；TAKE_PROFIT_MARKET（止盈市价单）；
      STOP_MARKET（止损市价单）；TRAILING_STOP_MARKET（跟踪止损单）
      */
      var entrustType = "";
      if (state.isPlanMarketPrice && isBuy) {
        entrustType =
            (triggerPrice < lastPrice) ? "TAKE_PROFIT_MARKET" : "STOP_MARKET";
      } else if (state.isPlanMarketPrice && !isBuy) {
        entrustType =
            (triggerPrice < lastPrice) ? "STOP_MARKET" : "TAKE_PROFIT_MARKET";
      } else if (!state.isPlanMarketPrice && isBuy) {
        entrustType = (triggerPrice < lastPrice) ? "TAKE_PROFIT" : "STOP";
      } else if (!state.isPlanMarketPrice && !isBuy) {
        entrustType = (triggerPrice < lastPrice) ? "STOP" : "TAKE_PROFIT";
      }
      // 触发价类型
      final triggerPriceType = state.priceType.triggerPriceType;
      // 止盈止损参数
      var stopPLParams = stopState.orderTabParams;
      final stopPLTriggerPriceType = stopPLParams["triggerPriceType"];
      if (stopPLTriggerPriceType.isNotNullOrEmpty) {
        stopPLParams.remove("triggerPriceType");
        stopPLParams["delegateTriggerPriceType"] = stopPLTriggerPriceType ?? "";
      }
      // 参数求值也可能同步抛错；统一纳入请求流程并在 finally 中关闭 loading。
      await runFuturesOrderRequest(
        showLoading: () => MSXLoading.show(blockTouches: true),
        dismissLoading: () => MSXLoading.dismiss(),
        request: () {
          MSXFuturesRefreshDiagnostics.log('order.submit.invoke', {
            'trace': submitTrace,
            'kind': 'plan',
          });
          return _apiServer!.createPlanOrder(
            diagnosticTraceId: submitTrace,
            symbol: _symbol,
            entrustType: entrustType,
            orderSide: orderSide,
            origQty: orderQuantity,
            positionSide: positionSide,
            timeInForce: state.isPlanMarketPrice ? "IOC" : "GTC",
            stopPrice: state.triggerPriceInputValue,
            triggerPriceType: triggerPriceType,
            price: state.isPlanMarketPrice ? null : price,
            useMsxFee: _useMsxFee,
            stopPLParams: (isEnabledStopPL && sideType == MSXPositionDirection.OPEN)
                ? stopPLParams
                : null,
          );
        },
      ).then((_) {
        completeConditionalOrder('plan');
      }).onError((error, stackTrace) async {
        MSXFuturesRefreshDiagnostics.log('order.submit.error', {
          'trace': submitTrace,
          'kind': 'plan',
          'errorType': error.runtimeType,
          'stack': stackTrace,
        });
        if (isCurrent()) await _handleAddOrderFailure(error);
      });
    } else if (orderType == MSXFuturesOrderType.TRACKING) {
      // 触发价类型
      final triggerPriceType = state.activationPriceType.triggerPriceType;

      Decimal callbackVal = state.callbackVal.decimal;
      Decimal activationPrice = state.activationPrice.decimal;
      // 参数求值也可能同步抛错；统一纳入请求流程并在 finally 中关闭 loading。
      await runFuturesOrderRequest(
        showLoading: () => MSXLoading.show(blockTouches: true),
        dismissLoading: () => MSXLoading.dismiss(),
        request: () {
          MSXFuturesRefreshDiagnostics.log('order.submit.invoke', {
            'trace': submitTrace,
            'kind': 'track',
          });
          return _apiServer!.createTrackOrder(
            diagnosticTraceId: submitTrace,
            symbol: _symbol,
            callback: state.trackType.callbackType,
            orderSide: orderSide,
            origQty: orderQuantity,
            positionSide: positionSide,
            positionType: leverType.positionType,
            triggerPriceType: triggerPriceType,
            callbackVal: "$callbackVal",
            activationPrice:
                activationPrice == 0.decimal ? null : "$activationPrice",
            useMsxFee: _useMsxFee,
          );
        },
      ).then((_) {
        completeConditionalOrder('track');
      }).onError((error, stackTrace) async {
        MSXFuturesRefreshDiagnostics.log('order.submit.error', {
          'trace': submitTrace,
          'kind': 'track',
          'errorType': error.runtimeType,
          'stack': stackTrace,
        });
        if (isCurrent()) await _handleAddOrderFailure(error);
      });
    } else {
      // 接口: 限价单/市价单/maker
      final requestWatch = Stopwatch()..start();
      // 参数求值也可能同步抛错；统一纳入请求流程并在 finally 中关闭 loading。
      await runFuturesOrderRequest(
        showLoading: () => MSXLoading.show(blockTouches: true),
        dismissLoading: () => MSXLoading.dismiss(),
        request: () {
          MSXFuturesRefreshDiagnostics.log('order.submit.invoke', {
            'trace': submitTrace,
            'kind': 'order',
          });
          final useMsxFee = _useMsxFee;
          final stopPLParams =
              (isEnabledStopPL && sideType == MSXPositionDirection.OPEN)
                  ? stopState.orderTabParams
                  : null;
          MSXFuturesRefreshDiagnostics.log('order.submit.arguments-ready', {
            'trace': submitTrace,
            'repositoryAvailable': _apiServer != null,
          });
          return _apiServer!.createOrder(
            diagnosticTraceId: submitTrace,
            symbol: _symbol,
            orderSide: orderSide,
            orderType: orderType == MSXFuturesOrderType.MARKET ? "MARKET" : "LIMIT",
            price: price,
            origQty: orderQuantity,
            positionSide: positionSide,
            timeInForce: timeInForce,
            useMsxFee: useMsxFee,
            stopPLParams: stopPLParams,
          );
        },
      ).then((_) {
        if (!isCurrent()) return;
        MSXFuturesRefreshDiagnostics.log('order.submit.success', {
          'trace': submitTrace,
          'kind': 'order',
          'elapsedMs': requestWatch.elapsedMilliseconds,
          'symbol': _symbol,
          'side': orderSide,
          'positionSide': positionSide,
          'quantity': orderQuantity,
        });
        XCMToast.success(context.l10n().delegated_successfully);
        scheduleTradingBalanceRefresh(
            confirmSettlement: true, trigger: 'post-order-success');
        _dealPositionList(flowTraceId: submitTrace);
        _fetchAllEntrustList(
          trigger: 'post-order-success',
          flowTraceId: submitTrace,
        );

        /// 下单成功
        _clearOrderStopPLDraft();
        eventBus.fire(const MSXJCFuturesOrderNotification(
          isSuccess: true,
          clearOrderStopPL: true,
        ));
      }).onError((error, stackTrace) async {
        MSXFuturesRefreshDiagnostics.log('order.submit.error', {
          'trace': submitTrace,
          'kind': 'order',
          'elapsedMs': requestWatch.elapsedMilliseconds,
          'errorType': error.runtimeType,
          'stack': stackTrace,
        });
        if (isCurrent()) await _handleAddOrderFailure(error);
      });
    }
  }

  Future<void> _handleAddOrderFailure(Object? error) async {
    unawaited(_dealPositionList());
    if (!msxOrderOutcomeIsUnknown(error)) return;

    // 请求可能已被服务端受理。刷新持仓与委托，并提示用户核对后再主动下单。
    unawaited(_fetchAllEntrustList(trigger: 'post-order-unknown'));
    await showBasicDialog(
      context: context,
      content: context.l10n().futures_order_outcome_unknown,
      barrierDismissible: false,
      positiveText: context.l10n().ok,
    );
  }

  /// 下单成功后清空本次订单的止盈止损草稿，失败时保留输入便于修改重试。
  void _clearOrderStopPLDraft() {
    final provider = stopPLProvider(
      coinType: widget.coinType,
      stopPLType: MSXFuturesStopPLSettingsTabType.order,
    );
    ref.read(provider.notifier).state =
        ref.read(provider).resetOrderDraft();
  }

  /// 直接用这个方法引入现货交易的页面组件
  Widget _getBody() {
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
      ),
      child: Column(
        children: [
          MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          MSXTradeAnnouncementWidget(
            announcements: _acivityList,
            onClose: () {
              MSXNotificationPopularActivityUtils()
                  .closeAllLetterNotice(2, _acivityList);
              _acivityList = [];
              setState(() {});
            },
            onAnnouncementClickCallback: (announce) {
              MSXNotificationPopularActivityUtils()
                  .closeLetterNotice(2, announce);
              _acivityList.remove(announce);
              MSXEventsTrackUtil.track(futuresAnnouncementClick, properties: {
                'announcement_id': announce.id,
                'contract_type': MSXKlineMarketType.uType.eventTrackType
              });
              setState(() {});
            },
          ),
          MSXMainTipsWarningWidget(content: _maintenanceTips?.content),
          // 币种 K线 更多
          MSXJCFuturesHeadMarketWidget(
              coinType: widget.coinType,
              isShowPowerSubsidy: _isShowFutureSubsidy,
              openFuturesDrawer: (coinType) async {
                /// 显示侧边栏
                widget.openFuturesDrawer(coinType);
                final result =
                    await MSXMarketFuture.openSpotDrawer(
                  context: context,
                  initialMarketType: widget.coinType,
                  useTradePairSheet: true,
                );
                if (result != null) {
                  _symbolChangeController.changeFuturesSymbol(
                    result.symbolModel,
                    marketType: result.marketType,
                  );
                }
              },
              onSettingsChanged: () {
                if (mounted) _localAllDataStore();
              },
              // 内屏固定展示完整图表，不显示只控制单屏迷你图表的开合按钮。
              jcMiniKlinePosition: !MSXDuoLayout.twoPane(
                      context, BoxConstraints.tight(MediaQuery.sizeOf(context)))
                  ? _jcMiniKlinePosition
                  : MSXJCMiniKlinePosition.none,
              miniKlineExpand: miniKlineExpand,
              onMiniKlineClick: (expand) {
                MSXUserBehaviorTracker()
                    .trackButtonClick('MineKline按钮点击', screenName: '合约主页面');
                setState(() {
                  miniKlineExpand = expand;
                });
              }),
          // 加载失败横条暂时隐藏，保留实现便于后续恢复。
          // if (!_hasUsableConfig)
          //   MSXTradeConnectionBanner(
          //     isLoading: _isConfigLoading,
          //     onRetry: _initPageData,
          //   ),
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  children: [
                    // 交易区和列表
                    Expanded(
                      child: Stack(
                        children: [
                          SmartRefresher(
                            controller: _refreshController!,
                            enablePullUp: false,
                            enablePullDown: true,
                            onRefresh: () async {
                              //重置暂未开通合约状态
                              widget.coinType.setIsRefuseOpenFuture(false);
                              await refreshTradingData();
                              await Future.delayed(const Duration(seconds: 2));
                              if (mounted) _refreshController!.refreshCompleted();
                            },
                            child: CustomScrollView(
                              controller: _scrollController,
                              slivers: [
                                SliverToBoxAdapter(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    children: [
                                      // 交易区
                                      _getOrderFormAndBookStackView(),
                                      // 市场提示
                                      _getMarketTipsView(),
                                      // 合约广告位
                                      const MSXFuturesBannerWidget(),

                                      /// 合约补贴计划
                                      MSXFuturesSubisidyView(
                                        isShowFutureSubsidy:
                                            _isShowFutureSubsidy,
                                        bannerList: bannerList,
                                        trailingClose: () {
                                          setState(() {
                                            bannerList = [];
                                          });
                                        },
                                        onBannerClick: (banner) {},
                                      ),
                                    ],
                                  ),
                                ),
                                // 列表横栏：进入列表区域后吸顶，便于在持仓卡片间切换页面。
                                // 上方保留 8.5px 间距，避免横栏与交易区内容紧贴。
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 8.5),
                                ),
                                ...buildTradingTabSlivers(context),
                                // 底部让出80导航栏高度，避免滑到底部展示不全
                                const SliverToBoxAdapter(child: SizedBox(height: 80)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 底部布局固定在可滚动内容下方，不随持仓/委托列表滚动。
                    _buildBottomMiniKline(),
                  ],
                ),
              ],
            ),
          ),

        ],
      ),
    );
  }

  /// 合约交易页的吸顶页签和当前列表，配置未就绪时展示配置状态。
  @protected
  List<Widget> buildTradingTabSlivers(BuildContext context) => [
        SliverPersistentHeader(
          pinned: true,
          delegate: _MSXFuturesTradeTabHeaderDelegate(
            tabController: _tabController,
            coinType: widget.coinType,
            couponListAvailable: _hasUsableConfig,
            onCouponsTabTap: _refreshCouponTab,
            backgroundColor: context.cvColors().bgFirst,
          ),
        ),
        if (_hasUsableConfig)
          _getTabBarView()
        else
          MSXSpotUnavailableOrders(
            isLoading: _isConfigLoading,
            onRetry: () => _initPageData(forceConfigRefresh: true),
          ),
      ];

  /// 获取合约下面的列表
  /// 底部布局收起时保留 K 线标题栏，展开时展示图表内容。
  final _duoMiniChartKey = GlobalKey();

  Widget _buildDuoChart(bool wide) {
    if (!_hasUsableConfig) return const SizedBox.shrink();
    return MSXTradeKlineSlot(
      position: _jcMiniKlinePosition,
      slot: MSXJCMiniKlinePosition.top,
      expanded: miniKlineExpand,
      expandedTrading: wide,
      builder: (initiallyOpen) => MSXMiniKlineWidget(
        key: _duoMiniChartKey,
        controller: _miniKlineController!,
        marketType: widget.coinType.value,
        symbol: _symbol,
        isOpen: initiallyOpen,
        expandedTrading: wide,
        expandedPricePrecision: _symbolM?.pricePrecision,
        isTop: true,
        onCrossLinePriceChange: (value) {
          if (_canClickInputPrice && value != null) {
            Future.delayed(const Duration(milliseconds: 100)).then((_) {
              if (!mounted) return;
              String price = value.decimal
                  .formatString(digits: _symbolM?.pricePrecision ?? 1)
                  .removeGroupingSeparator()
                  .toString();
              _stateNotifier.updatePriceInputFillValue(price, true);
            });
          }
        },
        onMiniKlineClose: () {
          setState(() {
            miniKlineExpand = false;
          });
        },
      ),
    );
  }

  Widget _buildBottomMiniKline() {
    if (MSXDuoLayout.twoPane(
      context,
      BoxConstraints.tight(MediaQuery.sizeOf(context)),
    )) {
      return const SizedBox.shrink();
    }
    if (!_hasUsableConfig) return const SizedBox.shrink();
    return MSXTradeKlineSlot(
      position: _jcMiniKlinePosition,
      slot: MSXJCMiniKlinePosition.bottom,
      expanded: miniKlineExpand,
      builder: (initiallyOpen) => MSXMiniKlineWidget(
        key: _duoMiniChartKey,
        isOpen: initiallyOpen,
        onMiniKlineClose: () => setState(() => miniKlineExpand = false),
        controller: _miniKlineController!,
        marketType: widget.coinType.value,
        symbol: _symbol,
        onCrossLinePriceChange: (value) {
          if (_canClickInputPrice && value != null) {
            Future.delayed(const Duration(milliseconds: 100)).then((_) {
              if (!mounted) return;
              final price = value.decimal
                  .formatString(digits: _symbolM?.pricePrecision ?? 1)
                  .removeGroupingSeparator()
                  .toString();
              _stateNotifier.updatePriceInputFillValue(price, true);
            });
          }
        },
      ),
    );
  }

  /// 获取合约下面的列表
  Widget _getTabBarView() {
    final futuresPageTypes = visibleFuturesPages(
      ref.read(futuresStateProvider(type: widget.coinType))
          .futuresPageTypes,
    );
    if (_tabIndex >= _tabController.length) {
      _tabIndex = 0;
    }
    if (futuresPageTypes.isEmpty) {
      return const SizedBox();
    }
    if (_tabIndex >= futuresPageTypes.length || _tabIndex < 0) {
      _tabIndex = 0;
    }
    final MSXJCFuturesPageType pageType = futuresPageTypes[_tabIndex];

    if (pageType == MSXJCFuturesPageType.position) {
      /// 持仓
      return MSXJCFuturesPositionPageWidget(
        coinType: widget.coinType,
        symbolChangeCallBack: (symbol) {
          _changeSymbolData(symbol: symbol);
          _scrollController?.jumpTo(0);
        },
        onPositionSymbolChanged: (market, symbol) {
          if (market == widget.coinType) {
            _changeSymbolData(symbol: symbol.symbol);
          } else {
            _symbolChangeController.changeFuturesSymbol(symbol, marketType: market);
          }
          _scrollController?.jumpTo(0);
        },
        closePositionCallback: (_, __) => _dealPositionList(),
        dealPosition: () async {
          await _dealPositionList();
        },
      );
    } else if (pageType == MSXJCFuturesPageType.orders) {
      /// 当前委托
      return MSXJCFuturesCurrentDelegationPageWidget(
        coinType: widget.coinType,
        onSymbolChanged: (market, config) {
          if (market == widget.coinType) {
            _changeSymbolData(symbol: config.symbol);
          } else {
            _symbolChangeController.changeFuturesSymbol(config, marketType: market);
          }
          _scrollController?.jumpTo(0);
        },
        symbolChangeCallBack: (symbol) {
          _changeSymbolData(symbol: symbol);
          _scrollController?.jumpTo(0);
        },
      );
    }
    else if (pageType == MSXJCFuturesPageType.coupons) {
      return MSXFuturesCouponsTabSliver(
        key: ValueKey('futures_coupons_tab_${widget.coinType.value}'),
        coinType: widget.coinType,
        refreshVersion: _couponTabRefreshVersion,
      );
    }
    else {
      return const SizedBox();
    }
  }

  // 市场提示内容
  Widget _getMarketTipsView() {
    return Consumer(builder: (context, ref, child) {
      final config = ref.watch(futuresStateProvider(type: widget.coinType)
          .select((v) => v.marketTipsConfig));
      bool isShow =
          _isShowMarketTips && (config.tipsType == 2 || config.tipsType == 3);
      bool isMore = config.link.isNotNullOrEmpty;
      // if (kDebugMode) {
      //   isShow = true;
      // }
      final bool isDark = MSXKlineStockNoticeBanner.resolveIsDark(context);
      final Color backgroundColor = isDark
          ? MSXKlineStockNoticeBanner.darkBackgroundColor
          : MSXKlineStockNoticeBanner.lightBackgroundColor;
      final Color foregroundColor = isDark
          ? MSXKlineStockNoticeBanner.darkTextColor
          : MSXKlineStockNoticeBanner.lightTextColor;
      return Visibility(
        visible: isShow,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              SizedBox(
                height: 18,
                child: Center(
                  child: SvgPicture.asset(
                    ImagesIconAsset.assetSvgCircleFilledWarning,
                    height: 16,
                    width: 16,
                    colorFilter: const ColorFilter.mode(
                      MSXKlineStockNoticeBanner.warningIconColor,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 18 / 12,
                      color: foregroundColor,
                    ),
                    children: [
                      TextSpan(
                        text: config.content ?? "",
                      ),
                      if (isMore)
                        TextSpan(
                          text: ' ${context.l10n().learn_more}',
                          style: const TextStyle(
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              pushToWebView(url: config.link);
                            },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    _isShowMarketTips = false;
                  });
                },
                child: SizedBox(
                  height: 18,
                  child: Center(
                    child: SvgPicture.asset(
                      ImagesIconAsset.assetSvgClose,
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        foregroundColor,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // 下单区和盘口区
  Widget _getOrderFormAndBookStackView() {
    // 两个保活的合约 Tab 直接监听同一偏好，避免各自缓存旧布局。
    return MSXFuturesOrderLayout(
      preference: MSXFuturesOrderLayoutPreference.instance,
      chartBuilder: _buildDuoChart,
      formBuilder: (width, layout) => _orderLeftWidget(
        tradeFormStackWidth: width,
        orderLayoutType: layout,
      ),
      bookBuilder: (width, layout) => _orderRightWidget(
        tradeFormBookWidth: width,
        orderLayoutType: layout,
      ),
    );
  }

  /// 左边下单的区域
  Widget _orderLeftWidget({
    required double tradeFormStackWidth,
    required MSXJCOrderLayoutType orderLayoutType,
  }) {
    if (!_hasUsableConfig) {
      if (widget.coinType == MSXKlineMarketType.rwaFutures) {
        return const MSXFuturesUnavailableForm(
          height: 480,
          isRwa: true,
        );
      }
      return const MSXSpotUnavailablePanel(
        height: 480,
      );
    }
    return SizedBox(
      width: tradeFormStackWidth,
      child: MSXFuturesOrderFormGate(
        controller: _feeDeductionController,
        placeholder: ExcludeSemantics(
          child: IgnorePointer(
            child: MSXFuturesUnavailableForm(
              key: const ValueKey('futures_fee_overview_loading'),
              height: 480,
              isRwa: widget.coinType == MSXKlineMarketType.rwaFutures,
              alignLeft: orderLayoutType == MSXJCOrderLayoutType.left,
            ),
          ),
        ),
        child: MSXJCFuturesTradeFormStackWidget(
          feeDeductionController: _feeDeductionController,
          width: tradeFormStackWidth,
          coinType: widget.coinType,
          isShowForbid: _isShowForbid,
          isShowValidCoupons: _isShowValidCoupons &&
              widget.coinType != MSXKlineMarketType.rwaFutures,
          orderLayoutType: orderLayoutType,
          tpSlCallBack: (isSelected) {
            setState(() {
              // 关闭止盈止损时清空数据
              if (!isSelected) {
                ref
                    .read(stopPLProvider(
                            coinType: widget.coinType,
                            stopPLType: MSXFuturesStopPLSettingsTabType.order)
                        .notifier)
                    .state = MSXFuturesStopPLState.init();
              }
              _stateNotifier.updateIsEnabledProfitLoss(isSelected);
              _isSelectedTpSl = isSelected;
            });
          },
          activatePriceBack: (isSelected) {
            setState(() {
              _stateNotifier.updateIsSelectedActivatePrice(isSelected);
              _isSelectedActivatePrice = isSelected;
              _isSelectedTpSl = false;
            });
          },
          orderTypeCallback: (orderType) {
            setState(() {
              _isSelectedTpSl = false;
              _stateNotifier.updateIsEnabledProfitLoss(false);
            });
          },
          unitCallBack: () {
            showUnitSettingDialog(context: context, coinType: widget.coinType);
          },
          longShortCallBack: (v) {
            if (!_isLogin) {
              pushToLogin();
              return;
            }
            final lsType = v == MSXJCStoreType.longStore
                ? MSXLongShortDirection.LONG
                : MSXLongShortDirection.SHORT;
            ref.read(longshortProvider.notifier).state = lsType;
            Navigator.of(context).push(MSXPerformancePageRoute(
              builder: (b) {
                final fState =
                    ref.read(futuresStateProvider(type: widget.coinType));
                final p = fState.allPositionList.firstWhereOrNull((e) =>
                    e.positionSide == lsType.value &&
                    e.symbol == _symbol &&
                    e.welfareAccount == false);
                return MSXFuturesAdjustLeverPage(
                  coinType: widget.coinType,
                  longShortType: lsType,
                  symbolM: fState.symbolM,
                  positionM: p,
                );
              },
            ));
          },
          seniorCallBack: () {
            MSXUserBehaviorTracker()
                .trackButtonClick('止盈止损高级/编辑按钮点击', screenName: '合约主页面');
            _onTapSenior();
          },
          openCloseCallBack: (value) {
            _stateNotifier.updateOrderSide(value);
            setState(() {
              _isSelectedTpSl = false;
              _orderSide = value;
            });
          },
          addOrderCallback: (isBuy) => unawaited(submitOrderFromForm(isBuy)),
        ),
      ),
    );
  }

  /// 右边的盘口数据、开盘倒计时、暂停交易逻辑
  Widget _orderRightWidget({
    required double tradeFormBookWidth,
    required MSXJCOrderLayoutType orderLayoutType,
  }) {
    if (!_hasUsableConfig) {
      if (widget.coinType == MSXKlineMarketType.rwaFutures) {
        return const MSXFuturesUnavailableBook(height: 480);
      }
      return const MSXSpotUnavailablePanel(height: 480, isOrderBook: true);
    }
    if (!_isOpenSoon) {
      // 是否显示开盘倒计时
      return SizedBox(
        width: tradeFormBookWidth,
        child: MSXJCFuturesOpenSoonWidget(
          symbol: _symbol,
          width: tradeFormBookWidth,
          currentTime: _currentTime,
          endTime: _openTime,
          complete: () {
            setState(() {
              _isOpenSoon = true;
            });
          },
        ),
      );
    } else if (_isInSettlement) {
      // 是否显示交割结算中
      return SizedBox(
        width: tradeFormBookWidth,
        child: const MSXJCFuturesSettlementView(),
      );
    } else {
      return MSXJCFuturesTradeBookStackWidget(
        width: tradeFormBookWidth,
        coinType: widget.coinType,
        isShowForbid: _isShowForbid,
        isShowValidCoupons: _isShowValidCoupons &&
            widget.coinType != MSXKlineMarketType.rwaFutures,
        orderLayoutType: orderLayoutType,
        fetchSettleTimeCallBack: () async {
          // 普通、模拟与 RWA 合约共用到点立即刷新规则；API 和 Provider 仍按当前市场隔离。
          // 请求中切币或页面销毁时丢弃旧响应，交割日期不触发资金费率刷新。
          if (usesFuturesFundingCountdown(widget.coinType,
              isDelivery: _symbolM?.isDelivery == true)) {
            return _refreshFundRate();
          }
        },
      );
    }
  }

  /// 用户余额
  @override
  void didReceiveFuturesUserBalanceData(MSXFuturesBalance data) {
    if (!mounted || !_isLogin) {
      MSXFuturesRefreshDiagnostics.log('balance.websocket.page.ignored', {
        'wsTrace': data.diagnosticWsTraceId, 'market': widget.coinType.name,
        'reason': !mounted ? 'disposed' : 'logged-out',
      });
      return;
    }
    final previous = ref.read(futuresStateProvider(type: widget.coinType)).balanceM.toMap();
    // 普通/RWA 的新 WS 余额同时使旧详情和列表快照失效。
    _balanceRevision++;
    _balanceWsCount++;
    final m = MSXFuturesBalanceModel.fromBalance(data);
    _stateNotifier.updateBalanceM(m);
    final cached = ref.read(futuresStateProvider(type: widget.coinType))
        .balanceModelList.firstWhereOrNull((item) =>
            item.coin.toLowerCase() == m.coin.toLowerCase());
    MSXFuturesBalanceDiagnostics.log('balance.websocket.page.applied',
      fieldsMap: m.toMap(), previous: previous,
      context: {
        'wsTrace': data.diagnosticWsTraceId, 'market': widget.coinType.name,
        'revision': _balanceRevision, 'balanceWsCount': _balanceWsCount,
        'matchesSettlementCoin': _symbolM?.buySymble.toLowerCase() == m.coin.toLowerCase(),
        'cacheMatchesIncoming': cached != null && mapEquals(cached.toMap(), m.toMap()),
      });
  }

  bool _hasSameNameInBothFuturesMarkets(String symbol) =>
      [MSXKlineMarketType.uType, MSXKlineMarketType.rwaFutures].every((market) =>
          MSXFuturesDataCenter.findSymbolModel(coinType: market, symbol: symbol) != null);

  void _resolvePositionAssetType(MSXFuturesPositionModel position) {
    final market = futuresPositionMarket(position, tab: widget.coinType,
        contains: (market, symbol) => MSXFuturesDataCenter.findSymbolModel(
            coinType: market, symbol: symbol) != null);
    position.assetType = market?.accountAssetType;
  }

  /// 用户仓位
  @override
  void didReceiveFuturesUserPositionData(MSXFuturesPosition data) {
    if (!mounted || !_isLogin) return;
    MSXFuturesRefreshDiagnostics.log('position.websocket.received', {
      'wsTrace': data.diagnosticWsTraceId,
      'symbol': data.symbol,
      'side': data.positionSide,
      'underlyingType': data.underlyingType,
      'coinType': widget.coinType,
      'welfareAccount': data.welfareAccount,
      'size': data.positionSize,
      'closeOrderSize': data.closeOrderSize,
      'availableCloseSize': data.availableCloseSize,
      'openOrderSize': data.openOrderSize,
      'entryPrice': data.entryPrice,
    });
    // 全部平仓时，U本位页面会收到币本位的数据，需要拦截
    if (data.underlyingType != _symbolM?.underlyingType) {
      MSXFuturesRefreshDiagnostics.log('position.websocket.ignored', {
        'wsTrace': data.diagnosticWsTraceId,
        'symbol': data.symbol,
        'reason': 'underlying-type-mismatch',
      });
      return;
    }
    _positionWsRevision++;
    _lastPositionWsAt = DateTime.now();

    final oldList =
        ref.read(futuresStateProvider(type: widget.coinType)).allPositionList;
    final m = MSXFuturesPositionModel.fromPosition(data);
    _resolvePositionAssetType(m);
    if (m.assetType == null && widget.coinType.accountAssetType != null) {
      final matches = oldList.where((item) =>
          item.symbol.toLowerCase() == m.symbol.toLowerCase() &&
          item.positionSide == m.positionSide &&
          item.welfareAccount == m.welfareAccount).toList();
      if (matches.length > 1 || _hasSameNameInBothFuturesMarkets(m.symbol)) {
        unawaited(_positionReconciler.refresh());
        return;
      }
      if (matches.length == 1) m.assetType = matches.single.assetType;
    }
    if (!_positionSnapshotGuard.updateFromWebsocket(m)) {
      // 旧消息或重复消息不覆盖状态，仍主动核对完整 HTTP 并安排稍后复查。
      unawaited(_positionReconciler.refresh());
      _positionReconciler.schedule();
      return;
    }
    // WS 到达时直接更新对应仓位；较新的 WS 状态会覆盖滞后的 HTTP 快照。
    // 更改引用创建纯新列表
    var newList =
        oldList.map((e) => MSXFuturesPositionModel.fromMap(e.toMap())).toList();
    bool found = false;
    String? previousSize;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (futuresPositionKey(old) == futuresPositionKey(m)) {
        found = true;
        previousSize = old.positionSize;
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found) {
      // 体验金放最前面
      if (m.welfareAccount) {
        newList = [m, ...newList];
      } else if (m.symbol == _symbol) {
        newList = [m, ...newList];
      } else {
        newList = [...newList, m];
      }
    }
    if (newList.isEmpty) {
      newList = [];
    }
    _stateNotifier.updateAllPositionList(newList);
    MSXFuturesRefreshDiagnostics.log('position.websocket.applied', {
      'wsTrace': m.diagnosticWsTraceId,
      'symbol': m.symbol,
      'side': m.positionSide,
      'foundExisting': found,
      'previousSize': previousSize ?? 'absent',
      'welfareAccount': m.welfareAccount,
      'coinType': widget.coinType,
      'size': m.positionSize,
      'closeOrderSize': m.closeOrderSize,
      'availableCloseSize': m.availableCloseSize,
      'openOrderSize': m.openOrderSize,
      'listCount': newList.length,
    });
  }

  bool _resolveOrderEvent(
    MSXFuturesOrderModel order,
    MSXFuturesEntrustTabType kind,
    List<MSXFuturesOrderModel> previous,
  ) {
    if (widget.coinType.accountAssetType == null) return true;
    final id = futuresOrderId(order, kind);
    if (id.isEmpty || id == '0') return false;
    final candidates = previous.where((item) =>
        futuresOrderId(item, kind) == id &&
        (order.assetType == null || item.assetType == order.assetType) &&
        (order.symbol.isEmpty ||
            item.symbol.toLowerCase() == order.symbol.toLowerCase())).toList();
    if (candidates.length > 1) return false;
    if (candidates.length == 1) {
      if (order.assetType == null &&
          _hasSameNameInBothFuturesMarkets(candidates.single.symbol)) {
        return false;
      }
      order.assetType ??= candidates.single.assetType;
      if (order.symbol.isEmpty) order.symbol = candidates.single.symbol;
    }
    if (order.symbol.isEmpty) return false;
    final market = futuresOrderMarket(order, widget.coinType,
        (market, symbol) => MSXFuturesDataCenter.findSymbolModel(
            coinType: market, symbol: symbol) != null);
    if (market == null) return false;
    order.assetType = market.accountAssetType;
    return true;
  }

  /// 用户止盈止损
  @override
  void didReceiveFuturesUserProfitData(MSXFuturesProfitOrder data) {
    if (!mounted || !_isLogin) return;
    final m = MSXFuturesOrderModel.fromProfitOrder(data);
    // 触发只代表开始平仓，不直接删除持仓；通过两轮快照确认成交后的实际余额。
    if (shouldReconcileFuturesPosition(m, isProfitEvent: true)) {
      _positionReconciler.schedule();
    }
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allStopPLEntrustList;
    const kind = MSXFuturesEntrustTabType.stopPL;
    if (!_resolveOrderEvent(m, kind, oldList)) return;
    _orderEventRevision.update(kind, (revision) => revision + 1, ifAbsent: () => 1);
    final key = futuresOrderKey(m, kind);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.stopPL.received', {
      'symbol': m.symbol,
      'side': m.positionSide,
      'orderSide': m.orderSide,
      'quantity': m.origQty,
      'executedQty': m.executedQty,
      'state': m.state,
      'remove': m.needRemove,
    });
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (futuresOrderKey(old, kind) == key) {
        found = true;
        if (m.needRemove) {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found && m.neeAdd) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }
    _stateNotifier.updateAllStopPLEntrustList(newList);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.stopPL.applied', {
      'symbol': m.symbol,
      'listCount': newList.length,
      'foundExisting': found,
    });
  }

  /// 私有成交事件补查余额；不依赖余额 WS 一定到达，也不按成交量自行扣款。
  void didReceiveFuturesUserTradeData(MSXFuturesTradeOrder data) {
    if (!mounted || !_isLogin) return;
    scheduleTradingBalanceRefresh(
        confirmSettlement: true, trigger: 'trade-websocket');
  }

  /// 用户订单
  @override
  void didReceiveFuturesUserOrderData(MSXFuturesOrder data) {
    if (!mounted || !_isLogin) return;
    final m = MSXFuturesOrderModel.fromOrder(data);
    if (m.state == 'FILLED' || m.state == 'PARTIALLY_FILLED') {
      scheduleTradingBalanceRefresh(
          confirmSettlement: true, trigger: 'order-websocket-fill');
    }
    if (shouldReconcileFuturesPosition(m)) _positionReconciler.schedule();
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allLimitMarketEntrustList;
    const kind = MSXFuturesEntrustTabType.limit;
    if (!_resolveOrderEvent(m, kind, oldList)) return;
    _orderEventRevision.update(kind, (revision) => revision + 1, ifAbsent: () => 1);
    final key = futuresOrderKey(m, kind);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.order.received', {
      'symbol': m.symbol,
      'side': m.positionSide,
      'orderSide': m.orderSide,
      'quantity': m.origQty,
      'executedQty': m.executedQty,
      'state': m.state,
      'remove': m.needRemove,
    });
    m.type = "ORDER";
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (futuresOrderKey(old, kind) == key) {
        found = true;
        if (m.needRemove || m.state == "FILLED") {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found && m.neeAdd) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }

    _stateNotifier.updateAllLimitMarketEntrustList(newList);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.order.applied', {
      'symbol': m.symbol,
      'listCount': newList.length,
      'foundExisting': found,
      'quantity': m.origQty,
      'executedQty': m.executedQty,
      'state': m.state,
    });
  }

  /// 用户计划委托
  @override
  void didReceiveFuturesUserEntrustData(MSXFuturesOrder data) {
    if (!mounted || !_isLogin) return;
    final m = MSXFuturesOrderModel.fromOrder(data);
    if (m.state == 'FILLED' || m.state == 'PARTIALLY_FILLED') {
      scheduleTradingBalanceRefresh(
          confirmSettlement: true, trigger: 'plan-websocket-fill');
    }
    if (shouldReconcileFuturesPosition(m)) _positionReconciler.schedule();
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allPlanEntrustList;
    const kind = MSXFuturesEntrustTabType.plan;
    if (!_resolveOrderEvent(m, kind, oldList)) return;
    _orderEventRevision.update(kind, (revision) => revision + 1, ifAbsent: () => 1);
    final key = futuresOrderKey(m, kind);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.plan.received', {
      'symbol': m.symbol,
      'side': m.positionSide,
      'orderSide': m.orderSide,
      'quantity': m.origQty,
      'executedQty': m.executedQty,
      'state': m.state,
      'remove': m.needRemove,
    });
    m.id = int.tryParse(m.entrustId) ?? m.id;
    m.type = "ENTRUST";
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      // if (old.entrustId == m.entrustId) {
      // http数据无entrustId，使用id
      if (futuresOrderKey(old, kind) == key) {
        found = true;
        if (m.needRemove) {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        break;
      }
    }
    // 新增对象
    if (!found && m.neeAdd) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }

    _stateNotifier.updateAllPlanEntrustList(newList);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.plan.applied', {
      'symbol': m.symbol,
      'listCount': newList.length,
      'foundExisting': found,
    });
  }

  /// 跟踪委托
  @override
  void didReceiveFuturesUserTrackEntrustData(MSXFuturesOrderModel data) {
    if (!mounted || !_isLogin) return;
    final oldList = ref
        .read(futuresStateProvider(type: widget.coinType))
        .allTrackOrdersList;
    final m = data;
    const kind = MSXFuturesEntrustTabType.tracking;
    if (!_resolveOrderEvent(m, kind, oldList)) return;
    _orderEventRevision.update(kind, (revision) => revision + 1, ifAbsent: () => 1);
    final key = futuresOrderKey(m, kind);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.track.received', {
      'symbol': m.symbol,
      'side': m.positionSide,
      'quantity': m.origQty,
      'executedQty': m.executedQty,
      'state': m.state,
      'remove': m.needRemove,
    });
    var newList =
        oldList.map((e) => MSXFuturesOrderModel.fromMap(e.toMap())).toList();
    bool found = false;
    for (var i = 0; i < newList.length; i++) {
      final old = newList[i];
      if (futuresOrderKey(old, kind) == key) {
        if (m.needRemove) {
          newList.remove(old);
          break;
        }
        newList[i] = m; // 覆盖已有对象
        found = true;
        break;
      }
    }
    // 新增对象
    if (!found && m.neeAdd) {
      newList = [m, ...newList];
    }
    if (newList.isEmpty) {
      newList = [];
    }

    _stateNotifier.updateAllTrackOrdersList(newList);
    MSXFuturesRefreshDiagnostics.log('entrust.websocket.track.applied', {
      'symbol': m.symbol,
      'listCount': newList.length,
      'foundExisting': found,
    });
  }

  // MARK: - MSXFuturesHomeListener
  /// 资金费率
  @override
  void didReceiveFuturesFundRateData(MSXFuturesFundRate data, String symbol) {
    if (symbol == _symbol) {
      // final m = MSXFuturesFundRateModel.fromFundRate(data);
      // _stateNotifier.updateFundRateM(m);
      final oldModel =
          ref.read(futuresStateProvider(type: widget.coinType)).fundRateM;
      var newModel = MSXFuturesFundRateModel.fromMap(oldModel.toMap());
      newModel.fundingRate = data.rate?.toDouble() ?? 0;
      _stateNotifier.updateFundRateM(newModel);
    }
  }

  /// 指数价格
  @override
  void didReceiveFuturesIndexPriceData(MSXFuturesPriceModel data, String symbol) {
    if (!mounted || data.s.toLowerCase() != symbol.toLowerCase()) return;
    final market = _unscopedQuoteMarket(symbol);
    if (market == null) return;
    if (market == widget.coinType && symbol == _symbol) {
      _stateNotifier.updateIndexPrice(data);
    } else if (widget.coinType.unifiedFuturesPeer != null) {
      _quoteNotifier(market).updateAllIndexPriceList([data]);
    }
  }

  /// 标记价格
  @override
  void didReceiveFuturesMarkPriceData(MSXFuturesPriceModel data, String symbol) {
    if (!mounted || data.s.toLowerCase() != symbol.toLowerCase()) return;
    final market = _unscopedQuoteMarket(symbol);
    if (market == null) return;
    if (market == widget.coinType && symbol == _symbol) {
      _stateNotifier.updateMarkPrice(data);
    } else {
      _quoteNotifier(market).updateAllMarkPriceList([data]);
    }
  }

  /// ticker
  @override
  void didReceiveFuturesTickerData(MSXFuturesTickertModel data, String symbol) {
    if (!mounted || data.s.trim().toLowerCase() != symbol.trim().toLowerCase()) return;
    final market = _unscopedQuoteMarket(symbol);
    if (market == null) return;
    if (market != widget.coinType || symbol.trim().toLowerCase() != _symbol.trim().toLowerCase()) {
      _quoteNotifier(market).updateAllCoinTickerList([data], snapshot: false);
      return;
    }
    final accepted = _stateNotifier.updateTicker(data);
    if (!accepted) {
      MSXFuturesRefreshDiagnostics.log('ticker.websocket.ignored', {
        'symbol': symbol, 'dataSymbol': data.s, 'time': data.t,
        'reason': 'invalid-price-symbol-or-older-time',
      });
    }
  }

  void _restoreFuturesUserSnapshot() {
    if (!mounted || !_isLogin) return;
    // 私有连接恢复后补全快照，避免断线期间漏掉订单或持仓变动。
    _fetchUserBalance();
    _fetchAllPositionList(trigger: 'private-stream-restored');
    _fetchAllEntrustList(trigger: 'private-stream-restored');
  }

  @override
  void didInvalidateFuturesFeeDeduction(String? productLine) {
    if (!mounted) return;
    unawaited(_feeDeductionController.invalidateLineStatus(productLine));
  }

  @override
  void didReceiveRwaMarketState(Map<String, dynamic> data, String? symbol) {
    if (!mounted || widget.coinType != MSXKlineMarketType.rwaFutures) return;
    final dataSymbol = symbol ?? data['s']?.toString();
    final symbolId = int.tryParse('${data['si']}');
    if (dataSymbol == null && symbolId == null) return;
    if (dataSymbol != null && dataSymbol.toLowerCase() != _symbol.toLowerCase()) return;
    if (symbolId != null && symbolId != _symbolM?.id) return;
    ref.read(rwaMarketStateRefreshProvider.notifier).state++;
  }

  @override
  void didRestoreFuturesConnection() {
    if (mounted) _fetchLatestTrades();
    if (mounted && widget.coinType == MSXKlineMarketType.rwaFutures) {
      // 重连重放持仓订阅后补齐全市场快照，不能只恢复当前 AAPL 的价格。
      _fetchTicker();
      _fetchAllCoinTicker();
      _fetchAllMarkPrice();
    }
    _refreshMissingPositionPrices();
  }

  /// 所有 ticker
  @override
  void didReceiveFuturesTickersData(List<MSXFuturesTickertModel> list) {
    if (!mounted) return;
    _stateNotifier.updateAllCoinTickerList(list, snapshot: false);
  }

  /// 成交记录
  @override
  void didReceiveFuturesTradeData(MSXFuturesTrade data, String symbol) {
    if (!mounted || symbol.trim().toLowerCase() != _symbol.trim().toLowerCase() ||
        _unscopedQuoteMarket(symbol) != widget.coinType) {
      return;
    }
    if (_stateNotifier.updateLatestTrades([data])) _fillLatestPriceIfEmpty();
  }
}

/// 合约列表横栏的吸顶代理：保持原有 TabBar 状态和点击记录按钮，同时为
/// SliverPersistentHeader 提供固定高度，确保横栏滚动到顶部后继续可见。
class _MSXFuturesTradeTabHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MSXFuturesTradeTabHeaderDelegate({
    required this.tabController,
    required this.coinType,
    required this.backgroundColor,
    required this.couponListAvailable,
    required this.onCouponsTabTap,
  });

  final TabController tabController;
  final MSXKlineMarketType coinType;
  final Color backgroundColor;
  final bool couponListAvailable;
  final VoidCallback onCouponsTabTap;

  @override
  double get minExtent => 40;

  @override
  double get maxExtent => 40;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: backgroundColor,
      child: MSXJCFuturesTradeTabWidget(
        coinType: coinType,
        tabController: tabController,
        couponListAvailable: couponListAvailable,
        onCouponsTabTap: onCouponsTabTap,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MSXFuturesTradeTabHeaderDelegate oldDelegate) {
    return oldDelegate.tabController != tabController ||
        oldDelegate.coinType != coinType ||
        oldDelegate.couponListAvailable != couponListAvailable ||
        oldDelegate.onCouponsTabTap != onCouponsTabTap ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
