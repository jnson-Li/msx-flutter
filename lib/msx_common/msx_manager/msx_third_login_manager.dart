import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// 三方登录管理器
class MSXThirdLoginManager {
  static MSXThirdLoginManager? _instance;

  // 统一日志前缀
  static const String _logPrefix = '[ThirdLogin]';
  
  // 认证类型常量
  static const String authTypeApple = 'APPLE';
  static const String authTypeGoogle = 'GOOGLE';

  factory MSXThirdLoginManager() {
    return _instance ??= MSXThirdLoginManager._();
  }

  MSXThirdLoginManager._();

  Future<GoogleSignInAccount?> googleLogin() async {
    return MSXGoogleLoginManager().signInWithGoogle();
  }

  /// 处理第三方登录结果，判断走注册、登录还是绑定流程
  /// 支持 Apple 和 Google 登录
  /// 
  /// 逻辑说明：
  /// 1. 账户存在且已绑定 → 走登录流程
  /// 2. 账户存在但未绑定 → 走绑定流程  
  /// 3. 账户不存在但已绑定（被其他账户绑定）→ 走登录流程
  /// 4. 账户不存在且未绑定 → 走注册流程
  Future<MSXThirdLoginResult?> handleThirdPartyLoginResult({
    required String? idToken, // 第三方登录的 ID Token
    required String authType, // 'APPLE' 或 'GOOGLE'
    required Function(String message) onError,
    required Function() onNavigateToRegister,
    required Function() onNavigateToLogin,
    required Function(MSXThirdAuthDTO thirdAuthDTO, bool hasSetPwd, String? thirdEmail) onNavigateToConnect,
  }) async {
    try {
      // 创建 MSXThirdAuthDTO
      final thirdAuthDTO = MSXThirdAuthDTO(
        authType: authType,
        idToken: idToken,
      );

      // 调用检查接口
      final loginRepository = MSXLoginRepository();
      final checkResult = await loginRepository.checkThirdAccount(
        thirdAuthDTO: thirdAuthDTO,
      );

      if (checkResult == null) {
        return MSXThirdLoginResult(
          type: MSXThirdLoginType.login,
          thirdAuthDTO: thirdAuthDTO,
          checkResult: null,
        );
      }

      if (checkResult.hasExists) {
        if (checkResult.hasBind) {
          // 账户存在且已绑定，走登录流程
          onNavigateToLogin();
          return MSXThirdLoginResult(
            type: MSXThirdLoginType.login,
            thirdAuthDTO: thirdAuthDTO,
            checkResult: checkResult,
          );
        } else {
          // 账户存在但未绑定，走绑定流程
          onNavigateToConnect(thirdAuthDTO, checkResult.hasSetPwd, checkResult.thirdEmail);
          return MSXThirdLoginResult(
            type: MSXThirdLoginType.connect,
            thirdAuthDTO: thirdAuthDTO,
            checkResult: checkResult,
          );
        }
      } else {
        // 账户不存在的情况
        if (checkResult.hasBind) {
          // 账号不存在但已绑定（被其他账户绑定），走登录流程
          onNavigateToLogin();
          return MSXThirdLoginResult(
            type: MSXThirdLoginType.login,
            thirdAuthDTO: thirdAuthDTO,
            checkResult: checkResult,
          );
        } else {
          // 账号不存在且未绑定，走注册流程
          onNavigateToRegister();
          return MSXThirdLoginResult(
            type: MSXThirdLoginType.register,
            thirdAuthDTO: thirdAuthDTO,
            checkResult: checkResult,
          );
        }
      }
    } catch (e) {
      // 如果是网络错误或服务器错误，提供更友好的错误信息
      String errorMessage = '处理登录结果失败';

      onError(errorMessage);
      return null;
    }
  }

  /// 处理 Apple 登录结果（便捷方法）
  Future<MSXThirdLoginResult?> handleAppleLoginResult({
    required AuthorizationCredentialAppleID credential,
    required Function(String message) onError,
    required Function() onNavigateToRegister,
    required Function() onNavigateToLogin,
    required Function(MSXThirdAuthDTO thirdAuthDTO, bool hasSetPwd, String? thirdEmail) onNavigateToConnect,
  }) async {
    return handleThirdPartyLoginResult(
      idToken: credential.identityToken,
      authType: authTypeApple,
      onError: onError,
      onNavigateToRegister: onNavigateToRegister,
      onNavigateToLogin: onNavigateToLogin,
      onNavigateToConnect: onNavigateToConnect,
    );
  }

  /// 处理 Google 登录结果（便捷方法）
  Future<MSXThirdLoginResult?> handleGoogleLoginResult({
    required GoogleSignInAccount credential,
    required Function(String message) onError,
    required Function() onNavigateToRegister,
    required Function() onNavigateToLogin,
    required Function(MSXThirdAuthDTO thirdAuthDTO, bool hasSetPwd, String? thirdEmail) onNavigateToConnect,
  }) async {
    // 获取 Google 认证信息
    final GoogleSignInAuthentication auth = await credential.authentication;
    
    return handleThirdPartyLoginResult(
      idToken: auth.idToken,
      authType: authTypeGoogle,
      onError: onError,
      onNavigateToRegister: onNavigateToRegister,
      onNavigateToLogin: onNavigateToLogin,
      onNavigateToConnect: onNavigateToConnect,
    );
  }

  /// 释放资源
  void dispose() {
    MSXGoogleLoginManager().dispose();
  }

  Future<void> signOutAll() async {
    await MSXGoogleLoginManager().signOutGoogle();
  }
}

///  google 登录
class MSXGoogleLoginManager {
  static MSXGoogleLoginManager? _instance;

  // 统一日志前缀
  static const String _logPrefix = '[GoogleLogin]';

  factory MSXGoogleLoginManager() {
    return _instance ??= MSXGoogleLoginManager._();
  }

  MSXGoogleLoginManager._();

  // GoogleSignIn 实例
  GoogleSignIn? _googleSignIn;

  // 当前Google用户状态
  GoogleSignInAccount? _currentUser;
  bool _isAuthorized = false;
  String _errorMessage = '';

  /// 初始化 Google Sign In
  Future<void> initGoogleSignIn({
    String? hostedDomain,
  }) async {
    try {
      // iOS 不写死 clientId，从 GoogleService-Info.plist 自动读取，便于切换 Firebase 项目时只换配置文件
      _googleSignIn = GoogleSignIn(
          scopes: ['email', 'profile'],
          hostedDomain: hostedDomain,
          clientId: null);

    } catch (error) {
      _errorMessage = error.toString();
    }
  }

  /// Google 登录
  Future<GoogleSignInAccount?> signInWithGoogle() async {
    try {
      // 如果还没有初始化，先初始化
      if (_googleSignIn == null) {
        await initGoogleSignIn();
      }

      // 执行登录
      _currentUser = await _googleSignIn?.signIn();

      if (_currentUser != null) {
        final auth = await _currentUser!.authentication;
        _isAuthorized = auth.idToken != null;
      }

      return _currentUser;
    } catch (error) {
      _errorMessage = error.toString();
      XCMToast.error(_errorMessage);
      rethrow;
    }
  }

  /// 获取 Google 认证信息
  Future<GoogleSignInAuthentication?> getGoogleAuth() async {
    try {
      if (_currentUser != null) {
        return await _currentUser!.authentication;
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  /// Google 静默登录
  Future<GoogleSignInAccount?> signInSilentlyWithGoogle() async {
    try {
      if (_googleSignIn == null) {
        await initGoogleSignIn();
      }

      _currentUser = await _googleSignIn?.signInSilently();

      if (_currentUser != null) {
        final auth = await _currentUser!.authentication;
        _isAuthorized = auth.idToken != null;
      }

      return _currentUser;
    } catch (error) {
      return null;
    }
  }

  /// Google 登出
  Future<void> signOutGoogle() async {
    try {
      await _googleSignIn?.signOut();
      _currentUser = null;
      _isAuthorized = false;
    } catch (error) {
      rethrow;
    }
  }

  /// 断开 Google 连接
  Future<void> disconnectGoogle() async {
    try {
      await _googleSignIn?.disconnect();
      _currentUser = null;
      _isAuthorized = false;
    } catch (error) {
      rethrow;
    }
  }

  /// 检查 Google 登录状态
  bool get isGoogleSignedIn => _currentUser != null;

  /// 检查是否已授权
  bool get isGoogleAuthorized => _isAuthorized;

  /// 获取当前 Google 用户
  GoogleSignInAccount? get currentGoogleUser => _currentUser;

  /// 获取当前 Google 用户信息
  Future<Map<String, dynamic>?> getCurrentGoogleUserInfo() async {
    try {
      if (_currentUser != null) {
        final auth = await _currentUser!.authentication;
        return {
          'id': _currentUser?.id,
          'email': _currentUser?.email,
          'displayName': _currentUser?.displayName,
          'photoUrl': _currentUser?.photoUrl,
          'idToken': auth.idToken,
          'accessToken': auth.accessToken,
          'serverAuthCode': _currentUser!.serverAuthCode,
        };
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  /// 获取错误信息
  String get errorMessage => _errorMessage;

  /// 清除错误信息
  void clearError() {
    _errorMessage = '';
  }

  /// 释放资源
  void dispose() {
    _currentUser = null;
    _isAuthorized = false;
    _errorMessage = '';
  }
}