import 'dart:async';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/main.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';
import 'package:local_auth_android/src/auth_messages_android.dart';
import 'package:flutter/services.dart';

class MSXLocalAuth {
  MSXLocalAuth._();
  String? lastErrorCode;
  static final MSXLocalAuth _instance = MSXLocalAuth._();

  static MSXLocalAuth get instance {
    return _instance;
  }

  factory MSXLocalAuth() {
    return _instance;
  }
  var localAuth = LocalAuthentication();
  OverlayEntry? entry;

  Future<bool> canCheckBiometrics() async {
    return await localAuth.isDeviceSupported();
  }

  Future<List<BiometricType>> availableBiometrics() async {
    return await localAuth.getAvailableBiometrics();
  }

  Future<bool> authenticate(BuildContext context, {bool showBackground = false, Widget? background, VoidCallback? onNotOpen}) async {
      //有传入的context，则展示退出后的封面图
      if (showBackground) {
          if (entry != null) {
            try {
              entry?.remove();
              entry = null;
            } catch (_) {}
          }
          entry = OverlayEntry(
            builder: (_) {
              return background ?? Container();
            },
          );
          Overlay.of(context).insert(entry!);
      }

      lastErrorCode = null;
      try {
        var iosStrings = IOSAuthMessages(
          cancelButton: context
              .l10n()
              .cancel,
          goToSettingsButton: context
              .l10n()
              .to_set,
          goToSettingsDescription: context
              .l10n()
              .local_auth_go_to_settings,
          lockOut: context
              .l10n()
              .local_auth_lock_out,
          localizedFallbackTitle: "",
        );
        var androidStrings = AndroidAuthMessages(
          signInTitle: context
              .l10n()
              .local_auth_verify_need,
          biometricHint: "",
          biometricRequiredTitle: context
              .l10n()
              .local_auth_verify_need,
          biometricNotRecognized: context
              .l10n()
              .local_auth_not_recognized,
          biometricSuccess: context
              .l10n()
              .success,
          cancelButton: context
              .l10n()
              .cancel,
          goToSettingsButton: context
              .l10n()
              .to_set,
          goToSettingsDescription: context
              .l10n()
              .local_auth_go_to_settings,
        );
        return await localAuth.authenticate(
            localizedReason: ' ',
            options: const AuthenticationOptions(
                useErrorDialogs: true, biometricOnly: false),
            // android 只使用生物识别
            authMessages: [iosStrings, androidStrings]).then((value) {
          if (showBackground && value) {
            entry?.remove();
            entry = null;
          }
          return value;
        });
      } on PlatformException catch (e) {
        if (showBackground) {
          // entry?.remove();
        }
        lastErrorCode = e.code;
        if (lastErrorCode == "auth_in_progress") {
          lastErrorCode = "LockedOut";
        }
        // 未开启
        if (MSXLocalAuth.instance.lastErrorCode == 'NotAvailable' ||
            MSXLocalAuth.instance.lastErrorCode == 'NotEnrolled' ||
            MSXLocalAuth.instance.lastErrorCode == 'PasscodeNotSet') {
          // onNotOpen?.call();

          // MSXCommonDialogWidget.show(
          //     context: context, child: MSXPrivateKeyDialogWidget(type: MSXPrivateKeyDialogWidgetType.openBiometric))
          //     .then((value) {
          //   if (value == true) {
          //     HostAppInfoApi().toSystemSettingPage();
          //   }
          // });
          if (showBackground) {
            // exit(0);
          }
        }
        // 失败过多
        // else if (MSXLocalAuth.instance.lastErrorCode == 'LockedOut' ||
        //     MSXLocalAuth.instance.lastErrorCode == 'PermanentlyLockedOut') {
        //   if (isShowingRetryAlert == false) {
        //     isShowingRetryAlert = true;
        //
        //     AuthDialog.showTryTooManyDialog(context, () {
        //       checkLaunchLock();
        //       isShowingRetryAlert = false;
        //     });
        //   }
        // }
        // 取消
        else {
          if (showBackground) {
            // exit(0);
          }
        }
        return false;
      }
  }
}
