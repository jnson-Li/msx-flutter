import 'dart:ffi';
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_favorite_prefs.dart';
import 'package:msx/msx_stocks/msx_data/msx_stock_trade_prefs.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void main() {
  final storage = _MemoryMmkv();
  const stock = MSXBizType.stock;

  setUpAll(() async {
    MMKVPluginPlatform.instance = storage;
    await MSXMMKVUtil.initialize(rootDir: 'stock-preferences-test');
  });
  setUp(storage.values.clear);

  test('股票交易首次打开使用默认股票和表单偏好', () {
    expect(MSXStockTradePrefs.getStockTradeSymbol(), '00700_hkdj');
    expect(MSXStockTradePrefs.getTradeSelectOrders(bizType: stock), isFalse);
    expect(MSXStockTradePrefs.getTradeSelectAssets(), isFalse);
    expect(MSXStockTradePrefs.getLimitOrderPopup(), isTrue);
    expect(MSXStockTradePrefs.getMarketOrderPopup(), isTrue);
    expect(MSXStockTradePrefs.getClickInputPrice(), isTrue);
    expect(MSXStockTradePrefs.getDepthBringAmount(), isTrue);
    expect(MSXStockTradePrefs.getContinuouslyPlacingOrders(), isFalse);
    expect(MSXStockTradePrefs.getStockOrderLayout(), 'left');
    MSXStockTradePrefs.setStockTradeSymbol('');
    expect(MSXStockTradePrefs.getStockTradeSymbol(), '00700_hkdj');
  });

  test('股票交易设置可独立保存，限价和市价确认互不影响', () {
    MSXStockTradePrefs.setStockTradeSymbol('aapl_usdj');
    MSXStockTradePrefs.setTradeSelectOrders(bizType: stock, select: true);
    MSXStockTradePrefs.setTradeSelectAssets(select: true);
    MSXStockTradePrefs.setLimitOrderPopup(false);
    expect(MSXStockTradePrefs.getMarketOrderPopup(), isTrue);
    MSXStockTradePrefs.setMarketOrderPopup(false);
    MSXStockTradePrefs.setLimitOrderPopup(true);
    MSXStockTradePrefs.setClickInputPrice(false);
    MSXStockTradePrefs.setDepthBringAmount(false);
    MSXStockTradePrefs.setContinuouslyPlacingOrders(true);
    MSXStockTradePrefs.setStockOrderLayout('right');

    expect(MSXStockTradePrefs.getStockTradeSymbol(), 'aapl_usdj');
    expect(MSXStockTradePrefs.getTradeSelectOrders(bizType: stock), isTrue);
    expect(MSXStockTradePrefs.getTradeSelectAssets(), isTrue);
    expect(MSXStockTradePrefs.getLimitOrderPopup(), isTrue);
    expect(MSXStockTradePrefs.getMarketOrderPopup(), isFalse);
    expect(MSXStockTradePrefs.getClickInputPrice(), isFalse);
    expect(MSXStockTradePrefs.getDepthBringAmount(), isFalse);
    expect(MSXStockTradePrefs.getContinuouslyPlacingOrders(), isTrue);
    expect(MSXStockTradePrefs.getStockOrderLayout(), 'right');
  });

  test('本地自选可添加、去重、置顶、移除及批量替换', () async {
    const aapl = 'aapl_usdj';
    const tencent = '00700_hkdj';
    expect(MSXStocksFavoritePrefs.getSymbolOptional(), isEmpty);
    MSXStocksFavoritePrefs.setSymbolOptional(aapl, true);
    MSXStocksFavoritePrefs.setSymbolOptional(tencent, true);
    MSXStocksFavoritePrefs.setSymbolOptional(aapl, true);
    expect(MSXStocksFavoritePrefs.getSymbolOptional(), [tencent, aapl]);
    await MSXStocksFavoritePrefs.setSingleDataTop(aapl);
    expect(MSXStocksFavoritePrefs.getSymbolOptional(), [aapl, tencent]);
    MSXStocksFavoritePrefs.setSymbolOptional(tencent, false);
    expect(MSXStocksFavoritePrefs.getSymbolOptional(), [aapl]);
    MSXStocksFavoritePrefs.updateStockOptionalLists([tencent, aapl]);
    expect(MSXStocksFavoritePrefs.getSymbolOptional(), [tencent, aapl]);
    MSXStocksFavoritePrefs.updateStockOptionalLists([]);
    expect(MSXStocksFavoritePrefs.getSymbolOptional(), isEmpty);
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
