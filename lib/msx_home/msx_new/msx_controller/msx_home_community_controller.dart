import 'dart:async';

import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_community_model.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_community_service.dart';

class MSXHomeCommunityController extends GetxController with GetSingleTickerProviderStateMixin {
  MSXHomeCommunityController({
    required this.discoverMaxToShow,
    required this.announcementMaxToShow,
    MSXHomeCommunityService? service,
  }) : _service = service ?? MSXHomeCommunityService();

  final int discoverMaxToShow;
  final int announcementMaxToShow;
  final MSXHomeCommunityService _service;

  late final TabController tabController;
  final RxInt selectedTab = 0.obs;
  final RxBool isInitialized = false.obs;

  final RxList<MSXCommunityModel> discover = <MSXCommunityModel>[].obs;
  final RxList<MSXHomeArticleModel> announcements = <MSXHomeArticleModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool showAnnouncementModule = false.obs;

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 1, vsync: this);
    tabController.addListener(() {
      if (tabController.indexIsChanging) {
        selectedTab.value = tabController.index;
      }
    });
    isInitialized.value = true;

    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        refreshAll();
      } else {
        clearAnnouncements();
      }
    });

    // 监听语言切换事件
    eventBus.on<MSXLanChangeNotify>().listen((event) {
      if (MSXUserInfoManager().isLogin()) {
        _load();
      }
    });

    if (MSXUserInfoManager().isLogin()) {
      _load();
    } else {
      clearAnnouncements();
    }
  }

  void clearAnnouncements() {
    announcements.clear();
    showAnnouncementModule.value = false;
    isLoading.value = false;
  }

  Future<void> _load() async {
    if (!MSXUserInfoManager().isLogin()) {
      clearAnnouncements();
      return;
    }

    isLoading.value = true;

    final cachedDiscover = _service.getCachedDiscover();
    if (cachedDiscover != null) {
      _setIfChanged(discover, cachedDiscover.take(discoverMaxToShow).toList());
    }

    unawaited(_loadDiscover());
    await _loadAnnouncements();
    isLoading.value = false;
  }

  Future<void> refreshAll() async {
    if (!MSXUserInfoManager().isLogin()) {
      clearAnnouncements();
      return;
    }

    isLoading.value = true;

    unawaited(_loadDiscover(forceRefresh: true));
    await _loadAnnouncements(forceRefresh: true);
    isLoading.value = false;
  }

  Future<void> _loadDiscover({bool forceRefresh = true}) async {
    try {
      final list = await _service
          .fetchDiscover(limit: discoverMaxToShow, forceRefresh: forceRefresh)
          .timeout(const Duration(seconds: 15));
      _setIfChanged(discover, list);
    } catch (e, s) {
      logger.e('MSXHomeCommunityController._loadDiscover error: $e\n$s');
    }
  }

  Future<void> _loadAnnouncements({bool forceRefresh = true}) async {
    if (!MSXUserInfoManager().isLogin()) {
      clearAnnouncements();
      return;
    }

    try {
      final list = forceRefresh
          ? await _service
              .fetchAnnouncements(limit: announcementMaxToShow, forceRefresh: true)
              .timeout(const Duration(seconds: 15))
          : await _service.fetchAnnouncements(limit: announcementMaxToShow);
      _setIfChanged(announcements, list);
      showAnnouncementModule.value = list.isNotEmpty;
    } catch (e, s) {
      logger.e('MSXHomeCommunityController._loadAnnouncements error: $e\n$s');
      announcements.clear();
      showAnnouncementModule.value = false;
    }
  }

  void _setIfChanged<T>(RxList<T> target, List<T> next) {
    if (!_listEquals(target, next)) {
      target.assignAll(next);
    }
  }

  bool _listEquals<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  /// 跳转到社区页面
  void navigateToCommunity() {
    final lang = MSXAppInfoManager().getWebLang();
    final h5Host = MSXLineSwitchManager().h5Host;
    pushToWebView(url: "https://$h5Host/$lang/community");
  }

  /// 跳转到公告页面
  void navigateToAnnouncements() {
    final url = MSXZendeskHelper.getZendeskPathUrlWith(MSXZendeskHelper.homeNotice);
    pushToWebView(url: url);
  }

  /// 跳转到社区文章详情
  void navigateToDiscoverDetail(MSXCommunityModel model) {
    //https://www.jucoin-dev.com/zh-CN/community/post/513184266828935552
    final lang = MSXAppInfoManager().getWebLang();
    final h5Host = MSXLineSwitchManager().h5Host;
    pushToWebView(url: "https://$h5Host/$lang/community/post/${model.id}");
  }

  /// 跳转到公告详情
  void navigateToAnnouncementDetail(MSXHomeArticleModel model) {
    pushToWebView(url: model.htmlUrl);
  }
}
