import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

class MSXQuotaMainTracker {

  /// 行情加载时长
  static void trackQuotaLoadTime({
    required String subTab,
    required int loadTimeDiff,
  }) {

    // 上报埋点
    MSXEventsTrackUtil.track(MSXCommonEvent.pageLoad.name, properties: {
      MSXCommonEvent.pageId.name: 'market',
      MSXCommonEvent.subTab.name: subTab,
      'load_time': loadTimeDiff,
    });
  }

  /// 行情停留时长
  static void trackQuotaStayTime({
    required int visibleTime,
    required int leaveTime,
    required String subTab,
  }) {
    MSXEventsTrackUtil.track(MSXCommonEvent.stayPage.name, properties: {
      MSXCommonEvent.pageId.name: 'market',
      MSXCommonEvent.subTab.name: subTab,
      'stay_time': leaveTime - visibleTime,
    });
  }
}
