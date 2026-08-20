import 'package:dartx/dartx.dart';
import 'package:mmkv/mmkv.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_dialog_page.dart';

import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_enum.dart';


/// 用于检查是否有最新版本
class MSXCheckVersionUtils {
  static const String _mmkvLastAlertBuildKey =
      'mxcm_check_version_last_alert_build';
  static const String _mmkvLastAlertTimestampKey =
      'mxcm_check_version_last_alert_timestamp';
  static const Duration _remindInterval = Duration(days: 7);

  Future<String?> checkVersion(BuildContext context, MSXCheckVersionType type) async {
    final versionInfo = await MSXUserCenterRepository().getAppVersion();

    /// 判断是否是最新版本
    final int versionCode = (MSXAppInfoManager().appInfo?.versionCode ?? "0").toInt();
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

  bool _shouldShowVersionReminder(int build) {
    final mmkv = MMKV.defaultMMKV();
    final int? lastAlertBuild = mmkv.decodeInt(_mmkvLastAlertBuildKey);
    final int? lastAlertTimestamp = mmkv.decodeInt(_mmkvLastAlertTimestampKey);

    if (lastAlertBuild == null || lastAlertTimestamp == null) {
      return true;
    }

    if (lastAlertBuild != build) {
      return true;
    }

    final int now = DateTime.now().millisecondsSinceEpoch;
    return now - lastAlertTimestamp >= _remindInterval.inMilliseconds;
  }

  void _recordVersionReminder(int build) {
    final mmkv = MMKV.defaultMMKV();
    mmkv.encodeInt(_mmkvLastAlertBuildKey, build);
    mmkv.encodeInt(
      _mmkvLastAlertTimestampKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }
}
