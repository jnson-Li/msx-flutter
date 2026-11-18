import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'msx_page_performance.dart';

/// 自动覆盖 GoRouter 页面：路由 push/replace → 第一个绘制帧结束。
/// 不将路由参数当页面名；弹窗、返回已存在的页面不算新的加载。
class MSXPageLoadObserver extends NavigatorObserver {
  MSXPageLoadObserver({MSXPagePerformance? performance})
      : performance = performance ?? MSXPagePerformance.instance;
  final MSXPagePerformance performance;
  final Map<String, String> _pages = {};
  final Map<Route<dynamic>, MSXPageLoad> _loads = {};

  /// 原样返回路由表，仅记录静态模板，保持鉴权、redirect 和页面构造不变。
  List<RouteBase> registerRoutes(List<RouteBase> routes) {
    void visit(List<RouteBase> items, String parent) {
      for (final item in items) {
        var path = parent;
        if (item is GoRoute) {
          path = item.path.startsWith('/')
              ? item.path
              : '${parent == '/' ? '' : parent}/${item.path}';
          _pages[item.name ?? item.path] = path;
        }
        visit(item.routes, path);
      }
    }

    visit(routes, '');
    return routes;
  }

  void _begin(Route<dynamic>? route) {
    if (route is! PageRoute) return;
    final page = _pages[route.settings.name];
    if (page == null) return;
    final load = performance.begin(page, kind: 'frame');
    if (load == null) return;
    _loads[route] = load;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!identical(_loads[route], load)) return;
      _loads.remove(route);
      load.finish(
          route.isCurrent ? MSXLoadOutcome.success : MSXLoadOutcome.cancelled);
    });
  }

  void _cancel(Route<dynamic>? route) =>
      _loads.remove(route)?.finish(MSXLoadOutcome.cancelled);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _cancel(previousRoute);
    _begin(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _cancel(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _cancel(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _cancel(oldRoute);
    _begin(newRoute);
  }
}

/// PageView 缓存的主 Tab 不会触发路由 push，按真实激活边沿计首帧。
class MSXPageFirstFrame extends StatefulWidget {
  const MSXPageFirstFrame({
    super.key,
    required this.page,
    required this.active,
    required this.child,
    this.performance,
  });
  final String page;
  final bool active;
  final Widget child;
  final MSXPagePerformance? performance;
  @override
  State<MSXPageFirstFrame> createState() => _MSXPageFirstFrameState();
}

class _MSXPageFirstFrameState extends State<MSXPageFirstFrame> {
  MSXPageLoad? _load;
  @override
  void initState() {
    super.initState();
    if (widget.active) _begin();
  }

  @override
  void didUpdateWidget(MSXPageFirstFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!oldWidget.active && widget.active) || oldWidget.page != widget.page) {
      _load?.finish(MSXLoadOutcome.cancelled);
      if (widget.active) _begin();
    } else if (!widget.active) {
      _load?.finish(MSXLoadOutcome.cancelled);
    }
  }

  void _begin() {
    final load = (widget.performance ?? MSXPagePerformance.instance)
        .begin(widget.page, kind: 'frame');
    _load = load;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.active || !identical(_load, load)) return;
      load?.finish(MSXLoadOutcome.success);
    });
  }

  @override
  void dispose() {
    _load?.finish(MSXLoadOutcome.cancelled);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
