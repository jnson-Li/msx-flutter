import 'package:flutter/foundation.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_keys.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 共用下单布局的持久化和通知源，保证保活的普通/RWA 合约页同步更新。
class MSXFuturesOrderLayoutPreference extends ValueNotifier<int?> {
  MSXFuturesOrderLayoutPreference({
    required int? Function() read,
    required void Function(int) write,
  })  : _write = write,
        super(read());

  static final instance = MSXFuturesOrderLayoutPreference(
    read: () => MSXMMKVUtil.getInt(kJCOrderLayoutType),
    write: (value) {
      MSXMMKVUtil.setInt(kJCOrderLayoutType, value);
    },
  );

  final void Function(int) _write;

  void save(int layout) {
    _write(layout);
    value = layout;
  }
}
