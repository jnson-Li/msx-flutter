
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_settings/msx_model/msx_settings_model.dart';

class MSXSettingsRepository {

  /// 获取通知开启与否的列表
  Future<List<MSXUserNoticeConfig>?> getUserNoticeConfigList() async {
    final resultJson = await MSXRequest()
        .get(path: "/ex/message/private/user-notice-config/list");
    if (resultJson is List) {
      return resultJson.map((e) => MSXUserNoticeConfig.fromJson(e)).toList();
    }
    return null;
  }

  ///设置不同类型的通知
  Future setUserNoticeConfig({MSXUserNoticeConfig? config}) async {
    final resultJson = await MSXRequest().put(path: "/ex/message/private/user-notice-config",data: {
      'channel':config?.channel,
      'type':config?.type,
      'enabled':config?.enabled,
    },
    );
    return resultJson;
  }
}