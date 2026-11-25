import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


class MSXNotificationPopularActivityUtils {
  final String kSpotReadListKey = 'SpotReadPopularActivityIdsV2';
  final String kFuturesReadListKey = 'FuturesReadPopularActivityIdsV2';

  /// 获取热门活动 [pushPage] 推送页面 [1:现货; 2:合约]
  Future<List<MSXNotificationPopularActivityModel>> getPopularActivity(
      {required int pushPage}) async {
    String key;
    if (pushPage == 1) {
      key = kSpotReadListKey;
    } else {
      key = kFuturesReadListKey;
    }
    final value =
        await MSXNotificationsRepository().getLetterNoticeList(pushPage: pushPage);
    final modelList = value
            ?.map(
              (e) => MSXNotificationPopularActivityModel.fromLetter(e),
            )
            .toList() ??
        [];
    var originList =
        modelList.sortedBy((element) => element.time ?? 0).toList();


    var savedReadList = MSXMMKVUtil.getStringList(key) ?? [];
    var availableList = <MSXNotificationPopularActivityModel>[];
    for (var activity in originList) {
      var id = activity.id.toString();
      if (!savedReadList.contains(id)) {
        availableList.add(activity);
      }
    }
    return availableList;
  }

  Future<void> closeAllLetterNotice(
      int pushPage, List<MSXNotificationPopularActivityModel> list) async {
    String key;
    if (pushPage == 1) {
      key = kSpotReadListKey;
    } else {
      key = kFuturesReadListKey;
    }


    var savedReadList = MSXMMKVUtil.getStringList(key) ?? [];
    for (var activity in list) {
      var id = activity.id.toString();
      savedReadList.add('$id');
    }
    MSXMMKVUtil.setStringList(key, savedReadList);
  }

  Future<void> closeLetterNotice(
      int pushPage, MSXNotificationPopularActivityModel announce) async {
    String key;
    if (pushPage == 1) {
      key = kSpotReadListKey;
    } else {
      key = kFuturesReadListKey;
    }


    var savedReadList = MSXMMKVUtil.getStringList(key) ?? [];
    savedReadList.add(announce.id ?? '');
    MSXMMKVUtil.setStringList(key, savedReadList);
  }
}
