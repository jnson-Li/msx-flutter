import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_notifications/msx_utils/msx_notification_popular_activity_utils.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';

/// 公告先预取。页面进入时取一次快照，晚到的公告留给下一次进入。
class MSXFuturesTradeAnnouncements {
  MSXFuturesTradeAnnouncements({
    required this.scope,
    required this.load,
    required this.unread,
  });

  static final instance = MSXFuturesTradeAnnouncements(
    scope: () => [
      MSXLineSwitchManager().appHost,
      MSXAppInfoManager().getJCLang(),
      MSXUserInfoManager().getUserInfo()?.getUID(),
    ].join('|'),
    load: () =>
        MSXNotificationPopularActivityUtils().getPopularActivity(pushPage: 2),
    unread: (items) =>
        MSXNotificationPopularActivityUtils().unreadActivities(2, items),
  );

  final Object Function() scope;
  final Future<List<MSXNotificationPopularActivityModel>> Function() load;
  final List<MSXNotificationPopularActivityModel> Function(
    List<MSXNotificationPopularActivityModel>,
  ) unread;

  Object? _key;
  int _generation = 0;
  Future<void>? _pending;
  List<MSXNotificationPopularActivityModel> _items = const [];

  void _syncScope() {
    final key = scope();
    if (_key == key) return;
    _key = key;
    _generation++;
    _pending = null;
    _items = const [];
  }

  List<MSXNotificationPopularActivityModel> snapshot() {
    _syncScope();
    return _items.isEmpty ? [] : List.of(unread(_items));
  }

  Future<void> prefetch() {
    _syncScope();
    return _pending ??= _refresh(_key, _generation);
  }

  Future<void> _refresh(Object? key, int generation) async {
    try {
      final items = await Future.sync(load);
      if (_generation == generation && scope() == key) _items = items;
    } catch (error) {
      logger.w('Futures announcements refresh failed: ${error.runtimeType}');
    } finally {
      if (_generation == generation) _pending = null;
    }
  }
}
