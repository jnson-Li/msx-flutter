import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';

/// 控制器：MSXPayHomeController
class MSXHomeNavigationController extends GetxController {
  var haveUnReadNotify = 0.obs;
  final intercomUnreadConversationCount = 0.obs;
  var haveImUnread = 0.obs;
  final Rx<MSXHomeModeSelectionType> currentModeType =
      MSXHomeModeSelectionType.exchange.obs;
  final _notifRepository = MSXNotificationsRepository();

  onInit() {
    super.onInit();
    refreshImAndNotificationCountData();
  }

  Future<void> refreshImAndNotificationCountData() async {
    await _refreshUserLetter();
  }

  /// 站内信
  Future<void> _refreshUserLetter() async {
    if (!MSXUserInfoManager().isLogin()) return;
    // 后端暂未开启该功能接口，跳过刷新以避免报错
    if (!MSXNotificationsRepository.isUserLetterGroupEnabled) return;
    try {
      _notifRepository.getUserLetterGroup().then((value) {
        int unreadNum = 0;
        for (var element in (value ?? <MSXUserLetterGroupModel>[])) {
          unreadNum += element.unreadNum ?? 0;
        }
        haveUnReadNotify.value = unreadNum;
      }).onError((error, stackTrace) {
      });
    } catch (e) {
    }
  }

  @override
  void onClose() {
    super.onClose();
  }
}
