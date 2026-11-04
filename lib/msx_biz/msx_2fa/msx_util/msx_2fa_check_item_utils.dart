import 'package:msx/msx_local_auth/msx_local_auth_manger.dart';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_temp_manage.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_2fa/msx_security_authentication_repository.dart';
import 'package:msx/msx_apis/firebase/firebase_analytics.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_params.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_open_tip_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_asset_2fa_result.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';

const String loginDoPwd = 'login_do_pwd';

const String uaUserPath = '/ex/user';

/// 获取可验证的安全验证项
String get _getFaCheckItem => '$uaUserPath/user/fa/getFaCheckItem';

/// 进入2fa验证时，需要调用这个接口获取该业务的验证项
/// 获取各个业务的2fa验证项
Future<MSXFaAuthItemsModel?> getFaCheckItem(
    {required String faBizType,
    String? faCheckId,
    String? userName,
    String? puzzleValidateString,
    String? countryCode}) async {
  var parameters = {
    'faBizType': faBizType,
    'faCheckId': faCheckId,
    'userName': userName,
    'puzzleValidateString': puzzleValidateString,
    'countryCode': countryCode
  };
  parameters.removeWhere((key, value) => value == null);
  final result = await MSXRequest()
      .get(path: _getFaCheckItem, queryParameters: parameters);
  return result != null ? MSXFaAuthItemsModel.fromMap(result) : null;
}

///进行2fa验证
void getFaResultV2Utils(MSXFaBizType faBizType, String faCheckId,
    BuildContext context, bool? ifCloseLastPage) {
  MSXSecurityCenterRepository()
      .getFaResultV2(faBizType: faBizType.value, faCheckId: faCheckId)
      .then((value) {
    if (ifCloseLastPage == true) {
      doFaResultFinish(value, faBizType, context);
    } else {
      context.popHybrid(value);
    }
  });
}

///通行密钥结束
void getPassKeyResult(MSXFaBizType faBizType, String faResultId,
    BuildContext context, bool? ifCloseLastPage) {
  if (ifCloseLastPage == true) {
    doFaResultFinish(faResultId, faBizType, context, isPasskeyLogin: true);
  } else {
    context.popHybrid(faResultId);
  }
}

///2fa验证通过结束后需要处理各个业务的逻辑
void doFaResultFinish(
    String? faResultId, MSXFaBizType faBizType, BuildContext context,
    {bool isPasskeyLogin = false}) {
  switch (faBizType) {
    case MSXFaBizType.login:
      login(context, faResultId: faResultId, isPasskeyLogin: isPasskeyLogin);
      break;
    case MSXFaBizType.withdraw:
      MSXWalletsWithdrawTempManage().withdrawCurrency(faResultId, context);
      break;
    case MSXFaBizType.safetyWalletAsset:
      eventBus
          .fire(MSXSafetyAsset2faResult(success: true, faResId: faResultId));
      break;
    default:
      break;
  }
}

///登录逻辑
void login(BuildContext context,
    {String? faResultId, bool isPasskeyLogin = false}) {
  MSXLoading.show();
  MSXLoginRepository()
      .loginBy2Fa(
          isSubAccountLogin: MSXLoginFaModel().isSubAccountLogin(),
          faResultId: faResultId)
      .then((value) {
    _getUserInfoFromApi(context, model: value, isPasskeyLogin: isPasskeyLogin);
  }).onError((error, stackTrace) {
    MSXLoading.dismiss();
  });
}

void _getUserInfoFromApi(BuildContext context,
    {MSXLoginBy2FaModel? model, bool isPasskeyLogin = false}) {
  MSXRequest().userInfo = MSXUserInfoModel(token: model?.accessToken);
  MSXUserInfoManager()
      .getUserInfoFromApi(token: model?.accessToken)
      .then((value) {
    MSXLoading.dismiss();

    XCMToast.success(context.l10n().user_login_toast_ok);
    MSXWalletParams().showLeverDialog = true;
    //记住登录的用户账号，下次进登录页面自动填充
    MSXLoginRepository().setLoginUserCache(
        loginUserCache: MSXLoginUserCache(
            loginType: MSXLoginFaModel().loginType,
            userName: MSXLoginFaModel().loginUser,
            country: MSXLoginFaModel().isMobile()
                ? MSXLoginFaModel().country
                : null));
    eventBus.fire(MSXUserInfoUpdateEvent(accessToken: value?.token));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));

    // 登录成功后，设置用户ID
    if (value?.userId != null) {
      FirebaseAnalyticsUtil.setUserId(value?.userId);
      FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Login_Success);

      //adjust loginsuccess
      MSXAdjustManager()
          .setAdjustEvent(MSXAdjustCode().loginSuccess, MSXAdEventType.Other);
    }
    MSXLoginFaModel().clear();
    MSXHostAppRepository()
        .hostAppInfoApi
        .sendNotification(MSXNativeEventNames.LOGIN, {
      'token': MSXUserInfoManager().getUserInfo()?.token ?? '',
    });
    // 若本次正是通过通行密钥（生物识别）登录，已在登录阶段完成生物凭证验证，不重复弹出本地认证引导，直接关闭登录页面
    if (isPasskeyLogin) {
      loginPop(context);
    } else if (Platform.isIOS) {
      // 获取通行秘钥的状态
      _getFaEnableStatus(context,
          clientIpCountryCode: model?.clientIpCountryCode);
    } else {
      loginPop(context);
    }
  }).onError((error, stackTrace) {
    MSXLoading.dismiss();
  });
}

void _getFaEnableStatus(BuildContext context, {String? clientIpCountryCode}) {
  MSXSecurityAuthenticationRepository().getFaEnableStatus().then((value) {
    bool userPassKey = value
            ?.firstWhere(
                (element) => element.type == MSXValidateItemType.passKey)
            .enable ??
        false;
    passkeysEnable().then((passkeysValue) {
      if (passkeysValue &&
          !userPassKey &&
          (MSXUserInfoManager().getUserInfo()?.isMasterAccount() ?? true) &&
          !(Platform.isAndroid && clientIpCountryCode?.toUpperCase() == 'CN')) {
        //1.通行密钥服务可用；2.用户没有设置通行密钥；3.用户是主账户 4.除去用户使用安卓App 且 登录/注册 IP为中国大陆
        //则跳转到引导用户设置通行密钥的页面
        loginPop(context);
        showPasskeysOpenTipWidget(context).then((value) {
          // 设置指纹图形引导页面
          // gestureOrLocalAuthSetPage();
        });
      } else {
        // 设置指纹图形引导页面
        gestureOrLocalAuthSetPage(context);
      }
    });
  }).onError((error, stackTrace) {
    loginPop(context);
  });
}

//ios:设置面容或者指纹；
//android：设置指纹或者设置图形密码
void gestureOrLocalAuthSetPage(BuildContext context) {
  // 若用户已开启本地生物识别认证，无需再弹出设置引导页，直接完成登录
  final localAuthKey = Platform.isAndroid
      ? MSXMmkvKeyConstants.kAndroidLocalAuthOpenKey
      : MSXMmkvKeyConstants.kIOSLocalAuthOpenKey;
  final alreadyEnabled =
      MSXMMKVUtil.getBool(localAuthKey, defaultValue: false) ?? false;
  if (alreadyEnabled) {
    loginPop(context);
    return;
  }

  final value = MSXLoginRepository().getPromptForLocalAuth();
  if (!value) {
    MSXHostAppRepository().hostAppInfoApi.getLocalAuthType().then((value) {
      final targetContext = Global.navigatorKey.currentContext ?? context;
      if (Platform.isIOS) {
        // 1:指纹 2:面容；若设备未录入或不支持生物识别（value 不是 1 或 2），直接退出登录流程
        if (value == 1 || value == 2) {
          MSXLoginRouters.startLocalAuthSetPage(targetContext, authType: value);
        } else {
          loginPop(targetContext);
        }
      } else if (Platform.isAndroid) {
        //todo 这里可能需要换这种方式获取

        //1.指纹，null:图形
        if (value != null) {
          MSXLoginRouters.startLocalAuthSetPage(targetContext, authType: value);
        } else {
          //图形设置
          MSXSecurityCenterRouters.goGesturePasswordPage(targetContext,
              type: MSXGesturePasswordType.open, isLoginForGuide: true);
        }
      } else {
        loginPop(targetContext);
      }
    }).onError((error, stackTrace) {
      loginPop(context);
    });
  } else {
    loginPop(context);
  }
}

/// 最近一次 loginPop 清掉登录/注册页后，栈顶页面的路由 path（即“登录发起页”）。
String? _lastLoginPopLandingPath;

/// 当前路由栈顶页面的 path；取不到时返回 null。
String? _currentTopRoutePath(BuildContext context) {
  final matches =
      GoRouter.of(context).routerDelegate.currentConfiguration.matches;
  if (matches.isEmpty) return null;
  final route = matches.last.route;
  return route is GoRoute ? route.path : null;
}

/// 是否应跳过重复的 loginPop。
///
/// 登录成功后 loginPop 会被调用多次（登录页监听登录事件一次，登录流程自身再一次）。
/// 第一次已把登录页退栈并回到登录发起页（如 H5 WebView）；若第二次发现栈里已没有
/// 登录/注册页、且栈顶仍是那个发起页，说明它是重复调用，再 pop 会把发起页一并关掉。
/// 栈顶是别的页面（如本地认证设置页）时属于正常的收尾 pop，不能跳过。
bool shouldSkipDuplicateLoginPop({
  required String? lastLandingPath,
  required String? currentTopPath,
}) {
  return lastLandingPath != null && lastLandingPath == currentTopPath;
}

/// 登录成功后安全清理登录/注册相关历史路由，返回主界面或上级页面
void loginPop(BuildContext context) {
  // 登录成功时，标记当前生命周期已展示过解锁，避免回到主页时又弹面容解锁
  MSXLocalAuthManager().hasShow = true;
  MSXLoginRouters.hasInLoginPage = false;
  final targetContext = Global.navigatorKey.currentContext ?? context;
  if (targetContext.canPoPLocation(MSXLoginRouters.registerGuidePage)) {
    targetContext.go(MSXRouterManifest.mainPage);
  } else if (targetContext.canPoPLocation(MSXLoginRouters.loginPage)) {
    targetContext.popUntil(MSXLoginRouters.loginPage);
    final freshContext = Global.navigatorKey.currentContext ?? targetContext;
    if (freshContext.canPop()) {
      freshContext.pop();
    } else if (Navigator.of(freshContext).canPop()) {
      Navigator.of(freshContext).pop();
    } else {
      freshContext.go(MSXRouterManifest.mainPage);
    }
    _recordLoginPopLanding();
  } else if (targetContext.canPoPLocation(MSXLoginRouters.registerPage)) {
    targetContext.popUntil(MSXLoginRouters.registerPage);
    final freshContext = Global.navigatorKey.currentContext ?? targetContext;
    if (freshContext.canPop()) {
      freshContext.pop();
    } else if (Navigator.of(freshContext).canPop()) {
      Navigator.of(freshContext).pop();
    } else {
      freshContext.go(MSXRouterManifest.mainPage);
    }
    _recordLoginPopLanding();
  } else if (shouldSkipDuplicateLoginPop(
    lastLandingPath: _lastLoginPopLandingPath,
    currentTopPath: _currentTopRoutePath(targetContext),
  )) {
    // 重复调用：登录页已退栈，栈顶是登录发起页，不再 pop。
    _lastLoginPopLandingPath = null;
  } else if (targetContext.canPop()) {
    targetContext.pop();
  } else if (Navigator.of(targetContext).canPop()) {
    Navigator.of(targetContext).pop();
  } else {
    targetContext.go(MSXRouterManifest.mainPage);
  }
}

/// 记录登录页退栈后的栈顶页面，供后续重复的 loginPop 识别。
void _recordLoginPopLanding() {
  final ctx = Global.navigatorKey.currentContext;
  _lastLoginPopLandingPath = ctx == null ? null : _currentTopRoutePath(ctx);
}
