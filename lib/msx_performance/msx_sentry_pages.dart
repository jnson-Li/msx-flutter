import 'dart:async';

import 'package:sentry/sentry.dart';

import 'msx_sentry_error_monitor.dart';
import 'msx_sentry_home_performance.dart';

/// 与主 Tab 的资源位路径一致：wallet 是 XCard，assets 是资产。
class MSXSentryPages {
  static final tabs = <MSXSentryHomePerformance>[
    MSXSentryHomePerformance.instance,
    create('/main/market', '行情'),
    create('/main/trade', '交易'),
    create('/main/wallet', 'XCard'),
    create('/main/assets', '资产'),
  ];

  /// 独立路由每次创建自己的观察器，不与保活 Tab 或另一详情页共用加载状态。
  static MSXSentryHomePerformance create(String path, String name) =>
      MSXSentryHomePerformance(
        enabled: () => Sentry.isEnabled,
        startTransaction: () =>
            Sentry.startTransaction(path, 'business.first_screen'),
        pagePath: path,
        pageName: name,
        userIdProvider: () => MSXSentryHomePerformance.instance.currentUserId,
        onHttpFailure: (endpoint, status, outcome, uid, method) => unawaited(
          MSXSentryErrorMonitor.instance.captureHttp(
            endpoint,
            status,
            outcome,
            uid,
            pagePath: path,
            method: method,
          ),
        ),
      );
}
