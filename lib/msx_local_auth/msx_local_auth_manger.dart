import 'dart:io';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth_page.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_private_key_dialog_widget.dart';
import 'package:local_auth/local_auth.dart';

import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';

class MSXLocalAuthManager {
  MSXLocalAuthManager._internal() {}
  static final MSXLocalAuthManager _instance = MSXLocalAuthManager._internal();
  factory MSXLocalAuthManager() => _instance;

  bool hasShow = false;

  init() async {
    // 刚进入lifecycle不执行
    // MSXAppLifecycleManager().addLifecycleStateListener(_lifecycleFunc);
    //iOS App 进入前台
    eventBus.on<MSXAppEnterForegroundEvent>().listen((event) {
      showLockView();
    });
  }

  void showLockView() async {
    bool need = await _needShow();
    if (need) {
      BuildContext? context = Global.navigatorKey.currentState?.context;
      context?.let((self) async {
        var availableBiometrics = await MSXLocalAuth().availableBiometrics();
        bool isFaceId = availableBiometrics.firstWhereOrNull((e) => e == BiometricType.face) != null;
          await Future .delayed(const Duration(milliseconds: 300));
          if (context.mounted) {
            authenticate(context, showBackground: true, background: MSXLocalAuthPage(isFaceId: isFaceId)).then((_) {});
          }
      });
    }
  }

  Future<bool> authenticate(BuildContext context, {bool showBackground = false, Widget? background, bool fromWeb3 = false}) async {
    //设置之前的状态
    bool last = await _needShow();
    return MSXLocalAuth().authenticate(context, showBackground: showBackground, background: background, onNotOpen: () {
      if (fromWeb3) {
        MSXCommonDialogWidget.show(
            context: context, child: MSXPrivateKeyDialogWidget(type: MSXPrivateKeyDialogWidgetType.openBiometric))
            .then((value) {
          if (value == true) {
            HostAppInfoApi().toSystemSettingPage();
          }
        });
      } else {
        showBasicDialog(
            context: context,
            iconWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxLoginFaceIdNotSet, width: 44,height: 44),
            title: context.l10n().hint,
            contentIsCenter: true,
            content: context.l10n().local_auth_set_alert,
            negativeText: context.l10n().cancel,
            positiveBgColor: context.cvColors().bgInversePrimary,
            positiveText: context.l10n().leave,
            borderRadius: BorderRadius.all(Radius.circular(6)),
            positiveOnPressed: () {
              HostAppInfoApi().toSystemSettingPage();
            }
        );
      }

    }).then((result) {
      if (last) {
        hasShow = true;
      }
      return result;
    });
  }

  Future<bool> _needShow() async {
    if (Platform.isAndroid) {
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
