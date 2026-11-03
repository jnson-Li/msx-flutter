import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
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
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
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

  // 登录防重标识内部存储与存活登录页实例集合，避免 pushReplacement 期间旧实例延迟销毁清空新实例状态
  static bool _hasInLoginPage = false;
  static final Set<Object> _activeLoginPages = <Object>{};

  // 属于未登录认证主干流程的路由集合：栈内包含任一路由时，不应再响应 401 重复压入空白登录页
  static const Set<String> _authFlowRoutePaths = <String>{
    loginPage,
    registerPage,
    registerInputVCodePage,
    forgetPwdPage,
    setPwdPage,
    localAuthSetPage,
    welcomeJoinPage,
  };

  // 属于登录/找回密码认证链路的 2FA 业务类型集合：区分于已登录态下的提现或安全中心改绑 2FA
  static final Set<String> _authFlow2FaBizTypes = <String>{
    MSXFaBizType.login.value,
    MSXFaBizType.oldUserChangePassword.value,
    MSXFaBizType.forgetPassword.value,
  };

  ///只打开一次登录页面的标识位
  static bool get hasInLoginPage => _hasInLoginPage;

  // 统一同步路由层与网络层的登录页防重标识；显式复位为 false 时同步清理残留实例引用
  static set hasInLoginPage(bool value) {
    _hasInLoginPage = value;
    MSXDioWrapper.hasInLoginPage = value;
    if (!value) {
      _activeLoginPages.clear();
    }
  }

  /// 登录页实例挂载时登记存活引用并收敛防重标识，覆盖路由重定向或直接入栈场景
  static void onLoginPageCreated(Object pageIdentity) {
    _activeLoginPages.add(pageIdentity);
    _hasInLoginPage = true;
    MSXDioWrapper.hasInLoginPage = true;
  }

  /// 登录页实例销毁时移除引用：仅当该实例处于追踪中且栈内已无其他存活登录页时才复位防重标识
  static void onLoginPageDisposed(Object pageIdentity) {
    final wasTracked = _activeLoginPages.remove(pageIdentity);
    if (wasTracked && _activeLoginPages.isEmpty) {
      _hasInLoginPage = false;
      MSXDioWrapper.hasInLoginPage = false;
    }
  }

  /// 引导页等辅助入口销毁时，若当前无存活登录页则复位防重标识
  static void clearLoginPageFlagIfInactive() {
    if (_activeLoginPages.isEmpty) {
      _hasInLoginPage = false;
      MSXDioWrapper.hasInLoginPage = false;
    }
  }

  /// 检查指定路由路径是否已存在于当前 GoRouter 路由栈中
  static bool isRouteInStack(String path, [BuildContext? context]) {
    final targetContext = context ?? Global.navigatorKey.currentContext;
    if (targetContext == null) return false;
    try {
      final matches =
          GoRouter.of(targetContext).routerDelegate.currentConfiguration.matches;
      for (final match in matches) {
        final route = match.route;
        if ((route is GoRoute && route.path == path) || match.subloc == path) {
          return true;
        }
      }
    } catch (_) {
      // 上下文尚未挂载 GoRouter 时降级返回 false，交由标识位兜底判断
    }
    return false;
  }

  /// 判断当前是否已处于登录/注册/找回密码/登录 2FA 认证流中，防止 401 异步回调在认证中途重复压入新登录页
  static bool isAuthFlowActive([BuildContext? context]) {
    if (_activeLoginPages.isNotEmpty || _hasInLoginPage) {
      return true;
    }
    final targetContext = context ?? Global.navigatorKey.currentContext;
    if (targetContext == null) return false;
    try {
      final config =
          GoRouter.of(targetContext).routerDelegate.currentConfiguration;
      for (final match in config.matches) {
        final route = match.route;
        final path = route is GoRoute ? route.path : match.subloc;
        if (_authFlowRoutePaths.contains(path) ||
            _authFlowRoutePaths.contains(match.subloc)) {
          return true;
        }
        if (path ==
                MSXSecurityAuthenticationRouters.securityAuthenticationPath ||
            path ==
                MSXSecurityAuthenticationRouters
                    .securityAuthenticationCodePath ||
            match.subloc ==
                MSXSecurityAuthenticationRouters.securityAuthenticationPath ||
            match.subloc ==
                MSXSecurityAuthenticationRouters
                    .securityAuthenticationCodePath) {
          final faBizType = config.uri.queryParameters['faBizType'];
          if (faBizType != null && _authFlow2FaBizTypes.contains(faBizType)) {
            return true;
          }
        }
      }
    } catch (_) {
      // 上下文尚未挂载 GoRouter 时忽略路由栈异常，以内存标识位为准
    }
    return false;
  }

  /// 跳转到登录页面
  static void startLoginPage(BuildContext context) {
    if (!isAuthFlowActive(context)) {
      hasInLoginPage = true;
      context.push(loginPage);
    }
  }

  /// 跳转并替换原有页面到登录页面
  static void startReplaceLoginPage(BuildContext context) {
    // 从注册页等入口切回登录页时，即使前一个登录页退场动画尚未结束，只要当前路由栈中已无登录页即允许替换进入
    if (!hasInLoginPage || !isRouteInStack(loginPage, context)) {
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
    hasInLoginPage = true;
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
    String mRegisterName = Uri.encodeQueryComponent(registerName ?? '');
    String mPuzzleValidateString =
        Uri.encodeQueryComponent(puzzleValidateString ?? '');
    String mCountryId = countryId ?? '';
    String mLoginPwd = Uri.encodeComponent(loginPwd ?? '');
    String mRecommendCode = Uri.encodeQueryComponent(recommendCode ?? '');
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
          String? rawPuzzle = state.queryParams['puzzleValidateString'];
          String? puzzleValidateString =
              (rawPuzzle == null || rawPuzzle.isEmpty || rawPuzzle == 'null')
                  ? null
                  : rawPuzzle;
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
