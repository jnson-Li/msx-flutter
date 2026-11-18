import 'package:flutter/foundation.dart';
import 'package:msx/msx_env_config.dart';

enum MSXFirebaseBuildMode { debug, profile, release }

/// 仅包含低基数环境标识。按每次加载开始时快照，不按 Firebase 项目名推测业务环境。
class MSXFirebaseTraceContext {
  const MSXFirebaseTraceContext({
    required this.buildMode,
    required this.appEnv,
  });

  factory MSXFirebaseTraceContext.current() => MSXFirebaseTraceContext(
        buildMode: kReleaseMode
            ? MSXFirebaseBuildMode.release
            : kProfileMode
                ? MSXFirebaseBuildMode.profile
                : MSXFirebaseBuildMode.debug,
        appEnv: jcEnv,
      );

  final MSXFirebaseBuildMode buildMode;
  final MSXEnv appEnv;

  bool get crashlyticsCollectionEnabled =>
      buildMode != MSXFirebaseBuildMode.debug;

  /// 与原生默认配置配合；启动时显式设置，防止继承上一次运行的 SDK 开关。
  Future<void> configureCrashlytics(
      Future<void> Function(bool enabled) setCollectionEnabled) {
    return setCollectionEnabled(crashlyticsCollectionEnabled);
  }
}
