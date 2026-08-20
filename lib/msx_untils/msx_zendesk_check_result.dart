import 'dart:async';
import 'dart:io';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:zendesk_messaging/zendesk_messaging.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// Zendesk 做了次优化以及ios 传空token,
class MSXZendeskInitializer {
  static const _maxAttempts = 10;
  static const _retryInterval = Duration(seconds: 1);
  static bool hadZendeskInit = false;

  static bool? _lastLoginStatus;

  static Future<void> initializeWithRetry({
    VoidCallback? onSuccess,
    Function(Exception)? onError,
  }) async {
    MSXLoading.show();

    try {
      if (!hadZendeskInit) {
        await _initializeZendeskWithRetry();
      }

      await _handleLoginAndShowMessaging();

      onSuccess?.call();
    } catch (e) {
      final exception = e is Exception ? e : Exception('初始化失败: $e');
      onError?.call(exception);
    } finally {
      MSXLoading.dismiss();
    }
  }

  /// 带重试的Zendesk初始化
  static Future<void> _initializeZendeskWithRetry() async {
    for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
      try {
        // 检查是否已初始化
        if (await ZendeskMessaging.isInitialized()) {
          hadZendeskInit = true;
          return;
        }

        // 执行初始化
        await ZendeskMessaging.initialize(
          androidChannelKey: MSXZendeskHelper.androidZendeskChannelKey,
          iosChannelKey: MSXZendeskHelper.iosZendeskChannelKey,
        );

        // 验证初始化是否成功
        if (await ZendeskMessaging.isInitialized()) {
          hadZendeskInit = true;
          return;
        }

        // 初始化失败，等待重试
        if (attempt < _maxAttempts) {
          await Future.delayed(_retryInterval);
        }
      } catch (e) {
        if (attempt == _maxAttempts) {
          throw Exception('Zendesk init error : $e');
        }
        await Future.delayed(_retryInterval);
      }
    }

    throw Exception('Zendesk init error');
  }

  /// 处理登录和显示消息界面
  static Future<void> _handleLoginAndShowMessaging() async {
    final currentLoginStatus = MSXUserInfoManager().isLogin();
    final hasStatusChanged = _hasLoginStatusChanged(currentLoginStatus);

    if (hasStatusChanged) {
      //清掉了就没有原聊天记录了，除非用ZendeskMessaging里面的field记录
      //这里根据需求看是不是要去掉吧，根据登录态和非登录态
      // ZendeskMessaging.logoutUser();
    }

    // 根据不同平台处理登录
    if (Platform.isIOS) {
      await _loginWithToken("");
    } else if (Platform.isAndroid) {
      final isAppLoggedIn = MSXUserInfoManager().isLogin();
      //用户是否登录
      if (isAppLoggedIn) {
        //登录过并且没登录过zendesk的时候，拿一次token
        if (MSXZendeskHelper.zendeskToken.isEmpty) {
          await MSXHomeRepository().getZendeskData();
        }
      } else {
        // ZendeskMessaging.logoutUser();
        MSXZendeskHelper.zendeskToken = "";
      }

      await _handleAndroidLogin();
    }

    // 更新上次登录状态
    _lastLoginStatus = currentLoginStatus;
    // 显示消息界面
    ZendeskMessaging.show();
  }

  // /// 处理iOS平台登录(这里以后会有新方法，应该和android一样)
  //
  //
  // /// 处理Android平台登录这个方法先不要了
  static Future<void> _handleAndroidLogin() async {
    final isLoggedInZendesk = await ZendeskMessaging.isLoggedIn();
    if (!isLoggedInZendesk && MSXZendeskHelper.zendeskToken.isNotEmpty) {
      await _loginWithToken(MSXZendeskHelper.zendeskToken);
    }
  }

  /// 使用token登录Zendesk
  static Future<void> _loginWithToken(String token) async {
    try {
      await ZendeskMessaging.loginUserCallbacks(
          jwt: token, onSuccess: (id, externalId) {
      }, onFailure: () {
      });
    } catch (e) {}
  }


  static bool _hasLoginStatusChanged(bool currentStatus) {
    // 如果是第一次调用，认为状态发生了变化（需要初始化）
    if (_lastLoginStatus == null) {
      return true;
    }
    return _lastLoginStatus != currentStatus;
  }

}