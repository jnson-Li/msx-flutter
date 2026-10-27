import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart';
import 'package:msx/msx_rwa/msx_rwa_market_policy.dart';

void main() {
  // 调整杠杆弹窗初始值必须与页面展示的当前杠杆一致：
  // 有真实持仓时展示服务端杠杆，无持仓时展示交易对默认杠杆（受档位上限约束）。
  group('resolveCurrentLeverage', () {
    test('returns symbol default when no position and no bracket data', () {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'initLeverage': 20,
      });
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: null,
          leverList: [],
        ),
        Decimal.fromInt(20),
      );
    });

    test('uses 1X for an RWA symbol without a configured default', () {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'AAPLUSDT',
        'initLeverage': 0,
      });
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: null,
          leverList: [],
          market: MSXKlineMarketType.rwaFutures,
        ),
        Decimal.fromInt(1),
      );
    });

    test('keeps configured RWA leverage and bounds it by the RWA bracket', () {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'AAPLUSDT',
        'initLeverage': 10,
      });
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: null,
          leverList: [
            MSXFuturesLeverageModel(
              maxLeverage: '5',
              maxNominalValue: '100000',
              maintMarginRate: '0.01',
            ),
          ],
          market: MSXKlineMarketType.rwaFutures,
        ),
        Decimal.fromInt(5),
      );
    });

    test('caps symbol default by the max bracket when it exceeds the limit',
        () {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'initLeverage': 50,
      });
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: null,
          leverList: [
            MSXFuturesLeverageModel(
              maxLeverage: '20',
              maxNominalValue: '100000',
              maintMarginRate: '0.01',
            ),
          ],
        ),
        Decimal.fromInt(20),
      );
    });

    test('treats the placeholder empty position as no position', () {
      // 未找到持仓时 getPositionModel 返回 fromMap({}) 的占位模型，positionType 为空。
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'initLeverage': 20,
      });
      final placeholder = MSXFuturesPositionModel.fromMap({});
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: placeholder,
          leverList: [],
        ),
        Decimal.fromInt(20),
      );
    });

    test('uses position leverage when positionType is empty', () {
      // 回归：部分市场真实持仓的 positionType 为空，旧逻辑误判为无持仓，
      // 回退到 symbolM.initLeverage（缺失时为 0），导致弹窗显示 0 而页面显示 20X。
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'initLeverage': 0,
      });
      final position = MSXFuturesPositionModel.fromMap({
        'symbol': 'BTCUSDT',
        'positionSide': 'LONG',
        'leverage': 20,
        'positionSize': '0.5',
        'positionType': '',
      });
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: position,
          leverList: [],
        ),
        Decimal.fromInt(20),
      );
    });

    test('uses position leverage when positionType is present', () {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'initLeverage': 12,
      });
      final position = MSXFuturesPositionModel.fromMap({
        'symbol': 'BTCUSDT',
        'positionSide': 'SHORT',
        'leverage': 20,
        'positionSize': '0.5',
        'positionType': 'CROSSED',
      });
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: position,
          leverList: [],
        ),
        Decimal.fromInt(20),
      );
    });

    test('position leverage wins over symbol default', () {
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'initLeverage': 12,
      });
      final position = MSXFuturesPositionModel.fromMap({
        'symbol': 'BTCUSDT',
        'positionSide': 'LONG',
        'leverage': 5,
        'positionSize': '0.5',
        'positionType': 'ISOLATED',
      });
      expect(
        MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
          symbolM: symbol,
          positionM: position,
          leverList: [],
        ),
        Decimal.fromInt(5),
      );
    });
  });

  group('RWA default futures settings', () {
    test('defaults to cross margin and preserves explicit modes', () {
      expect(
        resolveDefaultFuturesPositionType(
          market: MSXKlineMarketType.rwaFutures,
        ),
        'CROSSED',
      );
      expect(
        resolveDefaultFuturesPositionType(
          market: MSXKlineMarketType.rwaFutures,
          configuredPositionType: 'ISOLATED',
        ),
        'ISOLATED',
      );
      expect(
        resolveDefaultFuturesPositionType(
          market: MSXKlineMarketType.uType,
        ),
        'ISOLATED',
      );
    });
  });
}
