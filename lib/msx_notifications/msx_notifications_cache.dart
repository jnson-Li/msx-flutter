import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';

/// 站内信首页与二级列表首屏内存 SWR 缓存，按用户隔离。
class MSXNotificationsCache {
  MSXNotificationsCache._();

  static String _cachedUserId = '';
  static List<MSXUserLetterGroupModel>? _groups;
  static final Map<String, List<MSXNotificationWidgetModel>> _firstPages = {};

  static void _ensureUser(String userId) {
    if (_cachedUserId != userId) {
      _cachedUserId = userId;
      _groups = null;
      _firstPages.clear();
    }
  }

  static List<MSXUserLetterGroupModel>? getGroups(String userId) {
    _ensureUser(userId);
    if (userId.isEmpty) return null;
    final groups = _groups;
    return groups == null ? null : List<MSXUserLetterGroupModel>.of(groups);
  }

  static void saveGroups(String userId, List<MSXUserLetterGroupModel> groups) {
    _ensureUser(userId);
    if (userId.isEmpty) return;
    _groups = List<MSXUserLetterGroupModel>.of(groups);
  }

  static List<MSXNotificationWidgetModel>? getFirstPage(
      String userId, String key) {
    _ensureUser(userId);
    if (userId.isEmpty) return null;
    final list = _firstPages[key];
    return list == null ? null : List<MSXNotificationWidgetModel>.of(list);
  }

  static void saveFirstPage(
      String userId, String key, List<MSXNotificationWidgetModel> list) {
    _ensureUser(userId);
    if (userId.isEmpty) return;
    _firstPages[key] = List<MSXNotificationWidgetModel>.of(list);
  }

  static void clear() {
    _cachedUserId = '';
    _groups = null;
    _firstPages.clear();
  }
}
