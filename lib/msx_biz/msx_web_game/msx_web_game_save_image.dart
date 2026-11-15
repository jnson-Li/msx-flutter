import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_untils/msx_image_download_util.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:permission_handler/permission_handler.dart';

import 'msx_web_game_bridge.dart';

/// 保存相册前的权限结果，对应 RN `ensureSavePhotoPermission`。
enum MSXSavePhotoPermission { granted, denied, needSettings }

/// 检查并申请“写入相册”权限。
///
/// iOS 只需要仅添加权限；Android 10（API 29）及以上通过 MediaStore 写入，不需要存储权限，
/// 更低版本才申请存储权限。
Future<MSXSavePhotoPermission> ensureSavePhotoPermission() async {
  final Permission permission;
  if (Platform.isIOS) {
    permission = Permission.photosAddOnly;
  } else if (Platform.isAndroid) {
    final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    if (sdkInt >= 29) return MSXSavePhotoPermission.granted;
    permission = Permission.storage;
  } else {
    return MSXSavePhotoPermission.granted;
  }

  final current = await permission.status;
  if (current.isGranted || current.isLimited) {
    return MSXSavePhotoPermission.granted;
  }
  if (current.isPermanentlyDenied) {
    return MSXSavePhotoPermission.needSettings;
  }

  final requested = await permission.request();
  if (requested.isGranted || requested.isLimited) {
    return MSXSavePhotoPermission.granted;
  }
  if (requested.isPermanentlyDenied) {
    return MSXSavePhotoPermission.needSettings;
  }
  return MSXSavePhotoPermission.denied;
}

/// 处理 H5 的保存图片请求：权限检查 → 写入相册 → 结果提示。
///
/// [contextGetter] 在每次异步返回后重新读取，页面已销毁（返回 null）时不再提示。
Future<void> handleWebGameSaveImage(
  MSXSaveImageParams params,
  BuildContext? Function() contextGetter,
) async {
  try {
    final permission = await ensureSavePhotoPermission();
    final context = contextGetter();
    if (context == null || !context.mounted) return;

    switch (permission) {
      case MSXSavePhotoPermission.denied:
        XCMToast.error(context.l10n().web_game_no_permission_toast);
        return;
      case MSXSavePhotoPermission.needSettings:
        // 权限被永久拒绝：引导用户去系统设置开启。
        MSXJCPermission.photos.permissionSettingPrompt(context);
        return;
      case MSXSavePhotoPermission.granted:
        break;
    }

    final fileName =
        params.fileName ?? 'image-${DateTime.now().millisecondsSinceEpoch}.png';
    final result = await MSXImageSaverService.saveBase64Image(
      params.dataUrl,
      customFileName: fileName,
    );
    final afterContext = contextGetter();
    if (afterContext == null || !afterContext.mounted) return;
    if (result.isSuccess) {
      XCMToast.success(afterContext.l10n().share_save_success);
    } else {
      // 只记录失败状态，不输出图片内容。
      debugPrint('[WebGame] 保存图片失败');
      XCMToast.error(afterContext.l10n().web_game_error_toast);
    }
  } catch (error) {
    debugPrint('[WebGame] 保存图片异常: ${error.runtimeType}');
    final context = contextGetter();
    if (context != null && context.mounted) {
      XCMToast.error(context.l10n().web_game_error_toast);
    }
  }
}
