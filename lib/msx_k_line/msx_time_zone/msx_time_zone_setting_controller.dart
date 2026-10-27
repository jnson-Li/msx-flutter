import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_apis/msx_common/msx_common_repository.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


enum MSXTimeZone {
  Zone0(0),
  Zone8(8),
  Zone24(24);

  const MSXTimeZone(this.zone);

  final int zone;
}

MSXTimeZoneSettingController get timeZoneSettingController {
  if (Get.isRegistered<MSXTimeZoneSettingController>()) {
    return Get.find<MSXTimeZoneSettingController>();
  } else {
    return Get.put(MSXTimeZoneSettingController(), permanent: true);
  }
}

class MSXTimeZoneSettingController extends GetxController {

  static const String timeZoneKey = 'timeZoneKey';

  int get timezone => timezoneRx.value;
  int get timezoneInHour => (timezone / 3600).toInt();

  RxInt timezoneRx = (24 * 3600).obs;

  @override
  void onInit() {
    super.onInit();
    initTimezone();
  }

  Future<void> initTimezone() async {
    if (MSXUserInfoManager().isLogin()) {
      timezoneRx.value = MSXUserInfoManager().getUserInfo()?.timezone ?? (24 * 3600);
    } else {
      
      timezoneRx.value = MSXMMKVUtil.getInt(timeZoneKey) ?? (24 * 3600);
    }
  }

  Future<void> saveTimezone(int zone) async {
    timezoneRx.value = zone;
    if (MSXUserInfoManager().isLogin()) {
      await MSXCommonRepository.setTimezone(zone);
      MSXUserInfoManager().getUserInfoFromApi();
    } else {

      MSXMMKVUtil.setInt(timeZoneKey, zone);
    }
    update();
  }

  static String getTimeZoneString(BuildContext context, int timezone) {
    switch(timezone) {
      case 0:
        return 'UTC';
      case 8:
        return 'UTC+8';
      default:
        return context.l10n().user_setting_timezone_utc24_title;
    }
  }

}