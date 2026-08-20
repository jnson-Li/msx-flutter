import 'package:msx/msx_tracker/msx_user_tracker.dart';

class MSXOnChainTracker {
  // 1. WS信息
  // event_type: WS信息
  static void trackUserWebSocketEvent({
    required String topic,
    String? rootHost,
    String? socketType,
    Map<String, dynamic>? extraData,
  }) {
    MSXUserBehaviorTracker().trackUserWebScoketEvent(
      topic: topic,
      rootHost: rootHost,
      socketType: socketType,
      extraData: extraData.appendOnChainData,
    );
  }

  // 2. 页面浏览事件
  // event_type: page_view
  static void trackPageView(
    String pageName, {
    bool isDialog = false,
    Map<String, dynamic>? extraData,
  }) {
    MSXUserBehaviorTracker().trackPageView(
      pageName,
      isDialog: isDialog,
      extraData: extraData.appendOnChainData,
    );
  }

  // 3. 点击事件
  // event_type: button_click
  static void trackButtonClick(
    String buttonName, {
    String? screenName,
    Map<String, dynamic>? extraData,
  }) {
    MSXUserBehaviorTracker().trackButtonClick(
      buttonName,
      screenName: screenName,
      extraData: extraData.appendOnChainData,
    );
  }

  // 4. 记录普通事件
  // event_type: normal_event
  static void trackNormalEvent(
    String eventName, {
    Map<String, dynamic>? extraData,
  }) {
    MSXUserBehaviorTracker().trackNormalEvent(
      eventName,
      extraData: extraData.appendOnChainData,
    );
  }
}


/// 拼接OnChain业务模块标识字段
extension MSXOnChainEventExtraData on Map<String, dynamic>? {
  Map<String, dynamic> get appendOnChainData {
    final Map<String, dynamic> mergedExtraData = {
      if (this != null) ...this!,
      'module': 'on_chain_user_track',
    };
    return mergedExtraData;
  }
}
