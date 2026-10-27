import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_forget_pwd_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_guide_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_local_auth_set_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_input_vcode_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_set_pwd_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_to_set_country.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_welcome_join_page.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

///登录路由
class MSXLoginRouters {
  //注册引导页面
  static const registerGuidePage = "/account/register/guide";

  //登录页面
  static const loginPage = "/account/login";

  //忘记密码页面
  static const forgetPwdPage = "/account/forget_pwd";

  //设置新密码页面
  static const setPwdPage = "/account/set_pwd";

  //注册页面
  static const registerPage = "/account/register";

  //注册输入验证码页面
  static const registerInputVCodePage = "/account/register_input_vcode";

  //本地认证设置页面，包括指纹，面容
  static const localAuthSetPage = "/account/local_auth_set";

  // 设置国家页面
  static const setCountryPage = "/account/set_country";

  // 注册成功欢迎页面
  static const welcomeJoinPage = "/account/welcome_join";

  ///只打开一次登录页面的标识位
  static bool hasInLoginPage = false;

  /// 跳转到登录页面
  static void startLoginPage(BuildContext context) {
    if (!hasInLoginPage) {
      hasInLoginPage = true;
      context.push(loginPage);
    }
  }

  /// 跳转并替换原有页面到登录页面
  static void startReplaceLoginPage(BuildContext context) {
    if (!hasInLoginPage) {
      hasInLoginPage = true;
      context.pushReplacement(loginPage);
    }
  }

  ///跳转到忘记密码页面
  static void startForgetPwdPage(BuildContext context, {String? email}) {
    context.push(forgetPwdPage, extra: email);
  }

  ///跳转到重置密码页面
  static void startSetPwdPage(BuildContext context, {String? faResultId, String? email}) {
    context.push(Uri(path: setPwdPage, queryParameters: {'faResultId': faResultId ?? ''}).toString(), extra: email);
  }

  /// 更换登录邮箱或重置成功恢复：优先退回到已有的登录第一步页面，保留底层历史路由栈，避免销毁前置路由导致返回失效。
  static void restartEmailLogin(
    BuildContext context, {
    String email = '',
    bool passwordStep = false,
  }) {
    // 销毁旧认证栈与 2FA 凭据，防止残留未消费状态
    MSXLoginFaModel().clear();
    final resume = MSXLoginResume(email: email, passwordStep: passwordStep);
    // 优先退回栈中已有的登录页并通知状态重置，保留最底层的首页/前置路由历史
    if (context.canPoPLocation(loginPage)) {
      eventBus.fire(resume);
      context.popUntil(loginPage);
    } else {
      context.pushReplacement(loginPage, extra: resume);
    }
  }

  /// 跳转到注册页面
  static void startRegisterPage(BuildContext context) {
    context.push(registerPage);
  }

  /// 更换注册邮箱：优先退回到已有的注册第一步页面，保留底层历史路由栈，避免销毁前置路由导致返回失效。
  static void restartEmailRegistration(BuildContext context) {
    MSXLoginFaModel().clear();
    if (context.canPoPLocation(registerPage)) {
      context.popUntil(registerPage);
    } else if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.pushReplacement(registerPage);
    }
  }

  /// 跳转并替换原有页面到注册页面
  static void startReplaceRegisterPage(BuildContext context) {
    context.pushReplacement(registerPage);
  }

  /// 跳转注册成功欢迎页面
  static void pushToWelcomeJoinPage(BuildContext context,
      {String? accessToken, String? clientIpCountryCode, String? setPwdId}) {
    context.push(
        '$welcomeJoinPage?accessToken=${accessToken ?? ''}&clientIpCountryCode=${clientIpCountryCode ?? ''}&setPwdId=${setPwdId ?? ''}');
  }

  ///跳转到注册流程输入验证码页面
  static void startRegisterInputVCodePage(
    BuildContext context, {
    String? countryCode,
    String? registerName,
    required MSXLoginType registerType,
    String? puzzleValidateString,
    String? countryId,
    String? loginPwd,
    String? recommendCode,
  }) {
    String mCountryCode = countryCode ?? '';
    String mRegisterName = registerName ?? '';
    String mPuzzleValidateString = puzzleValidateString ?? '';
    String mCountryId = countryId ?? '';
    String mLoginPwd = Uri.encodeComponent(loginPwd ?? '');
    String mRecommendCode = recommendCode ?? '';
    context.push(
        '$registerInputVCodePage?countryCode=$mCountryCode&registerName=$mRegisterName&registerType=${registerType.value}&puzzleValidateString=$mPuzzleValidateString&countryId=$mCountryId&loginPwd=$mLoginPwd&recommendCode=$mRecommendCode');
  }

  ///跳转到本地认证设置页面，包括指纹，面容
  static void startLocalAuthSetPage(BuildContext context, {int? authType}) {
    // if(!Platform.isAndroid) {
    context.push('$localAuthSetPage?authType=$authType');
    // }
  }

  ///跳转到设置国家页面
  static void startSetCountryPage(BuildContext context) {
    context.push(setCountryPage);
  }

  static final routersList = [
    GoRoute(
        path: loginPage,
        builder: (context, state) {
          return MSXLoginPage(key: ValueKey(state.extra),
              resume: state.extra is MSXLoginResume ? state.extra as MSXLoginResume : null);
        }),
    GoRoute(
        path: forgetPwdPage,
        builder: (context, state) {
          return MSXForgetPwdPage(initialEmail: state.extra is String ? state.extra as String : '');
        }),
    GoRoute(
        path: setPwdPage,
        builder: (context, state) {
          String? faResultId = state.queryParams['faResultId'];
          return MSXSetPwdPage(faResultId: faResultId, resetEmail: state.extra is String ? state.extra as String : null);
        }),
    GoRoute(
        path: registerPage,
        builder: (context, state) {
          return MSXRegisterPage(key: ValueKey(state.extra));
        }),
    GoRoute(
        path: registerInputVCodePage,
        builder: (context, state) {
          String? countryCode = state.queryParams['countryCode'];
          String? registerName = state.queryParams['registerName'];
          String? puzzleValidateString =
              state.queryParams['puzzleValidateString'];
          MSXLoginType? registerType = MSXLoginType.fromString(
              state.queryParams['registerType'] ?? MSXLoginType.email.value);
          String? countryId = state.queryParams['countryId'];
          String? loginPwd;
          try {
            loginPwd = Uri.decodeComponent(state.queryParams['loginPwd'] ?? '');
          } catch (e) {
            loginPwd = state.queryParams['loginPwd'] ?? '';
          }
          String? recommendCode = state.queryParams['recommendCode'];
          return MSXRegisterInputVCodePage(
            registerName: registerName,
            registerType: registerType,
            countryCode: countryCode,
            puzzleValidateString: puzzleValidateString,
            countryId: countryId,
            loginPwd: loginPwd,
            recommendCode: recommendCode,
          );
        }),
    GoRoute(
        path: localAuthSetPage,
        builder: (context, state) {
          int? authType = state.queryParams['authType']?.toIntOrNull();
          return MSXLocalAuthSetPage(
            authType: authType,
          );
        }),
    GoRoute(
        path: setCountryPage,
        builder: (context, state) {
          return const MSXToSetCountryPage();
        }),
    GoRoute(
        path: registerGuidePage,
        redirect: (context, state) => '/',
        builder: (context, state) {
          return const MSXRegisterGuidePagePage();
        }),
    GoRoute(
        path: welcomeJoinPage,
        builder: (context, state) {
          String? accessToken = state.queryParams['accessToken'];
          String? clientIpCountryCode =
              state.queryParams['clientIpCountryCode'];
          String? setPwdId = state.queryParams['setPwdId'];
          return MSXWelcomeJoinPage(
              registrationComplete: state.extra == true,
              accessToken: accessToken,
              clientIpCountryCode: clientIpCountryCode,
              setPwdId: setPwdId);
        }),
  ];
}

/// 仅在内存路由中传递登录恢复意图；密码和验证码不进入路由参数。
class MSXLoginResume {
  const MSXLoginResume({required this.email, this.passwordStep = false});
  final String email;
  final bool passwordStep;
}
