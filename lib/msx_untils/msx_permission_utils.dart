import 'dart:io';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 权限状态
enum MSXJCPermissionStatus {
  /// 开通权限
  authorized,

  /// 拒绝权限
  denied;
}

/// 权限类型
enum MSXJCPermission {
  /// 相机
  camera,

  /// 麦克风
  microphone,

  /// 照片
  photos,

  /// 通知
  notification,

  /// 通话
  callPhone;

  /// 权限
  Permission get _permission {
    switch (this) {
      case MSXJCPermission.camera:
        return Permission.camera;
      case MSXJCPermission.microphone:
        return Permission.microphone;
      case MSXJCPermission.photos:
        if (Platform.isAndroid) {
          return Permission.manageExternalStorage;
        } else {
          return Permission.photos;
        }
      case MSXJCPermission.notification:
        return Permission.notification;
      case MSXJCPermission.callPhone:
        return Permission.phone;
    }
  }

  /// 权限开通状态 只获取状态时使用
  Future<MSXJCPermissionStatus> get status async {
    final s = await _permission.status;
    switch (s) {
      case PermissionStatus.provisional:
      case PermissionStatus.limited:
      case PermissionStatus.granted:
        return MSXJCPermissionStatus.authorized;
      case PermissionStatus.denied:
      case PermissionStatus.restricted:
      case PermissionStatus.permanentlyDenied:
        return MSXJCPermissionStatus.denied;
    }
  }

  /// 权限检查 一定要使用到这个权限时使用
  /// [onPass] 权限通过的回调
  /// [onCancel] 权限设置提示弹窗点击‘取消’回调
  /// [onAfterSetting] 权限设置提示弹窗点击‘去设置’事件完成后的回调
  void check(
    BuildContext context, {
    bool ifHideTips = false,
    VoidCallback? onPass,
    VoidCallback? onCancel,
    VoidCallback? onAfterSetting,
  }) {
    switch (this) {
      case MSXJCPermission.camera:
      case MSXJCPermission.microphone:
      case MSXJCPermission.photos:
      case MSXJCPermission.notification:
        break;
      case MSXJCPermission.callPhone:
        // iOS 拨打电话不需要权限
        if (Platform.isIOS) {
          onPass?.call();
          return;
        }
        break;
    }
    _permission.status.then((previousStatus) {
      _permission.request().then((value) {
        switch (value) {
          case PermissionStatus.granted:
          case PermissionStatus.limited:
          case PermissionStatus.provisional:
            onPass?.call();
            break;
          case PermissionStatus.denied:
          case PermissionStatus.restricted:
          case PermissionStatus.permanentlyDenied:
            if (ifHideTips || previousStatus == PermissionStatus.denied) {
              onCancel?.call();
            } else {
              permissionSettingPrompt(context,
                  onCancel: onCancel, onAfterSetting: onAfterSetting);
            }
            break;
        }
      }).onError((error, stackTrace) {
        logger.e(error.toString());
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  // 设置权限提示
  void permissionSettingPrompt(BuildContext context,
      {VoidCallback? onCancel, VoidCallback? onAfterSetting}) {
    ///如果是通知权限，暂不开启
    if (this == MSXJCPermission.notification) {
      return;
    }

    showBasicDialog(
      context: context,
      content: _deniedPromptMessage(context),
      barrierDismissible: false,
      negativeText: context.l10n().cancel,
      negativeOnPressed: onCancel,
      positiveText: context.l10n().to_set,
      positiveOnPressed: () {
        openAppSettings();
        switch (this) {
          case MSXJCPermission.camera:
          case MSXJCPermission.microphone:
          case MSXJCPermission.photos:
          case MSXJCPermission.callPhone:
            break;
          case MSXJCPermission.notification:
            context.popHybrid();
            break;
        }
        onAfterSetting?.call();
      },
    );
  }

  // 未开启提示信息
  String _deniedPromptMessage(BuildContext context) {
    switch (this) {
      case MSXJCPermission.camera:
        if (Platform.isAndroid) {
          return context.l10n().permissions_camera_remind;
        } else {
          return context.l10n().permissions_camera_apple_remind;
        }
      case MSXJCPermission.microphone:
        if (Platform.isAndroid) {
          return context.l10n().permissions_voice_remind;
        } else {
          return context.l10n().permissions_microphone_remind;
        }
      case MSXJCPermission.photos:
        return context.l10n().permissions_photos_remind;
      case MSXJCPermission.notification:
        return context.l10n().permissions_notification_remind;
      case MSXJCPermission.callPhone:
        return context.l10n().permissions_phone_remind;
    }
  }
}
