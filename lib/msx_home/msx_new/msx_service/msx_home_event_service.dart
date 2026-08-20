import 'package:msx/msx_common/msx_events/msx_rx_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_web3_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:get/get.dart';
import 'dart:async';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_ad_service.dart';

/// 首页事件监听服务 - 统一管理登录态和事件
class MSXHomeEventService extends GetxService {
  /// 事件订阅列表
  final List<StreamSubscription> _subscriptions = [];
  
  /// 用户登录服务
  late final MSXUserInfoManager _userInfoManager;
  
  /// 用户登录状态
  final RxBool isUserLoggedIn = false.obs;
  
  /// Web3切换状态
  final RxBool isWeb3Mode = false.obs;

  @override
  void onInit() {
    super.onInit();
    _initServices();
    _initEventBus();
    _setupEventListeners();
    _checkInitialLoginStatus();
  }

  /// 初始化服务
  void _initServices() {
    try {
      _userInfoManager = MSXUserInfoManager();
      logger.d('MSXHomeEventService: 服务初始化成功');
    } catch (e) {
      logger.e('MSXHomeEventService: 服务初始化失败: $e');
    }
  }

  /// 初始化事件总线
  void _initEventBus() {
    try {
      // 使用全局的事件总线实例，而不是创建新的
      // 全局的 eventBus 已经在 flutter_event_bus.dart 中定义
      logger.d('MSXHomeEventService: 事件总线初始化成功');
    } catch (e) {
      logger.e('MSXHomeEventService: 事件总线初始化失败: $e');
    }
  }

  /// 设置事件监听器
  void _setupEventListeners() {
    try {
      // 监听用户登录状态变化
      _subscriptions.add(
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
          _handleLoginStatusChange(event.isLogin);
          if (event.isLogin) {
            Future.delayed(const Duration(milliseconds: 500)).then((_) {
              Get.find<MSXHomeAdService>().loadHomeAdList().then((_) {
                Get.find<MSXHomeAdService>().showHomeAd();
              });
            });
          }
          logger.d('MSXHomeEventService: 收到登录状态事件: ${event.isLogin ? "登录" : "登出"}');
        })
      );

      // 监听Web3模式切换
      _subscriptions.add(
        eventBus.on<MSXWeb3SwitchEvent>().listen((event) {
          isWeb3Mode.value = event.fromWeb3;
          logger.d('MSXHomeEventService: Web3模式切换: ${event.fromWeb3}');
        })
      );

      // 监听用户信息更新事件
      _subscriptions.add(
        eventBus.on<MSXUserInfoUpdateEvent>().listen((event) {
          _onUserInfoUpdated(event);
          logger.d('MSXHomeEventService: 用户信息更新');
        })
      );

      logger.d('MSXHomeEventService: 事件监听器设置成功');
    } catch (e) {
      logger.e('MSXHomeEventService: 事件监听器设置失败: $e');
    }
  }

  /// 检查初始登录状态
  void _checkInitialLoginStatus() {
    try {
      final isLoggedIn = _userInfoManager.isLogin();
      isUserLoggedIn.value = isLoggedIn;
      if (isLoggedIn) {
        Get.find<MSXHomeAdService>().loadHomeAdList().then((_) {
          Get.find<MSXHomeAdService>().showHomeAd();
        });
      }
      logger.d('MSXHomeEventService: 初始登录状态检查: $isLoggedIn');
    } catch (e) {
      logger.e('MSXHomeEventService: 初始登录状态检查失败: $e');
      isUserLoggedIn.value = false;
    }
  }

  /// 处理登录状态变化
  void _handleLoginStatusChange(bool isLoggedIn) {
    try {
      final previousStatus = isUserLoggedIn.value;
      isUserLoggedIn.value = isLoggedIn;
      // 通知所有监听者登录状态已变化
      Get.find<MSXHomeCardController>().onLoginStatusChanged(isLoggedIn);

    } catch (e) {
      logger.e('MSXHomeEventService: 处理登录状态变化失败: $e');
    }
  }

  /// 手动检查登录状态
  Future<bool> checkLoginStatus() async {
    try {
      final isLoggedIn = _userInfoManager.isLogin();
      final previousStatus = isUserLoggedIn.value;
      
      if (isLoggedIn != previousStatus) {
        _handleLoginStatusChange(isLoggedIn);
      }
      
      logger.d('MSXHomeEventService: 手动检查登录状态: $isLoggedIn');
      return isLoggedIn;
    } catch (e) {
      logger.e('MSXHomeEventService: 手动检查登录状态失败: $e');
      return false;
    }
  }

  /// 用户信息更新处理
  void _onUserInfoUpdated(MSXUserInfoUpdateEvent event) {
    try {
      // 如果用户信息更新，可能需要重新检查登录状态
      checkLoginStatus();
      logger.d('MSXHomeEventService: 处理用户信息更新');
    } catch (e) {
      logger.e('MSXHomeEventService: 用户信息更新处理失败: $e');
    }
  }

  /// 发送事件
  void sendEvent<T>(T event) {
    try {
      eventBus.fire(event);
      logger.d('MSXHomeEventService: 事件发送成功: $event');
    } catch (e) {
      logger.e('MSXHomeEventService: 事件发送失败: $e');
    }
  }

  /// 监听特定类型事件
  StreamSubscription<T> listenEvent<T>(void Function(T event) onEvent) {
    final subscription = eventBus.on<T>().listen(onEvent);
    _subscriptions.add(subscription);
    return subscription;
  }

  /// 检查用户登录状态
  bool get isLoggedIn => isUserLoggedIn.value;

  /// 检查是否为Web3模式
  bool get isWeb3Enabled => isWeb3Mode.value;

  /// 获取登录状态的可观察对象
  RxBool get loginStatus => isUserLoggedIn;

  @override
  void onClose() {
    // 取消所有事件订阅
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    super.onClose();
  }
}
