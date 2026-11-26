import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_bind_and_change_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_verification_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_create_password_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_local_authentication/msx_gesture_password_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkeys_manager_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_answer_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_kyc_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_main_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_set_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_success_page.dart';
import 'package:msx/msx_user_center/msx_ui/msx_link_account_page.dart';
import 'package:msx/msx_widgets/msx_horizontal_safe_area.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_security_center/msx_close_account/msx_close_account_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_edit_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_manage_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_download_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_management_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fast_withdraw/msx_fast_withdraw_settings_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_confirm_page.dart';

class MSXSecurityCenterRouters {
  /// 验证项管理
  static const faItemManagement = '/fa-item-management';

  /// 2fa 安全验证
  static const faItemCheck = '/fa-item-check';

  /// 下载并安装 谷歌验证器
  static const googleAuthenticatorDownload = '/google-authenticator-download';

  /// 验证器密钥
  static const googleAuthenticatorSecretKey =
      '/google-authenticator-secret-key';
  static const googleAuthenticatorVerification =
      '/google-authenticator-verification';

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

  /// 防钓鱼码管理页
  static const antiPhishingManage = '/anti-phishing-manage';

  /// 防钓鱼码设置/修改页
  static const antiPhishingEdit = '/anti-phishing-edit';

  /// 跳转 下载并安装 谷歌验证器
  static void goGoogleAuthDownloadPage(BuildContext context,
      {String? faResultId}) {
    final path =
        '${MSXSecurityCenterRouters.googleAuthenticatorDownload}?faResultId=$faResultId';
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

  /// 谷歌验证器绑定/更换的验证码页面
  static void goGoogleAuthenticatorVerificationPage(BuildContext context,
      {required MSXFaBizType faBizType,
      required String faResultId,
      required String secretKey,
      bool isBind = false}) {
    context.push(
      googleAuthenticatorVerification,
      extra: MSXGoogleAuthenticatorVerificationArguments(
        faResultId: faResultId,
        isBind: isBind,
        faBizType: faBizType,
        secretKey: secretKey,
      ),
    );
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

  /// 防钓鱼码管理页（通过 extra 传递防钓鱼码，避免进入路由 URL）
  static void goAntiPhishingManagePage(
    BuildContext context, {
    String? initialCode,
    bool replace = false,
  }) {
    if (replace) {
      context.pushReplacement(antiPhishingManage, extra: initialCode);
    } else {
      context.push(antiPhishingManage, extra: initialCode);
    }
  }

  /// 防钓鱼码设置/修改页（通过 extra 传递校验凭证，避免敏感 ID 暴露于 URL）
  static Future<bool?> goAntiPhishingEditPage(
    BuildContext context, {
    required bool isUpdate,
    required String faCheckId,
    required String faResultId,
  }) {
    return context.push<bool>(
      antiPhishingEdit,
      extra: MSXAntiPhishingEditArgs(
        isUpdate: isUpdate,
        faCheckId: faCheckId,
        faResultId: faResultId,
      ),
    );
  }

  /// 去创建密码页面
  static void pushToCreatePasswordPage(BuildContext context,
      {String pushType = '0',
      String? accessToken,
      String? clientIpCountryCode,
      String? setPwdId,
      bool replace = false}) {
    // 注册验证码已经消费后替换该页面，返回时不能再次提交旧验证码。
    final location = Uri(path: createPasswordPage, queryParameters: {
      'pushType': pushType,
      'accessToken': accessToken ?? '',
      'clientIpCountryCode': clientIpCountryCode ?? '',
      'setPwdId': setPwdId ?? '',
    }).toString();
    if (replace) {
      context.pushReplacement(location);
    } else {
      context.push(location);
    }
  }

  // 各安全页在路由入口消费侧边 inset，嵌套 SafeArea 继续负责上下边距。
  // 这样旧表单读取的是安全区以内的实际可用宽度。
  static GoRoute _safeRoute({
    required String path,
    required Widget Function(BuildContext, GoRouterState) builder,
  }) {
    return GoRoute(
      path: path,
      builder: (context, state) => MSXHorizontalSafeArea(
        child: builder(context, state),
      ),
    );
  }

  static final routersList = [
    _safeRoute(
      path: faItemManagement,
      builder: (context, state) {
        final faType =
            MSXSecurityFaType.fromString(state.queryParams['faType']) ??
                MSXSecurityFaType.ga;
        MSXUserFaConfigs? configs;
        final extra = state.extra;
        if (extra is MSXUserFaConfigs) {
          configs = extra;
        }
        return MSXSecurityFaItemManagementPage(
            faType: faType, configs: configs);
      },
    ),
    _safeRoute(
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
    _safeRoute(
      path: googleAuthenticatorDownload,
      builder: (context, state) {
        final faResultId = state.queryParams['faResultId'];
        return MSXGoogleAuthenticatorDownloadPage(faResultId: faResultId);
      },
    ),
    _safeRoute(
      path: googleAuthenticatorSecretKey,
      builder: (context, state) {
        final faResultId = state.queryParams['faResultId'];
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.bindGa;
        final isBind = state.queryParams['isBind'] == 'true';
        return MSXGoogleAuthenticatorBindAndChangePage(
          faResultId: faResultId ?? '',
          isBind: isBind,
          faBizType: faBizType,
        );
      },
    ),
    _safeRoute(
      path: googleAuthenticatorVerification,
      builder: (context, state) {
        final arguments = state.extra;
        if (arguments is MSXGoogleAuthenticatorVerificationArguments) {
          return MSXGoogleAuthenticatorVerificationPage(arguments: arguments);
        }
        return const SizedBox.shrink();
      },
    ),
    _safeRoute(
      path: resetFaItemMain,
      builder: (context, state) {
        final faCheckId = state.queryParams['faCheckId'];
        return MSXResetFaItemMainPage(faCheckId: faCheckId);
      },
    ),
    _safeRoute(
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
    _safeRoute(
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
    _safeRoute(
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
    _safeRoute(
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
    _safeRoute(
      path: resetFaItemSuccess,
      builder: (context, state) {
        final faBizType =
            MSXFaBizType.fromString(state.queryParams['faBizType']) ??
                MSXFaBizType.resetMobile;
        return MSXResetFaItemSuccessPage(faBizType: faBizType);
      },
    ),
    _safeRoute(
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
    _safeRoute(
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
    _safeRoute(
      path: fastWithdrawSettings,
      builder: (context, state) {
        return const MSXFastWithdrawSettingsPage();
      },
    ),
    _safeRoute(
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
    _safeRoute(
        path: linkAccount,
        builder: (context, state) {
          return const MSXLinkAccountPage();
        }),
    _safeRoute(
      path: closeAccount,
      builder: (context, state) {
        return const MSXCloseAccountPage();
      },
    ),
    _safeRoute(
      path: antiPhishingManage,
      builder: (context, state) {
        final extra = state.extra;
        final initialCode = extra is String ? extra : null;
        return MSXAntiPhishingManagePage(initialCode: initialCode);
      },
    ),
    _safeRoute(
      path: antiPhishingEdit,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is MSXAntiPhishingEditArgs) {
          return MSXAntiPhishingEditPage(
            isUpdate: extra.isUpdate,
            faCheckId: extra.faCheckId,
            faResultId: extra.faResultId,
          );
        }
        final isUpdate = state.queryParams['isUpdate'] == 'true';
        final faCheckId = state.queryParams['faCheckId'] ?? '';
        final faResultId = state.queryParams['faResultId'] ?? '';
        return MSXAntiPhishingEditPage(
          isUpdate: isUpdate,
          faCheckId: faCheckId,
          faResultId: faResultId,
        );
      },
    ),
  ];
}

class MSXAntiPhishingEditArgs {
  const MSXAntiPhishingEditArgs({
    required this.isUpdate,
    required this.faCheckId,
    required this.faResultId,
  });

  final bool isUpdate;
  final String faCheckId;
  final String faResultId;
}
