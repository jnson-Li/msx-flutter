import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';

import 'msx_sentry_home_observer.dart';
import 'msx_sentry_home_performance.dart';
import 'msx_sentry_pages.dart';

/// 在详情子树初始化前开始计时，路由被覆盖后结束，返回时重新采集。
class MSXSentryRoutePage extends StatefulWidget {
  const MSXSentryRoutePage({
    super.key,
    required this.path,
    required this.name,
    required this.child,
  });
  final String path, name;
  final Widget child;
  @override
  State<MSXSentryRoutePage> createState() => _MSXSentryRoutePageState();
}

class _MSXSentryRoutePageState extends State<MSXSentryRoutePage> {
  late final MSXSentryHomePerformance _performance =
      MSXSentryPages.create(widget.path, widget.name);
  late final _identity = eventBus.on<MSXUserLoginStatusEvent>();
  @override
  Widget build(BuildContext context) => MSXSentryHomeObserver(
        active: true,
        routeAware: true,
        performance: _performance,
        identityChanges: _identity,
        child: widget.child,
      );
}
