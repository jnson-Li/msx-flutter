import 'package:msx/msx_common/msx_request/msx_http_request.dart';

String HEADER_CLIENT_DEVICE_ID() => "client-device-id";

String HEADER_CLIENT_DEVICE_NAME() => "client-device-name";

class MSXCommonRepository {
  // 翻译接口
  final String _translatorPath = '/ex/app/public/translate';

  //获取列表的接口
  static Future<void> setTimezone(int timezone) async {
    try {

      final resultJson = await MSXRequest().put(
          path: '/ex/user/user/setTimezone', data: {'timezone': timezone});

    } catch (e) {}
  }

  /// 获取翻译，类似lokalize
  Future<String?> getTranslate(String key) async {
    final response = await MSXRequest()
        .get(path: _translatorPath, queryParameters: {'key': key});
    if (response == null) {
      return null;
    }
    return response['content'];
  }
}
