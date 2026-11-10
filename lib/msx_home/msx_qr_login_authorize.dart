import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';

/// 扫码登录授权：获取扫码私钥后决定后续流程。
///
/// - 返回有效私钥时调用 [onAuthorized] 继续登录；
/// - 服务端成功响应但未返回私钥，或请求异常时调用 [onFailed] 进入失败页，
///   避免页面停留在无响应状态；
/// - 请求返回时 [isActive] 为 false（如页面已销毁）则不再触发任何回调。
Future<void> msxAuthorizeQrLogin({
  required Future<MSXQrLoginPrivateKey?> Function() authorize,
  required bool Function() isActive,
  required void Function(MSXQrLoginPrivateKey value) onAuthorized,
  required void Function() onFailed,
}) async {
  MSXQrLoginPrivateKey? value;
  try {
    value = await authorize();
  } catch (error) {
    // 仅记录异常类型，避免输出二维码 Key 等敏感信息
    logger.w('扫码登录获取私钥失败: ${error.runtimeType}');
    value = null;
  }
  if (!isActive()) return;
  if (value != null) {
    onAuthorized(value);
  } else {
    onFailed();
  }
}
