import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/scheduler.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/firebase/firebase_analytics.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_2fa/msx_security_authentication_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_params.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_open_tip_widget.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';

class MSXConnectAccountController extends GetxController {
  
  final MSXLoginRepository _loginRepository = MSXLoginRepository();
  
  // 响应式变量
  final RxBool _hasPassword = false.obs;
  final RxString _password = ''.obs;
  final RxBool _canSubmit = false.obs;
  
  // 绑定相关参数
  String? _email;
  String? _countryCode;
  MSXThirdAuthDTO? _thirdAuthDTO;
  bool _hasSetPwd = false;
  
  // 标记是否已经处理绑定完成，避免重复处理
  bool _isBindingCompleted = false;
  
  // 记录2FA验证开始时间，用于分析跳转时机
  DateTime? _faVerificationStartTime;

  // Getters
  bool get hasPassword => _hasPassword.value;
  bool get canSubmit => _canSubmit.value;

  @override
  void onInit() {
    super.onInit();
    // 监听密码变化
    _password.listen((password) {
      _hasPassword.value = password.isNotEmpty;
      _canSubmit.value = _hasSetPwd ? password.isNotEmpty : true;
    });
  }
  
  @override
  void onClose() {
    // 确保在控制器销毁时关闭 loading
    MSXLoading.dismiss();
    super.onClose();
  }
  
  /// 初始化绑定参数
  void initConnectParams({
    required String email,
    String? countryCode,
    MSXThirdAuthDTO? thirdAuthDTO,
    bool hasSetPwd = false,
  }) {
    _email = email;
    _countryCode = countryCode;
    _thirdAuthDTO = thirdAuthDTO;
    _hasSetPwd = hasSetPwd;
    
    // 如果没有设置密码，直接可以提交
    if (!_hasSetPwd) {
      _canSubmit.value = true;
    }
  }

  // 密码变化回调
  void onPasswordChanged(String password) {
    _password.value = password;
  }

  // 忘记密码回调
  void onForgetPassword(BuildContext context) {
    // 跳转到忘记密码页面
    MSXLoginRouters.startForgetPwdPage(context);
  }

  // 提交回调
  void onSubmit() {
    if (!canSubmit || _email == null) return;
    // 启动极验验证
    MSXGt4Utils().verify((puzzleValidateString) {
      // 如果极验验证失败（返回 null），直接返回
      if (puzzleValidateString == null) {
        return;
      }
      _performConnectAccount(puzzleValidateString);
    });
  }
  
  /// 执行绑定账户逻辑
  Future<void> _performConnectAccount(String? puzzleValidateString) async {
    try {
      if (_email == null) {
        return;
      }

      // 调用登录前置校验接口
      final faAuthItemsModel = await _loginRepository.loginByFaBeforeCheck(
        isSubAccountLogin: false,
        countryCode: _countryCode,
        userName: _email ?? '',
        loginPwd: _hasSetPwd ? _password.value : null,
        puzzleValidateString: puzzleValidateString,
        thirdAuthDTO: _thirdAuthDTO,
      );
      
      if (faAuthItemsModel == null) {
        return;
      }
      
      // 处理绑定结果
      try {
        if (faAuthItemsModel.faItems?.isNotEmpty == true) {
          // 需要进行 2FA 验证
          _handle2FAVerification(faAuthItemsModel, puzzleValidateString);
        } else if (faAuthItemsModel.faCheckId != null && faAuthItemsModel.faCheckId!.isNotEmpty) {
          // 直接完成绑定
          final faCheckId = faAuthItemsModel.faCheckId!;
          if (faCheckId.isNotEmpty) {
            _completeConnectAccount(faCheckId);
          } else {
          }
        } else {
        }
      } catch (e) {
      }
    } catch (e) {
    }
  }
  
  /// 处理 2FA 验证
  void _handle2FAVerification(dynamic faAuthItemsModel, String? puzzleValidateString) {
    try {
      final router = MSXSecurityAuthenticationRouters();
      
      // 使用全局的 navigatorKey 获取 context
      final globalContext = Global.navigatorKey.currentContext;
      
      if (globalContext == null) {
        return;
      }

      MSXLoginFaModel().setLoginFaModel(
        mCountry: _countryCode != null ? MSXCountry(code: _countryCode) : null,
        mLoginType: MSXLoginType.email, // 三方登录使用邮箱类型
        mLoginUser: _email,
      );

      router.flutterPushToAuth(
        globalContext,
        faBizType: MSXFaBizType.login,
        model: faAuthItemsModel,
        puzzleValidateString: puzzleValidateString,
        ifCloseLastPage: true, // 2FA 页面内部会调用 doFaResultFinish 执行登录逻辑
      ).then((faResultId) {
        _isBindingCompleted = true;
        _loginPop(globalContext);
      }).catchError((error) {
      });
    } catch (e) {
    }
  }
  
  /// 完成绑定账户
  Future<void> _completeConnectAccount(String faResultId) async {
    // 防止重复处理
    if (_isBindingCompleted) {
      return;
    }
    
    try {
      _isBindingCompleted = true;
      MSXLoading.show();
      final loginBy2FaModel = await _loginRepository.loginBy2Fa(
        faResultId: faResultId,
        isSubAccountLogin: false,
      );
      
      if (loginBy2FaModel?.accessToken != null) {
        // 设置用户信息
        MSXRequest().userInfo = MSXUserInfoModel(token: loginBy2FaModel?.accessToken);
        
        _getUserInfoFromApiAfterLogin(loginBy2FaModel);
      } else {
        _isBindingCompleted = false; // 重置标志，允许重试
        MSXLoading.dismiss();
      }
    } catch (e) {
      _isBindingCompleted = false; // 重置标志，允许重试
      MSXLoading.dismiss();
    }
  }
  
  /// 获取用户信息并执行登录成功后的所有操作
  void _getUserInfoFromApiAfterLogin(MSXLoginBy2FaModel? model) {
    final globalContext = Global.navigatorKey.currentContext;
    if (globalContext == null) {
      MSXLoading.dismiss();
      _isBindingCompleted = false;
      return;
    }
    
    MSXUserInfoManager().getUserInfoFromApi(token: model?.accessToken).then((value) {
      MSXLoading.dismiss();
      

      
      // 显示登录成功提示
      XCMToast.success(globalContext.l10n().user_login_toast_ok);
      
      // 设置杠杆对话框显示标志
      MSXWalletParams().showLeverDialog = true;

      // 三方登录使用邮箱作为用户名
      if (_email != null) {
        _loginRepository.setLoginUserCache(
          loginUserCache: MSXLoginUserCache(
            loginType: MSXLoginType.email, // 三方登录使用邮箱类型
            userName: _email,
            country: _countryCode != null ? MSXCountry(code: _countryCode) : null,
          ),
        );
      }
      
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
        _loginPop(globalContext);
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      _isBindingCompleted = false;
    });
  }
  
  /// 登录成功后的页面跳转
  void _loginPop(BuildContext context) {
    final globalContext = Global.navigatorKey.currentContext ?? context;

    if (Navigator.of(globalContext).canPop()) {
      Navigator.of(globalContext).pop();
    }
    
    // 延迟一下，确保绑定页面已经关闭
    Future.delayed(const Duration(milliseconds: 100), () {
      final currentContext = Global.navigatorKey.currentContext ?? globalContext;
      
      // 然后关闭登录页面并跳转到首页
      if (currentContext.canPoPLocation(MSXLoginRouters.registerGuidePage)) {
        currentContext.go(MSXRouterManifest.mainPage);
      } else {
        try {
          // 关闭所有登录相关的页面（参考正常登录流程）
          currentContext.popUntil(MSXLoginRouters.loginPage);
          currentContext.popHybrid();
          // 跳转到首页
          currentContext.go(MSXRouterManifest.mainPage);
        } catch (e) {
          currentContext.go(MSXRouterManifest.mainPage);
        }
      }
    });
  }

  // 关联账户
  Future<bool> connectAccount({
    required String email,
    String? password,
    String? countryCode,
  }) async {
    try {
      return await _loginRepository.connectAccount(
        email: email,
        password: password,
        countryCode: countryCode,
      );
    } catch (e) {
      return false;
    }
  }
}