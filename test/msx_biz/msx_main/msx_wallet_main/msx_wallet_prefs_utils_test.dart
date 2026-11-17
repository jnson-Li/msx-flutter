import 'dart:ffi';
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

/// setter 为 `void ... async`，调用方无法 await，这里让出事件循环直到写入完成。
Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

/// 每个偏好项：名称、getter、setter、底层存储键。
class _Pref {
  const _Pref(this.name, this.key, this.get, this.set);

  final String name;
  final String key;
  final Future<bool?> Function() get;
  final Future<void> Function(bool value) set;
}

Future<void> _voidSet(void Function(bool) fn, bool v) async {
  fn(v);
  await _flush();
}

final _prefs = <_Pref>[
  _Pref(
      '总览 0 资产',
      'isVisibleNoOverViewAsset',
      MSXWalletPrefs.getVisibleOverViewNoAsset,
      (v) => _voidSet(MSXWalletPrefs.setVisibleOverViewNoAsset, v)),
  _Pref('金额显隐', 'asset_isEyes', MSXWalletPrefs.getAssetIsEyes,
      (v) => _voidSet(MSXWalletPrefs.setAssetIsEyes, v)),
  _Pref('现货 0 资产', 'isVisibleNoSpotAsset', MSXWalletPrefs.getVisibleSpotNoAsset,
      (v) => _voidSet(MSXWalletPrefs.setVisibleSpotNoAsset, v)),
  _Pref(
      '杠杆 0 资产',
      'isVisibleMarginNoAsset',
      MSXWalletPrefs.getVisibleLeverNoAsset,
      (v) => _voidSet(MSXWalletPrefs.setVisibleLeverNoAsset, v)),
  _Pref(
      'U 合约 0 资产',
      'isVisibleFuturesUNoAsset',
      MSXWalletPrefs.getVisibleFuturesUNoAsset,
      (v) async => await MSXWalletPrefs.setVisibleFuturesUNoAsset(v)),
  _Pref(
      '币合约 0 资产',
      'isVisibleFuturesBNoAsset',
      MSXWalletPrefs.getVisibleFuturesBNoAsset,
      (v) async => await MSXWalletPrefs.setVisibleFuturesBNoAsset(v)),
  _Pref(
      '理财 0 资产',
      'isVisibleFinancialNoAsset',
      MSXWalletPrefs.getVisibleFinancialNoAsset,
      (v) => _voidSet(MSXWalletPrefs.setVisibleFinancialNoAsset, v)),
];

void main() {
  final storage = _MemoryMmkv();

  setUpAll(() async {
    MMKVPluginPlatform.instance = storage;
    await MSXMMKVUtil.initialize(rootDir: 'wallet-prefs-test');
  });
  setUp(() {
    storage.values.clear();
    MSXAppInfoManager().appInfo = null;
  });
  tearDown(() => MSXAppInfoManager().appInfo = null);

  group('资产偏好', () {
    for (final pref in _prefs) {
      test('${pref.name}：从未设置时默认显示', () async {
        expect(await pref.get(), isTrue);
      });

      test('${pref.name}：关闭后读取为 false，再打开读取为 true', () async {
        await pref.set(false);
        expect(await pref.get(), isFalse);

        await pref.set(true);
        expect(await pref.get(), isTrue);
      });

      test('${pref.name}：写入的是各自独立的存储键', () async {
        await pref.set(false);

        expect(storage.values.keys, [pref.key]);
      });
    }

    test('各偏好项互不影响，只关闭其中一项不改变其他项', () async {
      await MSXWalletPrefs.setVisibleFuturesUNoAsset(false);
      await _flush();

      expect(await MSXWalletPrefs.getVisibleFuturesUNoAsset(), isFalse);
      expect(await MSXWalletPrefs.getVisibleFuturesBNoAsset(), isTrue);
      expect(await MSXWalletPrefs.getVisibleSpotNoAsset(), isTrue);
      expect(await MSXWalletPrefs.getAssetIsEyes(), isTrue);
    });

    test('存储键互不重复，避免不同账户的开关串用', () {
      final keys = _prefs.map((e) => e.key).toSet();

      expect(keys, hasLength(_prefs.length));
    });
  });

  group('零资产与隐藏金额文案', () {
    test('未配置小数分隔符时使用点号', () {
      expect(getUSDTZeroAssetText(), '0.00');
      expect(getBtcZeroAssetText(), '0.00000000');
      expect(getZeroAssetText(), '0.00000000');
    });

    test('使用应用配置的小数分隔符，USDT 保留 2 位、BTC 保留 8 位', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(decimalSeparator: ',');

      expect(getUSDTZeroAssetText(), '0,00');
      expect(getBtcZeroAssetText(), '0,00000000');
      expect(getZeroAssetText(), '0,00000000');
    });

    test('已配置 appInfo 但没有小数分隔符时回退为点号', () {
      MSXAppInfoManager().appInfo = MSXAppInfo();

      expect(getUSDTZeroAssetText(), '0.00');
    });

    test('隐藏金额统一显示 6 个星号，且不泄漏真实金额位数', () {
      expect(getHideAssetText(), '******');
    });
  });
}

class _MemoryMmkv extends MMKVPluginPlatform {
  final values = <String, Object>{};

  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() {
    return (_, __) => Pointer<Void>.fromAddress(1);
  }

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() {
    return (_, key) => values.containsKey(key.toDartString()) ? 1 : 0;
  }

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) encodeBoolFunc() {
    return (_, key, value) {
      values[key.toDartString()] = value;
      return 1;
    };
  }

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeBoolFunc() {
    return (_, key, fallback) => values[key.toDartString()] as int? ?? fallback;
  }

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() {
    return (_, key, value, length) {
      values[key.toDartString()] =
          Uint8List.fromList(value.asTypedList(length));
      return 1;
    };
  }

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() {
    return (_, key, length) {
      final value = values[key.toDartString()] as Uint8List?;
      length.value = value?.length ?? 0;
      if (value == null) return nullptr;
      final buffer = calloc<Uint8>(value.isEmpty ? 1 : value.length);
      buffer.asTypedList(value.length).setAll(0, value);
      return buffer;
    };
  }
}
