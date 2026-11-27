import 'package:dartx/dartx.dart';
import 'package:mmkv/mmkv.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_dialog_page.dart';

import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_enum.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_version_reminder_store.dart';

/// 用于检查是否有最新版本
class MSXCheckVersionUtils {
  /// 用户在其他页面手动点「检查更新」时跳过版本缓存，确保拿到最新结果；
  /// 首页自动检查沿用 5 分钟缓存，避免重复请求。
  @visibleForTesting
  static bool shouldForceRefresh(MSXCheckVersionType type) =>
      type == MSXCheckVersionType.other;

  Future<String?> checkVersion(
      BuildContext context, MSXCheckVersionType type) async {
    final versionInfo = await MSXUserCenterRepository()
        .getAppVersion(forceRefresh: shouldForceRefresh(type));
    if (!context.mounted) return null;

    /// 判断是否是最新版本
    final int versionCode =
        (MSXAppInfoManager().appInfo?.versionCode ?? "0").toInt();
    final int remoteBuild = versionInfo?.build ?? 0;
    if (remoteBuild > versionCode && versionInfo != null) {
      final bool isForceAlert = versionInfo.alertType == 0;

      /// 首页需要根据接口设置判断是否弹出弹框
      if (type == MSXCheckVersionType.home) {
        if (versionInfo.alertType == 1 || isForceAlert) {
          if (isForceAlert || _shouldShowVersionReminder(remoteBuild)) {
            if (!isForceAlert) {
              _recordVersionReminder(remoteBuild);
            }
            showCheckVersionDialog(context, versionInfo);
          }
        }
      } else {
        /// 官网APP弹出升级弹框（非首页触发不受频率限制）
        showCheckVersionDialog(context, versionInfo);
      }
    } else {
      if (type == MSXCheckVersionType.other) {
        XCMToast.warning(context.l10n().version_toast);
      }
    }
    return null;
  }

  MSXVersionReminderStore _reminderStore() {
    final mmkv = MMKV.defaultMMKV();
    return MSXVersionReminderStore(
      // MMKV 缺失整数默认返回 0；显式区分缺失记录，确保首次检查允许提醒。
      readInt: (key) => mmkv.containsKey(key) ? mmkv.decodeInt(key) : null,
      writeInt: (key, value) => mmkv.encodeInt(key, value),
    );
  }

  bool _shouldShowVersionReminder(int build) {
    return _reminderStore().shouldShow(build, now: DateTime.now());
  }

  void _recordVersionReminder(int build) {
    _reminderStore().record(build, now: DateTime.now());
  }
}
