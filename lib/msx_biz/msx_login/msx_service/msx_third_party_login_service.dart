import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_connect_account_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_manager/msx_third_login_manager.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_third_party_register_event.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/firebase/firebase_analytics.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_params.dart';
import 'package:msx/msx_Routers.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';

/// 三方登录服务
/// 提供 Apple 和 Google 登录的统一接口，供登录和注册页面使用
class MSXThirdPartyLoginService {
  static const String _logPrefix = '[MSXThirdPartyLoginService]';

  /// 处理 Apple 登录
  /// [context] 上下文
  /// [onSuccess] 登录成功回调
  /// [onError] 登录失败回调
  static Future<void> handleAppleLogin({
    required dynamic context,
    required VoidCallback onSuccess,
    required Function(String message) onError,
  }) async {
    try {
      // 调用 Apple 登录
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      if (credential.identityToken == null) {
        onError('Apple 登录失败：未获取到身份令牌');
        return;
      }
      
      // 创建 MSXThirdAuthDTO
      final thirdAuthDTO = MSXThirdAuthDTO(
        authType: MSXThirdLoginManager.authTypeApple,
        idToken: credential.identityToken,
      );
      
      final result = await MSXThirdLoginManager().handleAppleLoginResult(
        credential: credential,
        onError: (message) {
          MSXLoading.dismiss();
          onError(message);
        },
        onNavigateToRegister: () async {
          // 执行快速注册流程
          await _performQuickRegister(context, thirdAuthDTO, onSuccess, onError);
        },
        onNavigateToLogin: () async {
          // 执行登录流程
          await _performThirdPartyLogin(context, thirdAuthDTO, onSuccess, onError);
        },
        onNavigateToConnect: (connectThirdAuthDTO, hasSetPwd, thirdEmail) async {
          MSXLoading.dismiss();
          // 执行绑定流程
          await _performAccountBinding(context, connectThirdAuthDTO, hasSetPwd, thirdEmail, onSuccess, onError);
        },
      );

      if (result == null) {
        MSXLoading.dismiss();
        onError('处理登录结果失败');
        return;
      }

    } catch (e) {
      MSXLoading.dismiss();
      onError('Apple 登录失败');
    }
  }

  /// 处理 Google 登录
  /// [context] 上下文
  /// [onSuccess] 登录成功回调
  /// [onError] 登录失败回调
  static Future<void> handleGoogleLogin({
    required dynamic context,
    required VoidCallback onSuccess,
    required Function(String message) onError,
  }) async {
    // 暂时屏蔽 Google 登录：无法注册 Firebase，恢复时删除下面两行
    return;

    try {
      MSXLoading.show();
      
      // 执行 Google 登录
      final credential = await MSXThirdLoginManager().googleLogin();
      
      if (credential == null) {
        MSXLoading.dismiss();
        onError('Google 登录失败');
        return;
      }

      final GoogleSignInAuthentication auth = await credential.authentication;
      // 创建 MSXThirdAuthDTO
      final thirdAuthDTO = MSXThirdAuthDTO(
        authType: MSXThirdLoginManager.authTypeGoogle,
        idToken: auth.idToken,
      );
      
      final result = await MSXThirdLoginManager().handleGoogleLoginResult(
        credential: credential,
        onError: (message) {
          MSXLoading.dismiss();
          onError(message);
        },
        onNavigateToRegister: () async {
          // 执行快速注册流程
          await _performQuickRegister(context, thirdAuthDTO, onSuccess, onError);
        },
        onNavigateToLogin: () async {
          // 执行登录流程
          await _performThirdPartyLogin(context, thirdAuthDTO, onSuccess, onError);
        },
        onNavigateToConnect: (connectThirdAuthDTO, hasSetPwd, thirdEmail) async {
          MSXLoading.dismiss();
          // 执行绑定流程
          await _performAccountBinding(context, connectThirdAuthDTO, hasSetPwd, thirdEmail, onSuccess, onError);
        },
      );

      if (result == null) {
        MSXLoading.dismiss();
        onError('处理登录结果失败');
        return;
      }

    } catch (e) {
      MSXLoading.dismiss();
      onError('Google 登录失败');
    }
  }

  /// 执行快速注册（带阿里云人机验证）
  static Future<void> _performQuickRegister(
    dynamic context,
    MSXThirdAuthDTO thirdAuthDTO,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) async {
    try {
      final challenge = await MSXGt4Utils().verifyChallenge();
      if (challenge == null) {
        MSXLoading.dismiss();
        return;
      }
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(challenge.certificate);
      await _doQuickRegisterWithValidation(
        context,
        thirdAuthDTO,
        challenge.certificate,
        onSuccess,
        onError,
      );
    } catch (e) {
      MSXLoading.dismiss();
      onError('注册失败');
    }
  }

  /// 执行带验证的快速注册
  static Future<void> _doQuickRegisterWithValidation(
    dynamic context,
    MSXThirdAuthDTO thirdAuthDTO,
    String? puzzleValidateString,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) async {
    try {
      MSXLoading.show();
      
      // 调用注册接口
      final loginBy2FaModel = await MSXLoginRepository().reg(
        userName: thirdAuthDTO.idToken, // 使用 idToken 作为用户名
        mPuzzleValidateString: puzzleValidateString,
        thirdAuthDTO: thirdAuthDTO,
      );

      MSXLoading.dismiss();

      if (loginBy2FaModel?.accessToken != null) {
        // 设置用户信息到 MSXRequest，确保后续请求能使用正确的 token
        MSXRequest().userInfo = MSXUserInfoModel(token: loginBy2FaModel?.accessToken);
        
        // 注册成功，保存用户信息
        final userInfo = await MSXUserInfoManager().getUserInfoFromApi(
          token: loginBy2FaModel!.accessToken!,
        );
        
        if (userInfo != null) {

          eventBus.fire(MSXUserInfoUpdateEvent(accessToken: userInfo.token));
          eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
          MSXHostAppRepository()
              .hostAppInfoApi
              .sendNotification(MSXNativeEventNames.LOGIN, {
            'token': userInfo.token ?? '',
          });
          
          // 先通知注册引导页自动关闭
          eventBus.fire(const MSXThirdPartyRegisterSuccessEvent());

          // 注册成功，跳转到设置密码页面
          MSXSecurityCenterRouters.pushToCreatePasswordPage(
            context,
            pushType: '1',
            accessToken: userInfo.token,
            clientIpCountryCode: loginBy2FaModel.clientIpCountryCode,
            setPwdId: loginBy2FaModel.setPwdId,
          );
          onSuccess();
        } else {
          onError('注册失败');
        }
      } else {
        onError('注册失败');
      }
    } catch (e) {
      MSXLoading.dismiss();
      onError('注册失败');
    }
  }

  /// 执行三方登录（带阿里云人机验证）
  static Future<void> _performThirdPartyLogin(
    dynamic context,
    MSXThirdAuthDTO thirdAuthDTO,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) async {
    try {
      final challenge = await MSXGt4Utils().verifyChallenge();
      if (challenge == null) {
        MSXLoading.dismiss();
        return;
      }
      MSXCaptchaCertificateTracker.instance
          .consumeOnSubmit(challenge.certificate);
      await _doThirdPartyLoginWithValidation(
        context,
        thirdAuthDTO,
        challenge.certificate,
        onSuccess,
        onError,
      );
    } catch (e) {
      MSXLoading.dismiss();
      onError('登录失败');
    }
  }

  /// 执行带验证的三方登录
  static Future<void> _doThirdPartyLoginWithValidation(
    dynamic context,
    MSXThirdAuthDTO thirdAuthDTO,
    String? puzzleValidateString,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) async {
    try {
      MSXLoading.show();

      // 调用登录前置校验接口
      final faAuthItemsModel = await MSXLoginRepository().loginByFaBeforeCheck(
        isSubAccountLogin: false,
        thirdAuthDTO: thirdAuthDTO,
        puzzleValidateString: puzzleValidateString,
      );

      if (faAuthItemsModel == null) {
        MSXLoading.dismiss();
        onError('登录失败，请尝试注册新账户');
        return;
      }

      // 处理登录结果
      if (faAuthItemsModel.faAuthItems().isEmpty) {
        // 不需要 2FA 验证，直接获取登录结果
        _getFaResultForThirdParty(
          context,
          faCheckId: faAuthItemsModel.faCheckId ?? '',
          onSuccess: onSuccess,
          onError: onError,
        );
      } else {
        MSXLoading.dismiss();

        // 检查是否需要强制更换密码
        if (faAuthItemsModel.needForceUpdatePwd == 1) {
          //_showForceUpdatePasswordDialog(context, faAuthItemsModel, puzzleValidateString, onSuccess, onError);
        } else {
          // 需要进行 2FA 验证
          MSXSecurityAuthenticationRouters()
              .flutterPushToAuth(
                context,
                faBizType: MSXFaBizType.login,
                model: faAuthItemsModel,
                puzzleValidateString: puzzleValidateString,
                ifCloseLastPage: true,
              )
              .then((faResultId) {
            if (faResultId != null) {
              _loginBy2FaForThirdParty(context, faResultId, onSuccess, onError);
            }
          });
        }
      }
    } catch (e) {
      MSXLoading.dismiss();
      onError('登录失败');
    }
  }

  /// 显示强制更新密码对话框
  static void _showForceUpdatePasswordDialog(
    dynamic context,
    dynamic faAuthItemsModel,
    String? puzzleValidateString,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) {

  }

  /// 获取三方登录的 FA 结果
  static Future<void> _getFaResultForThirdParty(
    dynamic context,
    {required String faCheckId, required VoidCallback onSuccess, required Function(String message) onError}
  ) async {
    try {
      MSXLoading.show();
      
      final faResultId = await MSXSecurityCenterRepository().getFaResult(
        faBizType: MSXFaBizType.login.value,
        faCheckId: faCheckId,
      );

      MSXLoading.dismiss();

      if (faResultId != null) {
        // 调用 loginBy2Fa 完成登录
        await _loginBy2FaForThirdParty(context, faResultId, onSuccess, onError);
      } else {
        onError('登录失败');
      }
    } catch (e) {
      MSXLoading.dismiss();
      onError('登录失败');
    }
  }

  /// 通过 2FA 结果完成三方登录（参考正常登录流程）
  static Future<void> _loginBy2FaForThirdParty(
    dynamic context,
    String faResultId,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) async {
    try {
      MSXLoading.show();
      
      final loginBy2FaModel = await MSXLoginRepository().loginBy2Fa(
        faResultId: faResultId,
        isSubAccountLogin: false,
      );

      if (loginBy2FaModel?.accessToken != null) {
        // 设置用户信息
        MSXRequest().userInfo = MSXUserInfoModel(token: loginBy2FaModel?.accessToken);
        
        // 参考正常登录流程：获取用户信息并执行登录成功后的所有操作
        _getUserInfoFromApiAfterThirdPartyLogin(
          context,
          loginBy2FaModel,
          onSuccess,
          onError,
        );
      } else {
        MSXLoading.dismiss();
        onError('登录失败');
      }
    } catch (e) {
      MSXLoading.dismiss();
      onError('登录失败');
    }
  }
  
  /// 获取用户信息并执行登录成功后的所有操作（参考正常登录流程）
  static void _getUserInfoFromApiAfterThirdPartyLogin(
    BuildContext context,
    MSXLoginBy2FaModel? model,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) {
    MSXUserInfoManager().getUserInfoFromApi(token: model?.accessToken).then((value) {
      MSXLoading.dismiss();
      

      
      // 显示登录成功提示
      XCMToast.success(context.l10n().user_login_toast_ok);
      
      // 设置杠杆对话框显示标志
      MSXWalletParams().showLeverDialog = true;
      
      // 发送用户信息更新事件和登录状态事件
      eventBus.fire(MSXUserInfoUpdateEvent(accessToken: value?.token));
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      
      // 登录成功后，设置用户ID
      if (value?.userId != null) {
        FirebaseAnalyticsUtil.setUserId(value?.userId);
        FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Login_Success);
        
        // adjust loginsuccess
        MSXAdjustManager()
            .setAdjustEvent(MSXAdjustCode().loginSuccess, MSXAdEventType.Other);
      }
      
      // 通知原生登录成功
      MSXHostAppRepository()
          .hostAppInfoApi
          .sendNotification(MSXNativeEventNames.LOGIN, {
        'token': MSXUserInfoManager().getUserInfo()?.token ?? '',
      });
      
      // 延迟跳转，确保登录状态事件已经处理完成
      SchedulerBinding.instance.addPostFrameCallback((_) {
        // 三方登录不处理 iOS 平台特殊处理，直接跳转到首页
        _loginPopForThirdParty(context, onSuccess);
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      onError('登录失败，请重试');
    });
  }

  /// 登录成功后的页面跳转（参考正常登录流程）
  static void _loginPopForThirdParty(BuildContext context, VoidCallback onSuccess) {
    // 参考正常登录流程的 loginPop 方法
    // 直接跳转到首页，不回到登录页
    final globalContext = Global.navigatorKey.currentContext ?? context;
    
    // 直接跳转到首页，参考正常登录流程
    if (globalContext.canPoPLocation(MSXLoginRouters.registerGuidePage)) {
      globalContext.go(MSXRouterManifest.mainPage);
      onSuccess();
    } else {
      // 直接跳转到首页，不进行 popUntil（避免回到登录页）
      globalContext.go(MSXRouterManifest.mainPage);
      onSuccess();
    }
  }

  /// 执行账户绑定
  static Future<void> _performAccountBinding(
    dynamic context,
    MSXThirdAuthDTO thirdAuthDTO,
    bool hasSetPwd,
    String? thirdEmail,
    VoidCallback onSuccess,
    Function(String message) onError,
  ) async {
    try {
      Navigator.of(context).push(
        MSXPerformancePageRoute(
          builder: (context) => MSXConnectAccountPage(
            email: thirdEmail ?? '',
            thirdAuthDTO: thirdAuthDTO,
            hasSetPwd: hasSetPwd,
          ),
        ),
      );
    } catch (e) {
      MSXLoading.dismiss();
      onError('绑定失败');
    }
  }
}
