import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class MSXUserSettingRepository {
  /// 通知语言
  ///
  Future<String?> userGetPushLang() async {
    final result =
        await MSXRequest().get(path: '/ex/message/private/user-lang');
    return result != null ? result['lang'] : null;
  }

  /// 设置通知语言
  ///
  Future<bool?> userSetPushLang(String lang) async {
    final result = await MSXRequest()
        .put(
          path: '/ex/message/private/user-lang', data: {"lang": lang},
        );
    return result;
  }
}
