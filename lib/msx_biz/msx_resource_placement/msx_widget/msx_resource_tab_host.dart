import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_repository/msx_resource_placement_repository.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_display_store.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_router.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_service/msx_resource_user_segment_service.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_floating_resource_window.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_popup_dialog.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';

/// 主底部 Tab 资源位宿主容器：
/// 挂载在 MSXMainPage 的全部 5 个底部 Tab（首页、市场、交易、钱包/XCard、资产）外层，
/// 统一协调该 Tab 的纵向滚动联动收起/800ms 停滚恢复、悬浮球渲染与弹窗排队触发。
class MSXResourceTabHost extends StatefulWidget {
  final MSXResourcePage page;
  final bool isTabActive;
  final bool isRouteVisible;
  final Widget child;

  // 以下依赖均提供生产默认单例，并允许在单测与 Widget 测试中按需注入隔离假实现
  final MSXResourcePlacementRepository? repository;
  final MSXResourceDisplayStore? displayStore;
  final MSXResourceUserSegmentService? userSegmentService;
  final MSXResourceRouter? router;
  final MSXResourcePopupCoordinator? popupCoordinator;
  final int Function()? nowMs;
  final String? languageOverride;
  final bool? isDarkOverride;
  final MSXResourceImageProviderBuilder? imageProviderBuilder;
  final Stream<dynamic>? lineSwitchStream;
  final Duration initialPopupSettleDelay;
  final Duration popupImpressionThreshold;
  final Duration scrollIdleExpandDelay;
  final Duration reenterForceRefreshMinInterval;

  const MSXResourceTabHost({
    super.key,
    required this.page,
    required this.isTabActive,
    required this.isRouteVisible,
    required this.child,
    this.repository,
    this.displayStore,
    this.userSegmentService,
    this.router,
    this.popupCoordinator,
    this.nowMs,
    this.languageOverride,
    this.isDarkOverride,
    this.imageProviderBuilder,
    this.lineSwitchStream,
    this.initialPopupSettleDelay = const Duration(milliseconds: 400),
    this.popupImpressionThreshold = const Duration(milliseconds: 300),
    this.scrollIdleExpandDelay = const Duration(milliseconds: 800),
    this.reenterForceRefreshMinInterval = const Duration(seconds: 30),
  });

  @override
  State<MSXResourceTabHost> createState() => _MSXResourceTabHostState();
}

class _MSXResourceTabHostState extends State<MSXResourceTabHost>
    with AutomaticKeepAliveClientMixin<MSXResourceTabHost> {
  late final MSXResourcePlacementRepository _repository =
      widget.repository ?? MSXResourcePlacementRepository.instance;
  late final MSXResourceDisplayStore _displayStore =
      widget.displayStore ?? MSXResourceDisplayStore.instance;
  late final MSXResourceUserSegmentService _segmentService =
      widget.userSegmentService ?? MSXResourceUserSegmentService.instance;
  late final MSXResourceRouter _router =
      widget.router ?? MSXResourceRouter.instance;
  late final MSXResourcePopupCoordinator _popupCoordinator =
      widget.popupCoordinator ?? MSXResourcePopupCoordinator.instance;
  late final int Function() _nowMs =
      widget.nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  late final ValueNotifier<bool> _hostActiveNotifier =
      ValueNotifier<bool>(_isEffectivelyActive);

  StreamSubscription<MSXUserLoginStatusEvent>? _loginSub;
  StreamSubscription<MSXLanChangeNotify>? _langSub;
  StreamSubscription<dynamic>? _lineSub;
  Animation<double>? _hostSecondaryAnimation;
  Timer? _autoExpandTimer;
  Timer? _popupSettleTimer;

  MSXResourceBundle? _latestBundle;
  MSXResourceViewer _latestViewer = MSXResourceViewer.guest;
  MSXFloatingResource? _activeFloating;
  bool _isCollapsed = false;
  bool _manuallyCollapsed = false;
  bool _onLeft = false;
  Offset? _floatingPosition;
  Offset _dragDistance = Offset.zero;
  bool _hasCompletedInitialSettle = false;
  bool _isRouteCurrent = true;
  late bool _lastEffectiveActive = _isEffectivelyActive;
  int _evaluationToken = 0;

  @override
  bool get wantKeepAlive => true;

  bool get _isEffectivelyActive =>
      widget.isTabActive &&
      widget.isRouteVisible &&
      (_isRouteCurrent || _popupCoordinator.isShowingPopup);

  @override
  void initState() {
    super.initState();
    _displayStore.addListener(_onDisplayStoreChanged);
    _subscribeGlobalEvents();

    if (_isEffectivelyActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _triggerTabEnterEvaluation(isInitialMount: true);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindHostSecondaryAnimation(ModalRoute.of(context)?.secondaryAnimation);
    final nextRouteCurrent = _resolveIsHostPageTop(context);
    if (_isRouteCurrent != nextRouteCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _refreshRouteCurrentState();
      });
    }
  }

  void _bindHostSecondaryAnimation(Animation<double>? animation) {
    if (identical(_hostSecondaryAnimation, animation)) {
      return;
    }
    _hostSecondaryAnimation
        ?.removeStatusListener(_onSecondaryAnimationStatusChanged);
    _hostSecondaryAnimation = animation;
    _hostSecondaryAnimation
        ?.addStatusListener(_onSecondaryAnimationStatusChanged);
  }

  void _onSecondaryAnimationStatusChanged(AnimationStatus _) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshRouteCurrentState();
    });
  }

  bool _resolveIsHostPageTop(BuildContext context) {
    final hostRoute = ModalRoute.of(context);
    if (hostRoute == null || hostRoute.isCurrent) {
      return true;
    }
    // 仅当被另一个 PageRoute（真实子页面）压栈覆盖时才视为离开当前页（此时 secondaryAnimation 处于非 dismissed 态）；
    // 若仅被页内 PopupRoute（Dialog / BottomSheet / Dropdown 等）覆盖，secondaryAnimation 保持 isDismissed，仍视为停留在当前页。
    final isCoveredByPageRoute =
        !(hostRoute.secondaryAnimation?.isDismissed ?? true);
    return !isCoveredByPageRoute;
  }

  void _refreshRouteCurrentState() {
    if (!mounted) return;
    _isRouteCurrent = _resolveIsHostPageTop(context);
    _syncActiveState();
  }

  @override
  void didUpdateWidget(covariant MSXResourceTabHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changedActive = _syncActiveState();
    if (!changedActive &&
        (widget.languageOverride != oldWidget.languageOverride ||
            widget.isDarkOverride != oldWidget.isDarkOverride)) {
      _recomputeFloatingFromLatest();
    }
  }

  bool _shouldForceRefreshOnReenter() {
    final bundle = _latestBundle;
    if (bundle == null || bundle.fetchedAtMs <= 0) {
      return true;
    }
    final now = _nowMs();
    final elapsedMs = now - bundle.fetchedAtMs;
    if (elapsedMs < 0 ||
        elapsedMs >= widget.reenterForceRefreshMinInterval.inMilliseconds) {
      return true;
    }
    final globalUntil = bundle.globalNextAvailableTimeMs;
    if (globalUntil != null && globalUntil > 0) {
      final calibratedUntil = calibrateServerTimestampMs(
        targetServerTimeMs: globalUntil,
        serverTimeMs: bundle.serverTimeMs,
        referenceClientTimeMs: bundle.fetchedAtMs,
      );
      if (now >= calibratedUntil) {
        return true;
      }
    }
    for (final popup in bundle.popups) {
      final popupUntil = popup.nextAvailableTimeMs;
      if (popupUntil != null && popupUntil > 0) {
        final calibratedUntil = calibrateServerTimestampMs(
          targetServerTimeMs: popupUntil,
          serverTimeMs: bundle.serverTimeMs,
          referenceClientTimeMs: bundle.fetchedAtMs,
        );
        if (now >= calibratedUntil) {
          return true;
        }
      }
    }
    return false;
  }

  bool _syncActiveState() {
    final wasActive = _lastEffectiveActive;
    final nowActive = _isEffectivelyActive;
    _lastEffectiveActive = nowActive;
    _hostActiveNotifier.value = nowActive;

    if (!wasActive && nowActive) {
      // 用户切换回当前 Tab 或从子页面返回当前 Tab：立即恢复悬浮球为展开态，按最小强刷间隔与冷却到期条件重拉最新资源并评估弹窗
      _cancelAutoExpandTimer();
      if (_isCollapsed && !_manuallyCollapsed) {
        setState(() {
          _isCollapsed = false;
        });
      }
      _triggerTabEnterEvaluation(
        isInitialMount: false,
        forceRefresh: _shouldForceRefreshOnReenter(),
      );
      return true;
    } else if (wasActive && !nowActive) {
      _cancelAutoExpandTimer();
      _cancelPopupSettleTimer();
      _evaluationToken++;
      return true;
    }
    return false;
  }

  void _subscribeGlobalEvents() {
    // 监听登录态切换与多语言变更：清理旧会话画像与资源缓存，并在当前激活 Tab 立即重拉刷新
    _loginSub = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!mounted) return;
      _segmentService.clearSessionCache();
      _repository.invalidateCache();
      if (event.isLogin) {
        unawaited(_router.consumePendingPostLoginUrl());
      } else {
        _router.clearPendingPostLoginUrl();
      }
      if (_isEffectivelyActive) {
        _triggerTabEnterEvaluation(
          isInitialMount: false,
          forceRefresh: true,
        );
      } else {
        setState(() {
          _latestBundle = null;
          _activeFloating = null;
        });
      }
    });

    _langSub = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) return;
      _repository.invalidateCache();
      if (_isEffectivelyActive) {
        _triggerTabEnterEvaluation(
          isInitialMount: false,
          forceRefresh: true,
        );
      }
    });

    // 监听网络线路动态切换（例如首次安装网络授权恢复或自动切线）：清理资源缓存；
    // 仅当当前激活 Tab 尚未加载出任何有效资源（如启动期无网导致首次拉取为空）时才在当前页触发补拉，
    // 避免 MSXLineSwitchManager 后台每 10 秒线路测速切线导致用户停留在同一页面时到点自动弹窗。
    final Stream<dynamic>? effectiveLineStream = widget.lineSwitchStream ??
        (widget.repository == null
            ? MSXLineSwitchManager().networkLineStream
            : null);
    _lineSub = effectiveLineStream?.listen((_) {
      if (!mounted) return;
      _repository.invalidateCache();
      final currentBundle = _latestBundle;
      final hasLoadedResources = currentBundle != null &&
          (currentBundle.popups.isNotEmpty ||
              currentBundle.floatings.isNotEmpty);
      if (_isEffectivelyActive && !hasLoadedResources) {
        _triggerTabEnterEvaluation(
          isInitialMount: false,
          forceRefresh: true,
        );
      } else if (!_isEffectivelyActive) {
        setState(() {
          _latestBundle = null;
          _activeFloating = null;
        });
      }
    });
  }

  void _onDisplayStoreChanged() {
    if (!mounted) return;
    _recomputeFloatingFromLatest();
  }

  /// 执行进入 Tab 时的资源拉取、人群匹配、轮转裁剪、悬浮球刷新与弹窗触发：
  /// 首次挂载保留短延迟，让首页启动生物识别锁与版本强制升级优先声明模态占用权
  Future<void> _triggerTabEnterEvaluation({
    required bool isInitialMount,
    bool forceRefresh = false,
  }) async {
    final token = ++_evaluationToken;
    _cancelPopupSettleTimer();

    final bundle = await _repository.fetchPageResources(
      widget.page,
      forceRefresh: forceRefresh,
    );
    if (!mounted || token != _evaluationToken || !_isEffectivelyActive) {
      return;
    }

    final viewer = await _segmentService.resolveViewerForBundle(
      bundle,
      refreshMutableSegments: !isInitialMount,
    );
    if (!mounted || token != _evaluationToken || !_isEffectivelyActive) {
      return;
    }

    final scopeKey = _segmentService.resolveCurrentScopeKey();
    _displayStore.updateState(
      scopeKey,
      (current) {
        final pruned = pruneDisplayStateForPage(
          state: current,
          page: widget.page,
          knownPagePopupIds: bundle.popups.map((p) => p.id),
        );
        return syncServerCooldownToDisplayState(
          state: pruned,
          bundle: bundle,
          clientNowMs: _nowMs(),
        );
      },
    );

    _latestBundle = bundle;
    _latestViewer = viewer;
    _recomputeFloatingFromLatest();

    final settleDelay = (isInitialMount && !_hasCompletedInitialSettle)
        ? widget.initialPopupSettleDelay
        : Duration.zero;
    _hasCompletedInitialSettle = true;

    if (settleDelay <= Duration.zero) {
      _evaluateAndPresentPopup(
        token: token,
        bundle: bundle,
        viewer: viewer,
      );
    } else {
      _popupSettleTimer = Timer(settleDelay, () {
        if (!mounted || token != _evaluationToken || !_isEffectivelyActive) {
          return;
        }
        _evaluateAndPresentPopup(
          token: token,
          bundle: bundle,
          viewer: viewer,
        );
      });
    }
  }

  void _evaluateAndPresentPopup({
    required int token,
    required MSXResourceBundle bundle,
    required MSXResourceViewer viewer,
  }) {
    if (!mounted || token != _evaluationToken || !_isEffectivelyActive) {
      return;
    }
    if (_popupCoordinator.isShowingPopup ||
        _popupCoordinator.isBlockedBySystemModal) {
      return;
    }

    final scopeKey = _segmentService.resolveCurrentScopeKey();
    final state = _displayStore.getState(scopeKey);
    final isDark = _resolveIsDark(context);
    final language = _resolveLanguage(context);
    final now = _nowMs();

    final selection = selectPopupForPage(
      popups: bundle.popups,
      page: widget.page,
      viewer: viewer,
      state: state,
      globalFrequencyMinutes: bundle.globalFrequencyMinutes,
      nowMs: now,
      isDark: isDark,
      language: language,
      globalCoolingDown: bundle.globalCoolingDown,
      globalNextAvailableTimeMs: bundle.globalNextAvailableTimeMs,
      serverTimeMs: bundle.serverTimeMs,
      fetchedAtMs: bundle.fetchedAtMs,
    );

    final popup = selection.popup;
    if (popup == null) return;

    unawaited(
      _popupCoordinator.presentPopup(
        hostContext: context,
        popup: popup,
        isDark: isDark,
        language: language,
        hostActiveListenable: _hostActiveNotifier,
        impressionThreshold: widget.popupImpressionThreshold,
        imageProviderBuilder: widget.imageProviderBuilder,
        onImpressionCommitted: () {
          final commitTime = _nowMs();
          final currentScope = _segmentService.resolveCurrentScopeKey();
          _displayStore.updateState(
            currentScope,
            (current) => recordPopupShown(
              state: current,
              popup: popup,
              page: widget.page,
              nowMs: commitTime,
              cycleReset: selection.cycleReset,
            ),
          );

          // 对齐 RN 端 useResourcePopup：仅「每 N 分钟」「每用户 1 次」的跨设备频控上报后端，
          // 「每次进入」由客户端本地状态与全局频控管理，避免触发服务端将全局冷却回填至未曝光弹窗
          final shouldReportBackend = viewer.isLoggedIn &&
              popup.frequencyType != MSXPopupFrequencyType.everyEnter;
          if (shouldReportBackend) {
            unawaited(
              _repository.reportPopupRecord(
                popup.id,
                isLoggedIn: true,
              ),
            );
          }
        },
        onOpenUrl: (String targetUrl) {
          unawaited(
            _router
                .openUrl(
              targetUrl,
              requiresLogin: popup.requiresLogin,
              isLoggedIn: _latestViewer.isLoggedIn,
            )
                .whenComplete(() {
              _refreshRouteCurrentState();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _refreshRouteCurrentState();
              });
            }),
          );
        },
      ).whenComplete(() {
        _refreshRouteCurrentState();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _refreshRouteCurrentState();
        });
      }),
    );
  }

  void _recomputeFloatingFromLatest() {
    if (!mounted) return;
    final bundle = _latestBundle;
    if (bundle == null) {
      if (_activeFloating != null) {
        setState(() {
          _activeFloating = null;
        });
      }
      return;
    }

    final scopeKey = _segmentService.resolveCurrentScopeKey();
    final state = _displayStore.getState(scopeKey);
    final nextFloating = selectFloatingForPage(
      floatings: bundle.floatings,
      page: widget.page,
      viewer: _latestViewer,
      state: state,
      nowMs: _nowMs(),
      isDark: _resolveIsDark(context),
      language: _resolveLanguage(context),
    );

    if (_activeFloating?.id != nextFloating?.id ||
        !identical(_activeFloating, nextFloating)) {
      setState(() {
        _activeFloating = nextFloating;
        if (nextFloating == null) {
          _isCollapsed = false;
          _manuallyCollapsed = false;
        }
      });
    }
  }

  /// 处理宿主 Tab 内部的滚动通知：
  /// 严格仅响应纵向滚动（Axis.vertical），忽略首页横向轮播 Banner 与横向分类栏，防止悬浮球误收起；
  /// 手指松开滚动完全结束（ScrollEndNotification）后延迟 800ms 自动恢复展开态。
  bool _handleScrollNotification(ScrollNotification notification) {
    if (_activeFloating == null || !_isEffectivelyActive) {
      return false;
    }
    if (notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification is ScrollStartNotification) {
      _cancelAutoExpandTimer();
    } else if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta?.abs() ?? 0.0;
      if (delta > 0.5) {
        _cancelAutoExpandTimer();
        if (!_isCollapsed) {
          setState(() {
            _isCollapsed = true;
          });
        }
      }
    } else if (notification is ScrollEndNotification) {
      _scheduleAutoExpand();
    }
    return false;
  }

  void _scheduleAutoExpand() {
    _cancelAutoExpandTimer();
    if (!_isCollapsed || _manuallyCollapsed) return;
    _autoExpandTimer = Timer(widget.scrollIdleExpandDelay, () {
      if (!mounted || !_isCollapsed || _manuallyCollapsed) return;
      setState(() {
        _isCollapsed = false;
      });
    });
  }

  void _cancelAutoExpandTimer() {
    _autoExpandTimer?.cancel();
    _autoExpandTimer = null;
  }

  void _cancelPopupSettleTimer() {
    _popupSettleTimer?.cancel();
    _popupSettleTimer = null;
  }

  void _handleCloseFloating(String floatingId) {
    _cancelAutoExpandTimer();
    final scopeKey = _segmentService.resolveCurrentScopeKey();
    _displayStore.updateState(
      scopeKey,
      (current) => markFloatingClosed(
        state: current,
        floatingId: floatingId,
        nowMs: _nowMs(),
      ),
    );
  }

  void _handleExpandFloating() {
    _cancelAutoExpandTimer();
    _manuallyCollapsed = false;
    if (_isCollapsed) {
      setState(() {
        _isCollapsed = false;
      });
    }
  }

  bool _resolveIsDark(BuildContext context) {
    final override = widget.isDarkOverride;
    if (override != null) return override;
    if (MSXAppInfoManager().appInfo?.themeMode == 'dark') return true;
    return Theme.of(context).brightness == Brightness.dark;
  }

  String _resolveLanguage(BuildContext context) {
    final override = widget.languageOverride;
    if (override != null && override.trim().isNotEmpty) {
      return override.trim();
    }
    final appLang = MSXAppInfoManager().appInfo?.lang;
    if (appLang != null && appLang.trim().isNotEmpty) {
      return appLang.trim();
    }
    final locale = Localizations.maybeLocaleOf(context);
    if (locale != null) {
      final country = locale.countryCode ?? '';
      return country.isNotEmpty
          ? '${locale.languageCode}_$country'
          : locale.languageCode;
    }
    return 'en';
  }

  @override
  void dispose() {
    _cancelAutoExpandTimer();
    _cancelPopupSettleTimer();
    _hostSecondaryAnimation
        ?.removeStatusListener(_onSecondaryAnimationStatusChanged);
    _hostSecondaryAnimation = null;
    _loginSub?.cancel();
    _langSub?.cancel();
    _lineSub?.cancel();
    _displayStore.removeListener(_onDisplayStoreChanged);
    _hostActiveNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final floating = _activeFloating;
    final isDark = _resolveIsDark(context);
    final language = _resolveLanguage(context);

    // Tab 宿主叠加层：底层包裹纵向滚动监听器承载原业务页面，顶层在右下角距底部导航栏 16pt 处悬浮渲染资源球
    return LayoutBuilder(builder: (context, constraints) {
    final maxX = (constraints.maxWidth - 80).clamp(0.0, double.infinity);
    final maxY = (constraints.maxHeight - 80).clamp(0.0, double.infinity);
    final position = _floatingPosition ?? Offset(maxX, (maxY - 16).clamp(0.0, maxY));
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: widget.child,
        ),
        if (floating != null)
          Positioned(
            left: position.dx.clamp(0.0, maxX),
            top: position.dy.clamp(0.0, maxY),
            child: MSXFloatingResourceWindow(
              floating: floating,
              collapsed: _isCollapsed,
              onLeft: _onLeft,
              onPanUpdate: (details) {
                _cancelAutoExpandTimer();
                _dragDistance += details.delta;
                setState(() {
                  _floatingPosition = Offset(
                    (position.dx + details.delta.dx).clamp(0.0, maxX),
                    (position.dy + details.delta.dy).clamp(0.0, maxY),
                  );
                });
              },
              onPanEnd: (details) {
                final current = _floatingPosition ?? position;
                final outward = (_onLeft ? -_dragDistance.dx : _dragDistance.dx) > 30 &&
                    _dragDistance.dx.abs() > _dragDistance.dy.abs() &&
                    (_onLeft ? current.dx <= 0 : current.dx >= maxX);
                setState(() {
                  if (outward) {
                    _manuallyCollapsed = true;
                    _isCollapsed = true;
                  } else {
                    _onLeft = current.dx < maxX / 2;
                  }
                  _floatingPosition = Offset(_onLeft ? 0 : maxX, current.dy);
                  _dragDistance = Offset.zero;
                });
              },
              isDark: isDark,
              language: language,
              imageProviderBuilder: widget.imageProviderBuilder,
              onOpenUrl: (String url) {
                unawaited(
                  _router.openUrl(
                    url,
                    requiresLogin: floating.requiresLogin,
                    isLoggedIn: _latestViewer.isLoggedIn,
                  ),
                );
              },
              onClose: _handleCloseFloating,
              onExpand: _handleExpandFloating,
            ),
          ),
      ],
    );
    });
  }
}
