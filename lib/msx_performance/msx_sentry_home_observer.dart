import 'dart:async';

import 'package:flutter/widgets.dart';

import 'msx_sentry_home_performance.dart';

/// 在页面子树创建前开始计时；仅可见页面记录，重建不重复开启。
class MSXSentryHomeObserver extends StatefulWidget {
  const MSXSentryHomeObserver({
    super.key,
    required this.active,
    required this.child,
    this.performance,
    this.identityChanges,
    this.routeAware = false,
  });
  final bool active;
  final bool routeAware;
  static final routes = RouteObserver<ModalRoute<dynamic>>();
  final Widget child;
  final MSXSentryHomePerformance? performance;
  final Stream<Object?>? identityChanges;

  @override
  State<MSXSentryHomeObserver> createState() => _MSXSentryHomeObserverState();
}

class _MSXSentryHomeObserverState extends State<MSXSentryHomeObserver>
    with WidgetsBindingObserver, RouteAware {
  MSXSentryHomeLoad? _load;
  StreamSubscription<Object?>? _identitySubscription;
  String? _userId;
  ModalRoute<dynamic>? _route;
  bool _routeVisible = false, _background = false, _observing = false;
  bool get _visible =>
      widget.active && !_background && (!widget.routeAware || _routeVisible);

  MSXSentryHomePerformance get _performance =>
      widget.performance ?? MSXSentryHomePerformance.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _performance.requestDisplayFrame = _requestDisplayFrame;
    _performance.requestReload = (trigger) {
      if (mounted && _visible) _begin(trigger);
    };
    if (_visible) {
      _observing = true;
      _begin();
    }
    // 页面只监听一次现有登录事件，不更改登录流程；销毁时释放订阅。
    _identitySubscription = widget.identityChanges?.listen((_) {
      if (!mounted || !_visible || _userId == _performance.currentUserId) {
        return;
      }
      _load?.finish('identity_changed');
      _begin('identity_change');
      WidgetsBinding.instance.scheduleFrame();
    });
  }

  // 等待数据/资源更新后真正完成的帧，版本号避免旧帧结束新一轮采集。
  void _requestDisplayFrame(MSXSentryHomeLoad load, int revision) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _visible && identical(_load, load)) {
        load.displayedFrame(revision);
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _begin([String trigger = 'initial']) {
    _performance.activate();
    final load = _performance.beginObserved(trigger);
    _userId = load?.userId;
    _load = load;
    if (mounted) setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _visible && identical(_load, load)) {
        load?.firstFrame();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.routeAware) return;
    final route = ModalRoute.of(context);
    if (!identical(route, _route)) {
      MSXSentryHomeObserver.routes.unsubscribe(this);
      _route = route;
      _routeVisible = route?.isCurrent ?? false;
      if (route != null) MSXSentryHomeObserver.routes.subscribe(this, route);
      _syncVisibility('initial');
    }
  }

  void _syncVisibility(String trigger) {
    if (!_visible) _performance.discardPrepared();
    if (_observing == _visible) return;
    _observing = _visible;
    if (_visible) {
      _begin(trigger);
    } else {
      _performance.deactivate();
      _load?.finish(_background ? 'background' : 'cancelled');
    }
  }

  @override
  void didPush() {
    _routeVisible = true;
    _syncVisibility('initial');
  }

  @override
  void didPushNext() {
    _routeVisible = false;
    _syncVisibility('tab_return');
  }

  @override
  void didPopNext() {
    _routeVisible = true;
    _syncVisibility('tab_return');
  }

  @override
  void didPop() {
    _routeVisible = false;
    _syncVisibility('tab_return');
  }

  @override
  void didUpdateWidget(MSXSentryHomeObserver oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncVisibility('tab_return');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _background = true;
      _syncVisibility('resume');
    } else if (state == AppLifecycleState.resumed) {
      _background = false;
      _syncVisibility('resume');
      WidgetsBinding.instance.scheduleFrame();
    }
  }

  @override
  void dispose() {
    _performance.deactivate();
    _performance.discardPrepared();
    MSXSentryHomeObserver.routes.unsubscribe(this);
    _load?.finish('cancelled');
    _identitySubscription?.cancel();
    _performance.requestDisplayFrame = null;
    _performance.requestReload = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
