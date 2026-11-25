import 'package:get/get.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

/// 主题模式控制器（GetX）
/// 通过原生 MSXAppInfo 变更事件实时更新 isDark，从而驱动页面重建
class MSXThemeModeController extends GetxController with MSXAppInfoEventObserver {
  final RxBool isDark = false.obs;

  @override
  void onInit() {
    super.onInit();
    isDark.value = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    // 监听原生 appInfo 变更
    hostAppRepository.addAppInfoObserver(
      this,
    );
  }

  @override
  void onClose() {
    // 取消监听
    hostAppRepository.removeAppInfoObserver(this);
    super.onClose();
  }

  @override
  void appInfoChanged(MSXAppInfo appInfo) {
    isDark.value = appInfo.themeMode == 'dark';
  }
}


