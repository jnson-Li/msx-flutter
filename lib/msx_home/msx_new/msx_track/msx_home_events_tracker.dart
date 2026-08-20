import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

import 'package:msx/msx_events_track/msx_events_constant.dart';

/// 首页埋点工具类
class MSXHomeEventsTracker {
  
  /// 1. 页面浏览事件
  static void trackPageEnter({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomePageEnter, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
    });
  }

  /// 2. 点击顶bar头像、通知、客服
  static void trackTopBarClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
    });
  }

  /// 4. 切换模式弹窗曝光
  static void trackModeSelectionLayerShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.selectModeLayer,
    });
  }

  /// 5. 点击切换模式弹窗中的选项
  static void trackModeSelectionLayerClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objText,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.selectModeLayer,
      MSXHomeEventProperties.objText: objText,
    });
  }

  /// 6. 点击搜索框
  static void trackSearchBoxClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.topSearchInputBox,
    });
  }

  /// 7. 底tab点击
  static void trackBottomTabClick({
    required String objText,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.objId: MSXHomeElementIds.bottomTab,
      MSXHomeEventProperties.objText: objText,
    });
  }

  /// 8. 金刚区展现曝光
  static void trackFunctionIconShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String itemList,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.functionIcon,
      MSXHomeEventProperties.itemList: itemList,
    });
  }

  /// 9. 点击金刚区
  static void trackFunctionIconClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objText,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.functionIcon,
      MSXHomeEventProperties.objText: objText,
    });
  }

  /// 10. 公告曝光
  static void trackEventsBannerShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String bannerName,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.eventsBanner,
      MSXHomeEventProperties.bannerName: bannerName,
    });
  }

  /// 11. 点击公告
  static void trackEventsBannerClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String bannerName,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.eventsBanner,
      MSXHomeEventProperties.bannerName: bannerName,
    });
  }

  /// 13. 探索卡片曝光
  static void trackExploreCardShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
    required int order,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
      MSXHomeEventProperties.order: order,
    });
  }

  /// 14. 点击探索卡片
  static void trackExploreCardClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
    required int order,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
      MSXHomeEventProperties.order: order,
    });
  }

  /// 15. 探索币种列表曝光
  static void trackExploreCoinListShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
    required String objText,
    required String buttonName,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
      MSXHomeEventProperties.objText: objText,
      MSXHomeEventProperties.buttonName: buttonName,
    });
  }

  /// 16. 探索币种列表点击
  static void trackExploreCoinListClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
    required String objText,
    String? buttonName,
    String? coinType,
  }) {
    Map<String, dynamic> properties = {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
      MSXHomeEventProperties.objText: objText,
    };
    
    if (buttonName != null) {
      properties[MSXHomeEventProperties.buttonName] = buttonName;
    }
    
    if (coinType != null) {
      properties[MSXHomeEventProperties.coinType] = coinType;
    }
    
    MSXEventsTrackUtil.track(eventHomeClick, properties: properties);
  }

  /// 17. 排行版列表项点击
  static void trackRankingListItemClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
    required String objText,
    required String coinType,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
      MSXHomeEventProperties.objText: objText,
      MSXHomeEventProperties.coinType: coinType,
    });
  }

  /// 17. 探索模块曝光
  static void trackExploreModuleShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.exploreWithJuCoin,
    });
  }

  /// 16. 点击探索模块
  static void trackExploreModuleClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objText,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.exploreWithJuCoin,
      MSXHomeEventProperties.objText: objText,
    });
  }

  /// 16. 安全模块曝光
  static void trackSecurityModuleShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.secureAndTrustworthy,
    });
  }

  /// 17. 安全模块点击
  static void trackSecurityModuleClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objText,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.secureAndTrustworthy,
      MSXHomeEventProperties.objText: objText,
    });
  }

  /// 18. 查看 POR 点击
  static void trackViewPORClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.secureAndTrustworthy,
      MSXHomeEventProperties.objText: MSXHomeElementIds.viewPOR,
    });
  }

  /// 19. 查看关于我们点击
  static void trackViewAboutUsClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.secureAndTrustworthy,
      MSXHomeEventProperties.objText: MSXHomeElementIds.viewAboutUs,
    });
  }

  /// 18. 热门币种曝光
  static void trackHotCoinShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.hotCoin,
    });
  }

  /// 19. 引导注册横栏曝光
  static void trackSignUpHintShow() {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.objId: MSXHomeElementIds.signUpHint,
    });
  }

  /// 19. 引导注册横栏点击
  static void trackSignUpHintClick() {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.objId: MSXHomeElementIds.signUpHint,
    });
  }

  /// 20. 引导注册任务曝光
  static void trackGuidedTasksSignupShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.guidedTasksSignup,
    });
  }

  /// 21. 引导注册任务点击
  static void trackGuidedTasksSignupClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String buttonName,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.guidedTasksSignup,
      MSXHomeEventProperties.buttonName: buttonName,
    });
  }

  /// 22. 充值方式选择弹层曝光
  static void trackDepositSelectLayerShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeElementIds.depositSelectLayer,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.depositSelectLayer,
      MSXHomeEventProperties.enterFrom: MSXHomeEventProperties.pageName,
    });
  }

  /// 23. 充值方式选择弹层点击
  static void trackDepositSelectLayerClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeElementIds.depositSelectLayer,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
      MSXHomeEventProperties.enterFrom: MSXHomeEventProperties.pageName,
    });
  }

  /// 24. 查看更多内容曝光
  static void trackViewMoreContentShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.viewMoreContent,
    });
  }

  /// 25. 查看更多内容点击
  static void trackViewMoreContentClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.viewMoreContent,
    });
  }

  /// 26. 发现卡片曝光
  static void trackDiscoverCardShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String contentId,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.cardBody,
      MSXHomeEventProperties.contentId: contentId,
    });
  }

  /// 27. 发现卡片点击
  static void trackDiscoverCardClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String contentId,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.cardBody,
      MSXHomeEventProperties.contentId: contentId,
    });
  }

  /// 28. 内容标签页曝光
  static void trackContentTabShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.contentTab,
    });
  }

  /// 29. 内容标签页点击
  static void trackContentTabClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objText,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.contentTab,
      MSXHomeEventProperties.objText: objText,
    });
  }

  /// 19. 引导元素曝光
  static void trackGuidedTasksShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
    });
  }

  /// 20. 引导元素点击
  static void trackGuidedTasksClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId,
    required String buttonName,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
      MSXHomeEventProperties.buttonName: buttonName,
    });
  }

  /// 21. 任务卡片曝光
  static void trackTaskCardShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String buttonName,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.taskCard,
      MSXHomeEventProperties.buttonName: buttonName,
    });
  }

  /// 22. 任务卡片点击
  static void trackTaskCardClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String buttonName,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.taskCard,
      MSXHomeEventProperties.buttonName: buttonName,
    });
  }

  /// 23. 充值引导曝光（新手期过后，资产不足5u）
  static void trackDepositGuideShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.depositGuide,
    });
  }

  /// 24. 充值引导点击
  static void trackDepositGuideClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String buttonName,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.depositGuide,
      MSXHomeEventProperties.buttonName: buttonName,
    });
  }

  /// 25. 资产看板曝光（新手期过后，资产超过5u）
  static void trackAssetDetailsShow({
    String subTab = MSXHomeEventProperties.subTabExchange,
  }) {
    MSXEventsTrackUtil.track(eventHomeShow, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.assetDetails,
    });
  }

  /// 25. 资产看板点击
  static void trackAssetDetailsClick({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String buttonName,
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: MSXHomeElementIds.assetDetails,
      MSXHomeEventProperties.buttonName: buttonName,
    });
  }

  /// 26. 点击隐藏/显示资产
  static void trackAssetVisibilityToggle({
    String subTab = MSXHomeEventProperties.subTabExchange,
    required String objId, // hide_asset_details 或 show_asset_details
  }) {
    MSXEventsTrackUtil.track(eventHomeClick, properties: {
      MSXHomeEventProperties.pageId: MSXHomeEventProperties.pageName,
      MSXHomeEventProperties.subTab: subTab,
      MSXHomeEventProperties.objId: objId,
    });
  }

  /// 27. 首页自定义事件 - 卡片编辑保存
  static void trackHomeCustomize({
    String? rank1,
    String? rank2,
    String? rank3,
    String? rank4,
    String? rank5,
  }) {
    Map<String, dynamic> properties = {};
    
    if (rank1 != null) {
      properties[MSXHomeEventProperties.rank1] = rank1;
    }
    if (rank2 != null) {
      properties[MSXHomeEventProperties.rank2] = rank2;
    }
    if (rank3 != null) {
      properties[MSXHomeEventProperties.rank3] = rank3;
    }
    if (rank4 != null) {
      properties[MSXHomeEventProperties.rank4] = rank4;
    }
    if (rank5 != null) {
      properties[MSXHomeEventProperties.rank5] = rank5;
    }
    
    MSXEventsTrackUtil.track(homeCustomize, properties: properties);
  }

  /// 首页加载时长数组：[余额, banner, 探索模块]
  static List<int?> homeLoadTimes = [null, null, null];
  /// 是否已上报标志位
  static bool _hasReported = false;
  static int? firstVisibleTime;
  
  /// 首页加载时长
  static void trackHomeLoadTime({
    int? visibleTime,
    int? balanceLoadTime,
    int? bannerLoadTime,
    int? exploreLoadTime,
  }) {
    // 如果已经上报过，直接返回
    if (_hasReported) {
      return;
    }
    if(visibleTime != null) {
      firstVisibleTime = visibleTime;
      return;
    }
    
    // 更新对应模块的加载时间
    if (balanceLoadTime != null && homeLoadTimes[0] == null) {
      homeLoadTimes[0] = balanceLoadTime;
    }
    if (bannerLoadTime != null && homeLoadTimes[1] == null) {
      homeLoadTimes[1] = bannerLoadTime;
    }
    if (exploreLoadTime != null && homeLoadTimes[2] == null) {
      homeLoadTimes[2] = exploreLoadTime;
    }
    
    // 检查是否所有模块都已加载完成
    if (homeLoadTimes[0] != null && 
        homeLoadTimes[1] != null && 
        homeLoadTimes[2] != null) {
      // 选择最大的加载时间
      final maxLoadTime = homeLoadTimes.reduce((a, b) => 
        (a ?? 0) > (b ?? 0) ? a : b
      ) ?? 0;
      
      // 上报埋点
      MSXEventsTrackUtil.track(MSXCommonEvent.pageLoad.name, properties: {
        MSXCommonEvent.pageId.name: 'home',
        MSXCommonEvent.subTab.name: 'Exchange',
        'load_time': maxLoadTime - firstVisibleTime!,
      });

      // 标记已上报
      _hasReported = true;
      
      // 重置数组，为下次加载做准备
      homeLoadTimes = [null, null, null];
    }
  }

  /// 首页停留时长
  static void trackHomeStayTime({
    required int visibleTime,
    required int leaveTime,
    required String subTab,
}) {
    MSXEventsTrackUtil.track(MSXCommonEvent.stayPage.name, properties: {
      MSXCommonEvent.pageId.name: 'home',
      MSXCommonEvent.subTab.name: subTab,
      'stay_time': leaveTime-visibleTime,
    });
  }

}
