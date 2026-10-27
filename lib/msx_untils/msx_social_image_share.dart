import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_untils/msx_share_util.dart';

/// 充值保存图分享目标：X / Telegram 走原生直达，失败再回落系统分享。
enum MSXSocialShareApp { x, telegram }

/// 将海报图分享到指定社交 App。
///
/// Android：`ACTION_SEND` + `setPackage`，直接打开目标 App 发图。
/// iOS：无法指定 Activity，先把图片写入剪贴板再 `openURL` 打开 App；
/// 未安装时提示后回落系统分享面板。
class MSXSocialImageShare {
  MSXSocialImageShare._();

  static const channelName = 'msx_social_share';
  static const MethodChannel channel = MethodChannel(channelName);

  static List<String> androidPackages(MSXSocialShareApp app) {
    switch (app) {
      case MSXSocialShareApp.x:
        return const ['com.twitter.android'];
      case MSXSocialShareApp.telegram:
        return const [
          'org.telegram.messenger',
          'org.telegram.messenger.web',
          'org.thunderdog.challegram',
        ];
    }
  }

  static List<String> iosSchemes(MSXSocialShareApp app) {
    switch (app) {
      case MSXSocialShareApp.x:
        return const ['twitter://post', 'twitter://'];
      case MSXSocialShareApp.telegram:
        return const ['tg://msg', 'tg://', 'telegram://'];
    }
  }

  static Future<bool> shareImageBytes({
    required BuildContext context,
    required Uint8List bytes,
    MSXSocialShareApp? app,
  }) async {
    if (app == null) {
      return MSXShareHelper.shareImageBytes(context: context, bytes: bytes);
    }
    final tempFile = await MSXShareHelper.createTempImageFile(bytes);
    if (tempFile == null) {
      if (context.mounted) {
        XCMToast.error(context.l10n().share_save_fail);
      }
      return false;
    }
    var openedTargetApp = false;
    try {
      openedTargetApp = await _shareToInstalledApp(tempFile, app);
      if (openedTargetApp) {
        if (Platform.isIOS && context.mounted) {
          XCMToast.success(context.l10n().share_image_copied_open_app);
        }
        return true;
      }
      if (context.mounted) {
        XCMToast.error(context.l10n().share_app_not_installed);
        return MSXShareHelper.shareImageBytes(context: context, bytes: bytes);
      }
      return false;
    } on PlatformException catch (error) {
      logger.e('social share failed: ${error.code}');
      if (context.mounted) {
        return MSXShareHelper.shareImageBytes(context: context, bytes: bytes);
      }
      return false;
    } finally {
      unawaited(MSXShareHelper.cleanupTempImageFile(tempFile));
    }
  }

  static Future<bool> _shareToInstalledApp(
    File tempFile,
    MSXSocialShareApp app,
  ) async {
    if (Platform.isAndroid) {
      final opened = await channel.invokeMethod<bool>(
        'shareImageToApp',
        {
          'path': tempFile.path,
          'packages': androidPackages(app),
        },
      );
      return opened == true;
    }
    if (Platform.isIOS) {
      final opened = await channel.invokeMethod<bool>(
        'shareImageToApp',
        {
          'path': tempFile.path,
          'schemes': iosSchemes(app),
        },
      );
      return opened == true;
    }
    return false;
  }
}
