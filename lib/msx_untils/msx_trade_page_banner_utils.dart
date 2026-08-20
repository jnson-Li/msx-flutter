import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXTradePageBannerUtils {
  final String spotTradeBannerListKey = 'spotTradeBannerListKey';
  final String futureTradeBannerListKey = 'futureTradeBannerListKey';

  /// 获取热门活动 [pushPage] 页面 [1:现货; 2:合约]
  Future<List<MSXHomeBannerModel>?> getBannerList(int page) async {
    String key;
    if (page == 1) {
      key = spotTradeBannerListKey;
    } else {
      key = futureTradeBannerListKey;
    }
    List<MSXHomeBannerModel> originList = await MSXHomeRepository()
        .getBannerList(actType: 2, coordinate: page == 1 ? 4 : 3) ?? [];

    var savedReadList = MSXMMKVUtil.getStringList(key) ?? [];

    var availableList = <MSXHomeBannerModel>[];
    for (var activity in originList) {
      var id = activity.bannerId;
      if (!savedReadList.contains(id)) {
        availableList.add(activity);
      }
    }
    return availableList;
  }

  Future<void> closeAllBanner(
      int page, List<MSXHomeBannerModel> list) async {
    String key;
    if (page == 1) {
      key = spotTradeBannerListKey;
    } else {
      key = futureTradeBannerListKey;
    }

    var savedReadList = MSXMMKVUtil.getStringList(key) ?? [];
    for (var activity in list) {
      var id = activity.bannerId;
      savedReadList.add('$id');
    }
    MSXMMKVUtil.setStringList(key, savedReadList);
  }

  Future<void> closeBanner(
      int page, MSXHomeBannerModel banner) async {
    String key;
    if (page == 1) {
      key = spotTradeBannerListKey;
    } else {
      key = futureTradeBannerListKey;
    }

    var savedReadList = MSXMMKVUtil.getStringList(key) ?? [];
    savedReadList.add('${banner.bannerId}');
    MSXMMKVUtil.setStringList(key, savedReadList);
  }
}
