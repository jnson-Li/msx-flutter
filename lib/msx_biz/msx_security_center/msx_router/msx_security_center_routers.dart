import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_bind_and_change_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_create_password_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_local_authentication/msx_gesture_password_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkeys_manager_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_answer_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_kyc_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_main_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_set_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_success_page.dart';
import 'package:msx/msx_user_center/msx_ui/msx_link_account_page.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_security_center/msx_close_account/msx_close_account_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_download_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page_reset.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_management_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fast_withdraw/msx_fast_withdraw_settings_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_confirm_page.dart';

class MSXSecurityCenterRouters {
  /// 验证项管理
  static const faItemManagement = '/fa-item-management';

  /// 2fa 安全验证
  static const faItemCheck = '/fa-item-check';

  static const faItemCheckReset = '/fa-item-check/reset';

  /// 下载并安装 谷歌验证器
  static const googleAuthenticatorDownload = '/google-authenticator-download';

  /// 验证器密钥
  static const googleAuthenticatorSecretKey =
      '/google-authenticator-secret-key';

  /// 重置安全项首页
  static const resetFaItemMain = '/reset-fa-item-main';

  /// 重置安全项 确认
  static const resetFaItemConfirm = '/reset-fa-item-confirm';

  /// 重置安全项 账户设置页
  static const resetFaItemSet = '/reset-fa-item-set';

  /// 重置安全项 答题页
  static const resetFaItemAnswer = '/reset-fa-item-answer';

  /// 重置安全项 kyc 页
  static const resetFaItemKyc = '/reset-fa-item-kyc';

  /// 重置安全项 成功页
  static const resetFaItemSuccess = '/reset-fa-item-success';

  /// 通行密钥管理
  static const passkeysManager = '/passkeys-manager';

  /// 手势解锁
  static const gesturePassword = '/gesture-password';

  /// 快捷提币设置
  static const fastWithdrawSettings = '/fast-withdraw-settings';

  /// 创建密码页面
  static const createPasswordPage = '/create-password';

  /// 关联账号
  static const linkAccount = '/link_account';

  /// 关闭账号
  static const closeAccount = '/close-account';

  /// 跳转 下载并安装 谷歌验证器
  static void goGoogleAuthDownloadPage(BuildContext context, {String? faResultId}) {
    final path = '${MSXSecurityCenterRouters.googleAuthenticatorDownload}?faResultId=$faResultId';
    context.push(path);
  }

  /// 用户设置
  static void goFaItemManagementPage(BuildContext context,
      {bool isReplace = false,
      required MSXSecurityFaType faType,
      MSXUserFaConfigs? configs}) {
    final path = '$faItemManagement?faType=${faType.value}';
    if (isReplace) {
      context.pushReplacement(path, extra: configs);
    } else {
      context.push(path, extra: configs);
    }
  }

  /// 安全验证
  static void goFaItemCheckPage(BuildContext context,
      {required MSXFaBizType faBizType,
      required MSXFaAuthItemsModel model,
      String? faResultId,
      int? isAnswer,
      int? useLargeTitle,
      String? googleSecret}) {
    final authItems = jsonEncode(model.faAuthItems());
    var path =
        '$faItemCheck?faBizType=${faBizType.value}&faCheckId=${model.faCheckId}&authItems=$authItems';
    if (faResultId != null) {
      path += '&faResultId=$faResultId';
    }
    if (isAnswer != null) {
      path += '&isAnswer=$isAnswer';
    }
    if (useLargeTitle != null) {
      path += '&useLargeTitle=$useLargeTitle';
    }
    if (googleSecret != null) {
      path += '&googleSecret=$googleSecret';
    }
    context.push(path);
  }

  /// 安全验证 for 重置安全想
  static void goFaItemCheckPageReset(BuildContext context,
      {required MSXFaBizType faBizType,
      required MSXFaAuthItemsModel model,
      String? faResultId,
      int? isAnswer,
      int? useLargeTitle,
      String? googleSecret}) {
    final authItems = jsonEncode(model.faAuthItems());
    var path =
        '$faItemCheckReset?faBizType=${faBizType.value}&faCheckId=${model.faCheckId}&authItems=$authItems';
    if (faResultId != null) {
      path += '&faResultId=$faResultId';
    }
    if (isAnswer != null) {
      path += '&isAnswer=$isAnswer';
    }
    if (useLargeTitle != null) {
      path += '&useLargeTitle=$useLargeTitle';
    }
    if (googleSecret != null) {
      path += '&googleSecret=$googleSecret';
    }
    context.push(path);
  }

  /// 验证器密钥
  static void goGoogleAuthenticatorSecretKeyPage(BuildContext context,
      {required MSXFaBizType faBizType,
      bool isReplace = false,
      String? faResultId,
      bool isBind = false}) {
    var path = googleAuthenticatorSecretKey;
    if (faResultId != null) {
      path +=
          '?faResultId=$faResultId&faBizType=${faBizType.value}&isBind=$isBind';
    }
    if (isReplace) {
      context.pushReplacement(path);
    } else {
      context.push(path);
    }
  }

  /// 重置安全项-主页
  static void goResetFaItemMainPage(BuildContext context, {String? faCheckId}) {
    var path = resetFaItemMain;
    if (faCheckId != null) {
      path += '?faCheckId=$faCheckId';
    }
    context.push(path);
  }

  /// 重置安全项-确认
  static void goResetFaItemConfirmPage(
    BuildContext context, {
    required MSXFaBizType faBizType,
    String? faCheckId,
  }) {
    var path = '$resetFaItemConfirm?faBizType=${faBizType.value}';
    if (faCheckId != null) {
      path += '&faCheckId=$faCheckId';
    }
    context.push(path);
  }

  /// 重置安全项-设置账号
  static void goResetFaItemSetPage(
    BuildContext context, {
    required MSXFaBizType faBizType,
    required String faCheckId,
    required String faResultId,
    int? isAnswer,
  }) {
    var path =
        '$resetFaItemSet?faBizType=${faBizType.value}&faCheckId=$faCheckId&faResultId=$faResultId';
    if (isAnswer != null) {
      path += '&isAnswer=$isAnswer';
    }
    context.push(path);
  }

  /// 重置安全项-答题
  static void goResetFaItemAnswerPage(
    BuildContext context, {
    required MSXFaBizType faBizType,
    required String faCheckId,
    required String faResultId,
    String? faResetAuthId,
  }) {
    var path =
        '$resetFaItemAnswer?faBizType=${faBizType.value}&faCheckId=$faCheckId&faResultId=$faResultId';
    if (faResetAuthId != null) {
      path += '&faResetAuthId=$faResetAuthId';
    }
    context.push(path);
  }

  /// 重置安全项-kyc比对
  static void goResetFaItemKycPage(
    BuildContext context, {
    required MSXFaBizType faBizType,
    required String faCheckId,
    required String faResultId,
    String? faResetAuthId,
    List<Map<String, dynamic>>? answerArr,
  }) {
    var path =
        '$resetFaItemKyc?faBizType=${faBizType.value}&faCheckId=$faCheckId&faResultId=$faResultId';
    if (faResetAuthId != null) {
      path += '&faResetAuthId=$faResetAuthId';
    }
    context.push(path, extra: answerArr);
  }

  /// 重置安全项-kyc比对
  static void goResetFaItemSuccessPage(BuildContext context,
      {required MSXFaBizType faBizType}) {
    var path = '$resetFaItemSuccess?faBizType=${faBizType.value}';
    context.push(path);
  }

  /// 手势解锁
  static void goGesturePasswordPage(BuildContext context,
      {required MSXGesturePasswordType type, bool isLoginForGuide = false}) {
    context.push('$gesturePassword?isLoginForGuide=$isLoginForGuide',
        extra: type);
  }

  /// 通行密钥管理
  static void goPasskeysManagerPage(BuildContext context,
      {required MSXSecurityFaStatus status}) {
    context.push(passkeysManager, extra: status);
  }

  /// 去创建密码页面
  static void pushToCreatePasswordPage(BuildContext context,
      {String pushType = '0',
      String? accessToken,
      String? clientIpCountryCode,
      String? setPwdId}) {
    context.push(
        '$createPasswordPage?pushType=$pushType&accessToken=${accessToken ?? ''}&clientIpCountryCode=${clientIpCountryCode ?? ''}&setPwdId=${setPwdId ?? ''}');
  }

  static final routersList = [
    GoRoute(
      path: faItemManagement,
      builder: (context, state) {
        final faType = MSXSecurityFaType.fromString(state.queryParams['faType']) ??
            MSXSecurityFaType.ga;
        MSXUserFaConfigs? configs;
        final extra = state.extra;
        if (extra is MSXUserFaConfigs) {
          configs = extra;
        }
        return MSXSecurityFaItemManagementPage(faType: faType, configs: configs);
      },
    ),
    GoRoute(
      path: faItemCheck,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.bindGa;
        final faCheckId = state.queryParams['faCheckId'];
        final list = jsonDecode(state.queryParams['authItems'] ?? '');
        var faAuthItems = <MSXFaAuthItem>[];
        if (list is List) {
          faAuthItems = list.map((e) => MSXFaAuthItem.fromJson(e)).toList();
        }
        final faResultId = state.queryParams['faResultId'];
        final isAnswer = state.queryParams['isAnswer'];
        final useLargeTitle = state.queryParams['useLargeTitle'];
        final googleSecret = state.queryParams['googleSecret'];
        return MSXSecurityFaItemCheckPage(
          faBizType: faBizType,
          faCheckId: faCheckId ?? '',
          faAuthItems: faAuthItems,
          faResultId: faResultId,
          isAnswer: isAnswer?.toIntOrNull(),
          useLargeTitle: useLargeTitle?.toIntOrNull(),
          googleSecret: googleSecret,
        );
      },
    ),
    GoRoute(
      path: faItemCheckReset,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.bindGa;
        final faCheckId = state.queryParams['faCheckId'];
        final list = jsonDecode(state.queryParams['authItems'] ?? '');
        var faAuthItems = <MSXFaAuthItem>[];
        if (list is List) {
          faAuthItems = list.map((e) => MSXFaAuthItem.fromJson(e)).toList();
        }
        final faResultId = state.queryParams['faResultId'];
        final isAnswer = state.queryParams['isAnswer'];
        final useLargeTitle = state.queryParams['useLargeTitle'];
        final googleSecret = state.queryParams['googleSecret'];
        return MSXSecurityFaItemCheckPageReset(
          faBizType: faBizType,
          faCheckId: faCheckId ?? '',
          faAuthItems: faAuthItems,
          faResultId: faResultId,
          isAnswer: isAnswer?.toIntOrNull(),
          useLargeTitle: useLargeTitle?.toIntOrNull(),
          googleSecret: googleSecret,
        );
      },
    ),
    GoRoute(
      path: googleAuthenticatorDownload,
      builder: (context, state) {
        final faResultId = state.queryParams['faResultId'];
        return MSXGoogleAuthenticatorDownloadPage(faResultId: faResultId);
      },
    ),
    GoRoute(
      path: googleAuthenticatorSecretKey,
      builder: (context, state) {
        final faResultId = state.queryParams['faResultId'];
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.bindGa;
        final isBind = state.queryParams['isBind'] == 'true';
        return MSXGoogleAuthenticatorBindAndChangePage(faResultId: faResultId ??'', isBind: isBind);
      },
    ),
    GoRoute(
      path: resetFaItemMain,
      builder: (context, state) {
        final faCheckId = state.queryParams['faCheckId'];
        return MSXResetFaItemMainPage(faCheckId: faCheckId);
      },
    ),
    GoRoute(
      path: resetFaItemConfirm,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.resetMobile;
        final faCheckId = state.queryParams['faCheckId'];
        return MSXResetFaItemConfirmPage(
          faBizType: faBizType,
          faCheckId: faCheckId,
        );
      },
    ),
    GoRoute(
      path: resetFaItemSet,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.resetMobile;
        final faCheckId = state.queryParams['faCheckId'] ?? '';
        final faResultId = state.queryParams['faResultId'] ?? '';
        final isAnswer = state.queryParams['isAnswer'];
        return MSXResetFaItemSetPage(
          faBizType: faBizType,
          faCheckId: faCheckId,
          faResultId: faResultId,
          isAnswer: isAnswer?.toIntOrNull(),
        );
      },
    ),
    GoRoute(
      path: resetFaItemAnswer,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.resetMobile;
        final faCheckId = state.queryParams['faCheckId'] ?? '';
        final faResultId = state.queryParams['faResultId'] ?? '';
        final faResetAuthId = state.queryParams['faResetAuthId'];
        return MSXResetFaItemAnswerPage(
          faBizType: faBizType,
          faCheckId: faCheckId,
          faResultId: faResultId,
          faResetAuthId: faResetAuthId,
        );
      },
    ),
    GoRoute(
      path: resetFaItemKyc,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.resetMobile;
        final faCheckId = state.queryParams['faCheckId'] ?? '';
        final faResultId = state.queryParams['faResultId'] ?? '';
        final faResetAuthId = state.queryParams['faResetAuthId'];

        List<Map<String, dynamic>>? answerArr;
        final extra = state.extra;
        if (extra is List<Map<String, dynamic>>) {
          answerArr = extra;
        }
        return MSXResetFaItemKycPage(
          faBizType: faBizType,
          faCheckId: faCheckId,
          faResultId: faResultId,
          faResetAuthId: faResetAuthId,
          answerArr: answerArr,
        );
      },
    ),
    GoRoute(
      path: resetFaItemSuccess,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.resetMobile;
        return MSXResetFaItemSuccessPage(faBizType: faBizType);
      },
    ),
    GoRoute(
      path: passkeysManager,
      builder: (context, state) {
        var status = MSXSecurityFaStatus.notConnected;
        final extra = state.extra;
        if (extra is MSXSecurityFaStatus) {
          status = extra;
        }
        return MSXPasskeysManagerPage(status: status);
      },
    ),
    GoRoute(
      path: gesturePassword,
      builder: (context, state) {
        var type = MSXGesturePasswordType.open;
        final extra = state.extra;
        if (extra is MSXGesturePasswordType) {
          type = extra;
        }
        bool isLoginForGuide = state.queryParams['isLoginForGuide'] == 'true';
        return MSXGesturePasswordPage(
            type: type, isLoginForGuide: isLoginForGuide);
      },
    ),
    GoRoute(
      path: fastWithdrawSettings,
      builder: (context, state) {
        return const MSXFastWithdrawSettingsPage();
      },
    ),
    GoRoute(
      path: createPasswordPage,
      builder: (context, state) {
        int pushType = state.queryParams['pushType']?.toIntOrNull() ?? 0;
        String? accessToken = state.queryParams['accessToken'];
        String? clientIpCountryCode = state.queryParams['clientIpCountryCode'];
        String? setPwdId = state.queryParams['setPwdId'];
        return MSXSecurityCreatePasswordPage(
            pushType: pushType,
            accessToken: accessToken,
            clientIpCountryCode: clientIpCountryCode,
            setPwdId: setPwdId);
      },
    ),
    GoRoute(
        path: linkAccount,
        builder: (context, state) {
          return const MSXLinkAccountPage();
        }),
    GoRoute(
      path: closeAccount,
      builder: (context, state) {
        return const MSXCloseAccountPage();
      },
    ),
  ];
}
