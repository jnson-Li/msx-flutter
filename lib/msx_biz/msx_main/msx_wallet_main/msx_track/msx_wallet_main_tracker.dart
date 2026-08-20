import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

class MSXWalletMainTracker {

  /// 资产加载时长
  static void trackWalletLoadTime({
    required String subTab,
    required int loadTimeDiff,
  }) {
    // 上报埋点
    MSXEventsTrackUtil.track(MSXCommonEvent.pageLoad.name, properties: {
      MSXCommonEvent.pageId.name: 'wallet',
      MSXCommonEvent.subTab.name: subTab,
      'load_time': loadTimeDiff,
    });
  }

  /// 资产停留时长
  static void trackWalletStayTime({
    required int visibleTime,
    required int leaveTime,
    required String subTab,
  }) {
    MSXEventsTrackUtil.track(MSXCommonEvent.stayPage.name, properties: {
      MSXCommonEvent.pageId.name: 'wallet',
      MSXCommonEvent.subTab.name: subTab,
      'stay_time': leaveTime - visibleTime,
    });
  }
}
