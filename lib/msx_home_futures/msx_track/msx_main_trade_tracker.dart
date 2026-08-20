import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

class MSXMainTradeTracker {

  /// 交易页面加载时长
  static void trackTradeLoadTime({
    required String pageId,
    required int loadTimeDiff,
  }) {
    // 上报埋点
    MSXEventsTrackUtil.track(MSXCommonEvent.pageLoad.name, properties: {
      MSXCommonEvent.pageId.name: pageId,
      'load_time': loadTimeDiff,
    });
  }

  /// 交易页面停留时长
  static void trackTradeStayTime({
    required int visibleTime,
    required int leaveTime,
    required String pageId,
  }) {
    MSXEventsTrackUtil.track(MSXCommonEvent.stayPage.name, properties: {
      MSXCommonEvent.pageId.name: pageId,
      'stay_time': leaveTime - visibleTime,
    });
  }
}
