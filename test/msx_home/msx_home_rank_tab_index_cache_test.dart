import 'dart:ffi';
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_market_ranking_list_controller.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void main() {
  // 单测进程没有原生 MMKV，只替换插件入口，不改 MSXMMKVUtil。
  MMKVPluginPlatform.instance ??= _MemoryMmkv();
  const cacheKey = MSXMarketRankingListController.homeRankingIndexCacheKey;

  setUpAll(() async {
    await MSXMMKVUtil.initialize(rootDir: 'msx-rank-tab-test');
  });

  setUp(() {
    MSXMMKVUtil.remove(cacheKey);
  });

  test('没有缓存时保持默认页签，只保存一边时另一边沿用当前值', () async {
    final controller = _controller();
    await controller.initCacheTabIndex();
    expect(controller.mainTabIndex, 0);
    expect(controller.subTabIndex, 0);
    expect(MSXMMKVUtil.getString(cacheKey), isNull);

    await controller.saveTabIndex(null, 4);
    expect(controller.mainTabIndex, 0);
    expect(controller.subTabIndex, 4);
    expect(MSXMMKVUtil.getString(cacheKey), '0-4');

    await controller.saveTabIndex(2, null);
    expect(controller.mainTabIndex, 2);
    expect(controller.subTabIndex, 4);
    expect(MSXMMKVUtil.getString(cacheKey), '2-4');
  });

  test('空缓存和段数不对时不改当前页签', () async {
    final controller = _controller()
      ..mainTabIndex = 3
      ..subTabIndex = 1;

    MSXMMKVUtil.setString(cacheKey, '');
    await controller.initCacheTabIndex();
    MSXMMKVUtil.setString(cacheKey, '4');
    await controller.initCacheTabIndex();
    MSXMMKVUtil.setString(cacheKey, '1-2-3');
    await controller.initCacheTabIndex();
    MSXMMKVUtil.setString(cacheKey, '-1-2');
    await controller.initCacheTabIndex();

    expect(controller.mainTabIndex, 3);
    expect(controller.subTabIndex, 1);
  });

  test('非法数字变成 0，超出页签范围的数字原样恢复', () async {
    final controller = _controller();

    MSXMMKVUtil.setString(cacheKey, 'abc-2');
    await controller.initCacheTabIndex();
    expect(controller.mainTabIndex, 0);
    expect(controller.subTabIndex, 2);

    MSXMMKVUtil.setString(cacheKey, '3-xyz');
    await controller.initCacheTabIndex();
    expect(controller.mainTabIndex, 3);
    expect(controller.subTabIndex, 0);

    // int.tryParse 会吃掉前导空格，所以 " 1" 仍是 1。
    MSXMMKVUtil.setString(cacheKey, ' 1-2');
    await controller.initCacheTabIndex();
    expect(controller.mainTabIndex, 1);
    expect(controller.subTabIndex, 2);

    MSXMMKVUtil.setString(cacheKey, '99-88');
    await controller.initCacheTabIndex();
    expect(controller.mainTabIndex, 99);
    expect(controller.subTabIndex, 88);

    final restored = _controller();
    await restored.initCacheTabIndex();
    expect(restored.mainTabIndex, 99);
    expect(restored.subTabIndex, 88);
  });
}

final _actions = MSXHomeCoinRankActions(
  retrySpotRanks: () {},
  retryFuturesRanks: () {},
  reloadSpotFavorites: () {},
  reloadFuturesFavorites: () {},
  startFollow: () {},
  stopFollow: () {},
  startRwa: () {},
  stopRwa: () {},
);

MSXMarketRankingListController _controller() {
  return MSXMarketRankingListController.forTest(actions: _actions);
}

/// 内存版 MMKV 插件，只实现首页页签缓存用到的字符串读写。
class _MemoryMmkv extends MMKVPluginPlatform {
  final Map<int, Map<String, Uint8List>> _stores = {};
  final Pointer<Void> _handle = calloc<Uint8>().cast<Void>();

  @override
  Future<String> initialize(String rootDir,
      {String? groupDir, int logLevel = 1}) async {
    return rootDir;
  }

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() {
    return (int mode, Pointer<Utf8> cryptKey) {
      _stores[_handle.address] = <String, Uint8List>{};
      return _handle;
    };
  }

  Map<String, Uint8List> _bucket(Pointer<Void> handle) {
    return _stores.putIfAbsent(handle.address, () => <String, Uint8List>{});
  }

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() {
    return (Pointer<Void> handle, Pointer<Utf8> key, Pointer<Uint8> value,
        int length) {
      _bucket(handle)[key.toDartString()] = length == 0
          ? Uint8List(0)
          : Uint8List.fromList(value.asTypedList(length));
      return 1;
    };
  }

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() {
    return (Pointer<Void> handle, Pointer<Utf8> key, Pointer<Uint64> length) {
      final bytes = _bucket(handle)[key.toDartString()];
      if (bytes == null) {
        length.value = 0;
        return nullptr;
      }
      final ptr = calloc<Uint8>(bytes.isEmpty ? 1 : bytes.length);
      if (bytes.isNotEmpty) {
        ptr.asTypedList(bytes.length).setAll(0, bytes);
      }
      length.value = bytes.length;
      return ptr;
    };
  }

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() {
    return (Pointer<Void> handle, Pointer<Utf8> key) {
      return _bucket(handle).containsKey(key.toDartString()) ? 1 : 0;
    };
  }

  @override
  void Function(Pointer<Void>, Pointer<Utf8>) removeValueForKeyFunc() {
    return (Pointer<Void> handle, Pointer<Utf8> key) {
      _bucket(handle).remove(key.toDartString());
    };
  }
}
