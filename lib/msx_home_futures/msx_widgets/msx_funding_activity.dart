import 'package:flutter/material.dart';
import 'package:lifecycle/lifecycle.dart';

/// 内层 Tab 的选择只控制资金费计时，不改变其它行情、动画和交易状态。
class MSXFundingVisibility extends StatelessWidget {
  const MSXFundingVisibility({
    super.key,
    required this.visible,
    required this.child,
  });

  final bool visible;
  final Widget child;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_FundingVisibilityScope>()
          ?.visible ??
      true;

  @override
  Widget build(BuildContext context) => _FundingVisibilityScope(
        visible: visible && of(context),
        child: child,
      );
}

class _FundingVisibilityScope extends InheritedWidget {
  const _FundingVisibilityScope({required this.visible, required super.child});

  final bool visible;

  @override
  bool updateShouldNotify(_FundingVisibilityScope oldWidget) =>
      oldWidget.visible != visible;
}

/// 显式和 DefaultTabController 两种 Tab 入口共用选择门禁，并叠加外层可见状态。
class MSXFundingTabVisibility extends StatelessWidget {
  const MSXFundingTabVisibility({
    super.key,
    this.controller,
    required this.index,
    required this.child,
  });

  final TabController? controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tabs = controller ?? DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: tabs,
      builder: (context, child) => MSXFundingVisibility(
        visible: tabs.index == index,
        child: child!,
      ),
      child: child,
    );
  }
}

class _FundingPageListener with LifecycleAware {
  _FundingPageListener(this.onEvent) {
    handleLifecycleEvents([LifecycleEvent.push]);
  }

  final ValueChanged<LifecycleEvent> onEvent;

  @override
  void onLifecycleEvent(LifecycleEvent event) => onEvent(event);
}

class _FundingAppListener with WidgetsBindingObserver {
  _FundingAppListener(this.onState);

  final ValueChanged<AppLifecycleState> onState;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => onState(state);
}

/// 共用资金费组件的活动门禁：前台、当前路由、缓存页面及内层 Tab 同时可见才运行。
/// 不依赖屏幕上的费率行是否滚出视口；暂停整个页面的刷新，避免滚动触发反复请求。
mixin MSXFundingActivity<T extends StatefulWidget> on State<T> {
  _FundingAppListener? _appListener;
  late final _FundingPageListener _pageListener;
  WidgetDispatchLifecycleMixin? _dispatcher;
  bool _foreground = false;
  bool _pageVisible = true;
  bool _routeVisible = true;
  bool _tickerEnabled = true;
  bool _tabVisible = true;
  bool _ready = false;
  bool _disposing = false;
  bool _fundingActive = false;

  bool get fundingActive => _fundingActive;

  void onFundingActivityChanged(bool active);

  @override
  void initState() {
    super.initState();
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _pageListener = _FundingPageListener(_onPageEvent);
    _appListener = _FundingAppListener((state) {
      _foreground = state == AppLifecycleState.resumed;
      _updateActivity();
    });
    WidgetsBinding.instance.addObserver(_appListener!);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetDispatchLifecycleMixin? dispatcher;
    context.visitAncestorElements((element) {
      if (element is StatefulElement &&
          element.state is WidgetDispatchLifecycleMixin) {
        dispatcher = element.state as WidgetDispatchLifecycleMixin;
        return false;
      }
      return true;
    });
    if (!identical(dispatcher, _dispatcher)) {
      _dispatcher?.unsubscribe(_pageListener);
      _dispatcher = dispatcher;
      final event = dispatcher?.currentLifecycleState;
      _pageVisible = dispatcher == null ||
          event == LifecycleEvent.visible ||
          event == LifecycleEvent.active;
      dispatcher?.subscribe(_pageListener);
    }
    // ModalRoute 的当前状态和 TickerMode 可覆盖普通导航和 TickerMode 缓存。
    // PageView 缓存通过项目现有的 ChildPageLifecycleWrapper 分发可见事件。
    _routeVisible = ModalRoute.of(context)?.isCurrent ?? true;
    _tickerEnabled = TickerMode.of(context);
    _tabVisible = MSXFundingVisibility.of(context);
    _ready = true;
    _updateActivity();
  }

  void _onPageEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.push) return;
    _pageVisible =
        event == LifecycleEvent.visible || event == LifecycleEvent.active;
    _updateActivity();
  }

  void _updateActivity() {
    if (!_ready || _disposing || !mounted) return;
    final active = _foreground &&
        _routeVisible &&
        _tickerEnabled &&
        _pageVisible &&
        _tabVisible;
    if (active == _fundingActive) return;
    _fundingActive = active;
    onFundingActivityChanged(active);
  }

  @override
  void dispose() {
    _disposing = true;
    WidgetsBinding.instance.removeObserver(_appListener!);
    _dispatcher?.unsubscribe(_pageListener);
    super.dispose();
  }
}
