import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:get/get.dart';

/// News 卡片数据服务
class MSXHomeBannerController extends GetxController {
  final _homeRepository = MSXHomeRepository();

  final currentIndex = 0.obs;

  /// News 数据列表
  final RxList<MSXHomeCardNewsModel> newsList = <MSXHomeCardNewsModel>[].obs;

  List<MSXHomeBannerModel> _oldListData = [];

  /// 是否正在加载
  final RxBool isLoading = false.obs;

  /// 最后更新时间
  DateTime? _lastUpdateTime;

  /// 缓存时间（5分钟）
  static const Duration _cacheDuration = Duration(minutes: 5);

  @override
  void onInit() {
    super.onInit();
  }

  /// 加载 News 数据
  Future<void> loadNewsData({bool forceRefresh = false}) async {
    isLoading.value = true;
    try {
      // 获取最新活动数据 (actType: 0)
      final bannerList = await _homeRepository.getBannerList(
        type: 2, // app 平台
        actType: 0, // 最新活动
      );
      MSXHomeEventsTracker.trackHomeLoadTime(
        bannerLoadTime: DateTime.now().millisecondsSinceEpoch,
      );
      if (bannerList != null && bannerList.isNotEmpty) {
        _oldListData = bannerList;
        try {
          final newsModels = bannerList.map((banner) => MSXHomeCardNewsModel.fromBanner(banner)).toList();
          newsList.assignAll(newsModels);
          _lastUpdateTime = DateTime.now();
        } catch (e) {
        }
      } else {
      }
    } catch (e) {
    } finally {
      isLoading.value = false;
      update();
    }
  }

  Future<void> refreshNewsData() async {
    if (!MSXUserInfoManager().isLogin()) return;
    try {
      // 获取最新活动数据 (actType: 0)
      List<MSXHomeBannerModel>? bannerList = await _homeRepository.getBannerList(
        type: 2, // app 平台
        actType: 0, // 最新活动
      );
      if (bannerList != null && bannerList.isNotEmpty) {
        if (isBannerListEqual(_oldListData, bannerList)) return;
        try {
          final newsModels = bannerList.map((banner) => MSXHomeCardNewsModel.fromBanner(banner)).toList();
          newsList.assignAll(newsModels);
          _lastUpdateTime = DateTime.now();
          update();
          _oldListData = bannerList;
        } catch (e) {}
      }
    } catch (e) {}
  }

  bool isBannerListEqual(
    List<MSXHomeBannerModel>? oldList,
    List<MSXHomeBannerModel>? newList,
  ) {
    const listEq = ListEquality();
    return listEq.equals(oldList ?? [], newList ?? []);
  }

  /// 获取指定索引的 News 数据
  MSXHomeCardNewsModel? getNewsByIndex(int index) {
    if (index >= 0 && index < newsList.length) {
      return newsList[index];
    }
    return null;
  }

  /// 处理 News 点击事件
  void handleNewsTap(int index, BuildContext context) {
    final isLogin = MSXUserInfoManager().isLogin();
    final news = getNewsByIndex(index);
    if (news?.link?.trim().isEmpty ?? true) {
      return;
    }

    // 广告横幅点击埋点
    _trackBannerClick(news, index);

    if (news != null) {
      if (news.isNeedLogin == 1 && !isLogin) {
        pushToLogin();
      } else {
        pushTo(context, uri: news.link);
      }
    }
  }

  /// 广告横幅点击埋点
  void _trackBannerClick(MSXHomeCardNewsModel? news, int index) {
    MSXHomeEventsTracker.trackEventsBannerClick(
      bannerName: news?.subTitle ?? '',
    );
  }
}
