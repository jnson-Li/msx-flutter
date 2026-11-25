import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

/// 原生事件发送
abstract class MSXHostEventObserver {}

abstract class MSXChangeCurrencyEventObserver extends MSXHostEventObserver {
  // void
}

mixin MSXAppInfoEventObserver {
  void appInfoChanged(MSXAppInfo appInfo);
}

abstract class MSXHostLineEventObserver extends MSXHostEventObserver {
  /// host 改变
  void onHostChanged(String? host) {}
}

abstract class MSXStreamHostEventObserver extends MSXHostEventObserver {
  /// 现货 ws 改变
  void streamHostChanged(String? host) {}
}

abstract class MSXFstreamHostEventObserver extends MSXHostEventObserver {
  /// 合约 ws 改变
  void fstreamHostChanged(String? host) {}
}

abstract class MSXFuturesUnitTypeEventObserver extends MSXHostEventObserver {
  /// 合约数量单位改变
  void futuresUnitTypeChanged() {}
}
