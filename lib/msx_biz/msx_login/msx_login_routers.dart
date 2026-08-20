import 'dart:io';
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
import 'package:msx/msx_biz/msx_login/msx_ui/msx_connect_account_page.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:go_router/go_router.dart';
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
  static void startForgetPwdPage(BuildContext context) {
    context.push(forgetPwdPage);
  }

  ///跳转到重置密码页面
  static void startSetPwdPage(BuildContext context, {String? faResultId}) {
    context.push('$setPwdPage?faResultId=$faResultId');
  }

  /// 跳转到注册页面
  static void startRegisterPage(BuildContext context) {
    context.push(registerPage);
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
          return const MSXLoginPage();
        }),
    GoRoute(
        path: forgetPwdPage,
        builder: (context, state) {
          return const MSXForgetPwdPage();
        }),
    GoRoute(
        path: setPwdPage,
        builder: (context, state) {
          String? faResultId = state.queryParams['faResultId'];
          return MSXSetPwdPage(faResultId: faResultId);
        }),
    GoRoute(
        path: registerPage,
        builder: (context, state) {
          return const MSXRegisterPage();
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
              accessToken: accessToken,
              clientIpCountryCode: clientIpCountryCode,
              setPwdId: setPwdId);
        }),
  ];
}
