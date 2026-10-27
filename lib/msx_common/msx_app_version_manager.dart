import 'dart:io';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

const cacheAppBuildVersionNumberKey = 'kCacheAppBuildVersionNumber';
const cacheAPPAuditingKey = 'kCacheAPPAuditingKey';

class MSXAppVersionManager {
  MSXAppVersionManager._internal();

  factory MSXAppVersionManager() => _singleton;

  static final MSXAppVersionManager _singleton = MSXAppVersionManager._internal();

  // final _localDataStore = LocalDataStore();

  /// 首次打开
  var isFirstOpen = true;

  /// 首次更新
  var isUpdate = true;

  void updateCacheAuditStatus(int auditStatus) {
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

  /// iOS 固定使用审核中规则；首次安装、旧缓存和服务端审核状态不能切换展示。
  /// Android 保持原有非审核逻辑。
  Future<bool> get isAuditing async => Platform.isIOS;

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
