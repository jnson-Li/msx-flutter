import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:url_launcher/url_launcher.dart';

/// 邀请文案在 Android 通过 text 深链参数交给 X，避免 message 参数打开空白编辑页。
class MSXInvitationXShare {
  MSXInvitationXShare._();

  static Future<void> share({required String text}) async {
    if (text.trim().isEmpty) return;
    if (defaultTargetPlatform != TargetPlatform.android) {
      await MSXHostAppRepository().shareToX(text: text);
      return;
    }

    // 复用公共平台参数，避免邀请入口与 K 线、仓位等入口的 X 深链参数再次分叉。
    // 编码完整文案以保留换行和邀请链接查询参数；未安装或启动失败时继续回退 Web。
    final appUri = MSXHostAppRepository.xAppUri(text);
    try {
      if (await canLaunchUrl(appUri)) {
        final opened =
            await launchUrl(appUri, mode: LaunchMode.externalApplication);
        if (opened) return;
      }
    } on PlatformException catch (error) {
      logger.w('invitation X deep link failed: code=${error.code}');
    }

    try {
      final opened = await launchUrl(
        MSXHostAppRepository.xWebUri(text),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) logger.w('invitation X web share not opened');
    } on PlatformException catch (error) {
      logger.w('invitation X web share failed: code=${error.code}');
    }
  }
}
