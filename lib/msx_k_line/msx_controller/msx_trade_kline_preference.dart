import 'package:flutter/foundation.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 仅承载共享的 K 线布局偏好，缓存中的交易 Tab 也能立即收到变更。
/// 应用级实例保留偏好；页面自行注册和移除监听，不依赖路由可见性回调。
class MSXTradeKlinePreference extends ValueNotifier<int?> {
  MSXTradeKlinePreference({
    required int? Function() read,
    required void Function(int) write,
  })  : _write = write,
        super(read());

  static final instance = MSXTradeKlinePreference(
    read: () => MSXMMKVUtil.getInt(kTradePageShowKchartPosition),
    write: (value) {
      MSXMMKVUtil.setInt(kTradePageShowKchartPosition, value);
    },
  );

  final void Function(int) _write;

  void save(int position) {
    _write(position);
    value = position;
  }
}
