import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_controller.dart';
import 'package:get/get.dart';

/// 通知卡片控制器
class MSXNotificationCardController extends GetxController {
  final MSXNotificationsRepository _notificationsRepository =
      MSXNotificationsRepository();

  /// 未读站内信数量
  int unreadNum = 0;

  /// IM未读消息数量
  int imUnreadNum = 0;

  /// 通知数据
  final RxList<dynamic> notifications = <dynamic>[].obs;

  /// 是否正在加载通知
  final RxBool isLoadingNotifications = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadNotifications();
  }

  /// 加载通知数据
  Future<void> _loadNotifications() async {
    isLoadingNotifications.value = true;
    try {
      // 这里可以添加获取通知列表的逻辑
    } catch (e) {
    } finally {
      isLoadingNotifications.value = false;
    }
  }

  /// 处理IM未读消息数量更新
  void handleImUnreadNum(int newImUnreadNum) {
    imUnreadNum = newImUnreadNum;
    _syncUnreadCountsToNavigation();
  }

  /// 更新导航控制器的未读状态
  void _syncUnreadCountsToNavigation() {
    try {
      final homeNavController = Get.find<MSXHomeNavigationController>();
      homeNavController.haveImUnread.value = imUnreadNum;
      homeNavController.haveUnReadNotify.value = unreadNum;
    } catch (e) {
    }
  }

  /// 获取通知数据
  Map<String, dynamic> getNotificationData() {
    return {
      'unreadNum': unreadNum,
      'imUnreadNum': imUnreadNum,
      'notifications': notifications,
      'isLoading': isLoadingNotifications.value,
    };
  }

  /// 清理通知数据（用户登出时调用）
  void clearNotifications() {
    try {
      // 重置所有通知相关数据
      unreadNum = 0;
      imUnreadNum = 0;
      notifications.clear();
      isLoadingNotifications.value = false;

      // 更新导航控制器
      _syncUnreadCountsToNavigation();

    } catch (e) {
    }
  }

  @override
  void onClose() {
    super.onClose();
    // 清理资源
  }
}
