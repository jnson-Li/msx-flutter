import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:msx/msx_common/msx_app_lifecycle_manager.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth_page.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_private_key_dialog_widget.dart';
import 'package:local_auth/local_auth.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';

class MSXLocalAuthManager {
  MSXLocalAuthManager._internal() {}
  static final MSXLocalAuthManager _instance = MSXLocalAuthManager._internal();
  factory MSXLocalAuthManager() => _instance;

  bool hasShow = false;
  bool _isCheckingLock = false;

  /// 当前是否正处于启动生物识别锁检查或锁屏遮罩展示阶段（供低优先级弹窗主动避让）
  bool get isLockActive =>
      _isCheckingLock || MSXLocalAuth().entry?.mounted == true;

  init() async {
    // 监听应用进入后台，重置验证状态，以便下次进入前台时重新验证
    MSXAppLifecycleManager().addLifecycleStateListener((state) {
      debugPrint("🔔 APP Lifecycle State changed to: $state. (Current hasShow: $hasShow)");
      if (MSXLocalAuthLifecyclePolicy.shouldResetAuthentication(state)) {
        hasShow = false;
        debugPrint("🔔 hasShow was set to false because state is $state");
      } else if (state == AppLifecycleState.resumed) {
        debugPrint("🔔 APP resumed. Calling showLockView()...");
        showLockView();
      }
    });
  }

  Future<void> showLockView() async {
    debugPrint("🔔 showLockView called. hasShow is currently: $hasShow");
    // 若本次应用生命周期内已完成过一次生物识别验证（如刚登录完成），不再重复弹出
    if (hasShow || _isCheckingLock || MSXLocalAuth().entry?.mounted == true) {
      return;
    }
    _isCheckingLock = true;
    try {
      final need = await _needShow();
      debugPrint("🔔 showLockView need is: $need");
      if (!need) return;

      final context = Global.navigatorKey.currentState?.context;
      if (context != null) {
        var availableBiometrics = await MSXLocalAuth().availableBiometrics();
        if (Platform.isIOS) {
          final iosInfo = await DeviceInfoPlugin().iosInfo;
          if (MSXLocalAuthStartupPolicy.shouldSkipSimulatorLock(
            isPhysicalDevice: iosInfo.isPhysicalDevice,
            hasBiometrics: availableBiometrics.isNotEmpty,
          )) {
            // 无生物识别能力的 iOS 模拟器无法完成系统认证，直接放行首页。
            MSXLocalAuth().dismissBackground();
            hasShow = true;
            debugPrint(
                'iOS simulator has no enrolled biometrics; skip startup lock.');
            return;
          }
        }
        bool isFaceId = availableBiometrics
                .firstWhereOrNull((e) => e == BiometricType.face) !=
            null;
        await Future.delayed(const Duration(milliseconds: 300));
        if (context.mounted) {
          await authenticate(context,
              showBackground: true,
              background: MSXLocalAuthPage(isFaceId: isFaceId));
        }
      }
    } catch (error, stackTrace) {
      debugPrint('启动生物识别锁失败: ${error.runtimeType}');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isCheckingLock = false;
    }
  }

  Future<bool> authenticate(BuildContext context,
      {bool showBackground = false,
      Widget? background,
      bool fromWeb3 = false}) async {
    //设置之前的状态
    bool last = await _needShow();
    if (!context.mounted) return false;
    return MSXLocalAuth().authenticate(context,
        showBackground: showBackground, background: background, onNotOpen: () {
      if (fromWeb3) {
        MSXCommonDialogWidget.show(
                context: context,
                child: const MSXPrivateKeyDialogWidget(
                    type: MSXPrivateKeyDialogWidgetType.openBiometric))
            .then((value) {
          if (value == true) {
            HostAppInfoApi().toSystemSettingPage();
          }
        });
      } else {
        showBasicDialog(
            context: context,
            iconWidget: SvgPicture.asset(
                MsximageAsset.assetSvgMsxLoginFaceIdNotSet,
                width: 44,
                height: 44),
            title: context.l10n().hint,
            contentIsCenter: true,
            content: context.l10n().local_auth_set_alert,
            negativeText: context.l10n().cancel,
            positiveBgColor: context.cvColors().bgInversePrimary,
            positiveText: context.l10n().leave,
            borderRadius: const BorderRadius.all(Radius.circular(6)),
            positiveOnPressed: () {
              HostAppInfoApi().toSystemSettingPage();
            });
      }
    }).then((result) {
      if (last && result) {
        hasShow = true;
      }
      return result;
    });
  }

  Future<bool> _needShow() async {
    if (Platform.isAndroid) {
      return false;
    }

    if (!MSXUserInfoManager().isLogin()) {
      return false;
    }

    var originalValue = MSXMMKVUtil.getBool(
        Platform.isAndroid
            ? MSXMmkvKeyConstants.kAndroidLocalAuthOpenKey
            : MSXMmkvKeyConstants.kIOSLocalAuthOpenKey,
        defaultValue: false)!;
    bool isOpen;
    if (!originalValue) {
      isOpen = false;
    } else {
      isOpen = originalValue;
    }

    return isOpen;
  }
}

/// iOS Face ID 系统弹窗会暂时触发 inactive；只有真正离开应用时才重置认证状态。
class MSXLocalAuthLifecyclePolicy {
  const MSXLocalAuthLifecyclePolicy._();

  static bool shouldResetAuthentication(AppLifecycleState state) =>
      state == AppLifecycleState.paused || state == AppLifecycleState.hidden;
}

/// 仅跳过未配置生物识别的 iOS 模拟器锁屏，实体设备仍保持原认证策略。
class MSXLocalAuthStartupPolicy {
  const MSXLocalAuthStartupPolicy._();

  static bool shouldSkipSimulatorLock({
    required bool isPhysicalDevice,
    required bool hasBiometrics,
  }) =>
      !isPhysicalDevice && !hasBiometrics;
}
