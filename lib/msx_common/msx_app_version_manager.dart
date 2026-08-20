import 'dart:io';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

const cacheAppBuildVersionNumberKey = 'kCacheAppBuildVersionNumber';
const cacheAPPAuditingKey = 'kCacheAPPAuditingKey';

class MSXAppVersionManager {
  MSXAppVersionManager._internal();

  factory MSXAppVersionManager() => _singleton;

  static final MSXAppVersionManager _singleton = MSXAppVersionManager._internal();

  // final _localDataStore = LocalDataStore();

  /// 判断 app 是否是首次更新或者首次打开
  bool get _isUpdateOrFirstOpen => isFirstOpen || isUpdate;

  /// 首次打开
  var isFirstOpen = true;

  /// 首次更新
  var isUpdate = true;

  /// 是否已更新审核状态，更新后是否审核判断方式需要变更
  var _didUpdateAuditStatus = false;

  /// app 缓存的 审核状态
  /// 1 -> 审核中
  /// 2 -> 审核完成
  // Future<int?> get _cacheAuditStatus => _localDataStore.getInt(cacheAPPAuditingKey);
  int? get _cacheAuditStatus => MSXMMKVUtil.getInt(cacheAPPAuditingKey);

  void updateCacheAuditStatus(int auditStatus) {
    _didUpdateAuditStatus = true;

    MSXMMKVUtil.setInt(cacheAPPAuditingKey, auditStatus);
  }

  /// 当前 build number
  int get currentVersionCode => int.tryParse(MSXAppInfoManager().versionCode ?? '') ?? 0;

  // Future<int?> get _cacheAppBuildVersionNumber => _localDataStore.getInt(cacheAppBuildVersionNumberKey);
  int? get _cacheAppBuildVersionNumber => MSXMMKVUtil.getInt(cacheAppBuildVersionNumberKey);

  void _updateCacheAppBuildVersionNumber(int buildNumber) {

    MSXMMKVUtil.setInt(cacheAppBuildVersionNumberKey, buildNumber);
  }

  /// 判断 app 是否是首次更新
  void _updateFirstOpenFlag() {
    // _cacheAppBuildVersionNumber.then((value) {
    //   int versionCode = currentVersionCode;
    //   if (value == null) {
    //     isFirstOpen = true;
    //     isUpdate = false;
    //   } else if (value < versionCode) {
    //     isFirstOpen = false;
    //     isUpdate = true;
    //   } else {
    //     isFirstOpen = false;
    //     isUpdate = false;
    //   }
    //   _updateCacheAppBuildVersionNumber(versionCode);
    // });

    int versionCode = currentVersionCode;
    if (_cacheAppBuildVersionNumber == null) {
      isFirstOpen = true;
      isUpdate = false;
    } else if (_cacheAppBuildVersionNumber! < versionCode) {
      isFirstOpen = false;
      isUpdate = true;
    } else {
      isFirstOpen = false;
      isUpdate = false;
    }
    _updateCacheAppBuildVersionNumber(versionCode);
  }

  /// 是否在审核
  Future<bool> get isAuditing async {
    if (Platform.isIOS) {
      final status = await _cacheAuditStatus;
      if (_didUpdateAuditStatus) {
        return status == 1;
      } else {
        return _isUpdateOrFirstOpen || status == 1;
      }
    } else {
      return false;
    }
  }

  /// 检测审核状态
  void checkAudit({bool isFirst = false}) {
    if (isFirst) {
      _updateFirstOpenFlag();
    }
    if (Platform.isIOS) {
      MSXHomeRepository().versionStats(build: currentVersionCode).then((value) {
        switch (value) {
          case 0:
            updateCacheAuditStatus(2);
            break;
          case 1:
            updateCacheAuditStatus(1);
            break;
          case 2:
            updateCacheAuditStatus(2);
            break;
          default:
            updateCacheAuditStatus(2);
            break;
        }
        // isAuditing.then((value) {
        //   eventBus.fire(
        //       MSXAppAuditEvent(eventParams: {'isAuditing': value ? '1' : '0'}));
        // });
      }).onError((error, stackTrace) {
        logger.e(error.toString());
      });
    }
  }
}
