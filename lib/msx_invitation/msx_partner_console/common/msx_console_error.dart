import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

/// 合伙人后台接口的业务错误码，含义与 Web 合伙人后台一致。
class MSXConsoleErrorCode {
  MSXConsoleErrorCode._();

  /// 邀请码重复
  static const inviteCodeExists = 'COSMOS_1031';

  /// 短链接重复
  static const shortLinkExists = 'COSMOS_1032';

  /// 取出接口返回的业务错误码（如 COSMOS_1031）；不是业务错误时返回空。
  static String? of(Object error) {
    if (error is! MSXJCBizError) {
      return null;
    }
    return error.message.isNotEmpty ? error.message : error.mc;
  }
}
