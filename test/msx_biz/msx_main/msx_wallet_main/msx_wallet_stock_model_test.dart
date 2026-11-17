import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_stock_model.dart';

void main() {
  group('MSXStockAsset.fromJson', () {
    test('完整字段原样解析，金额保持十进制字符串不经过浮点', () {
      final asset = MSXStockAsset.fromJson({
        'isQuote': 1,
        'isStake': 1,
        'frozenAmount': '1.10',
        'market': 'US',
        'totalAmount': '1234567890123456.123456789',
        'convertBtcAmount': '0.00000001',
        'convertUsdtAmount': '99.90',
        'freeze': '0.5',
        'stakeFrozenNum': '2',
        'trade': '3',
        'availableAmount': '10.0',
        'currency': 'AAPL',
        'marketValue': '188.88',
        'currencyId': 7,
        'transferAmount': '4',
      });

      expect(asset.isQuote, 1);
      expect(asset.isStake, 1);
      expect(asset.market, 'US');
      expect(asset.currency, 'AAPL');
      expect(asset.currencyId, 7);
      // 带尾零和超过 double 有效位数的金额必须保持原样。
      expect(asset.frozenAmount, '1.10');
      expect(asset.totalAmount, '1234567890123456.123456789');
      expect(asset.convertBtcAmount, '0.00000001');
      expect(asset.convertUsdtAmount, '99.90');
      expect(asset.availableAmount, '10.0');
      expect(asset.marketValue, '188.88');
      expect(asset.freeze, '0.5');
      expect(asset.stakeFrozenNum, '2');
      expect(asset.trade, '3');
      expect(asset.transferAmount, '4');
    });

    test('字段全部缺失时金额按 "0"、文本按空串、数值按 0', () {
      final asset = MSXStockAsset.fromJson({});

      expect(asset.isQuote, 0);
      expect(asset.isStake, 0);
      expect(asset.currencyId, 0);
      expect(asset.market, '');
      expect(asset.currency, '');
      for (final amount in [
        asset.frozenAmount,
        asset.totalAmount,
        asset.convertBtcAmount,
        asset.convertUsdtAmount,
        asset.freeze,
        asset.stakeFrozenNum,
        asset.trade,
        asset.availableAmount,
        asset.marketValue,
        asset.transferAmount,
      ]) {
        expect(amount, '0');
      }
    });

    test('字段值为 null 与缺失一致，使用默认值', () {
      final asset = MSXStockAsset.fromJson({
        'totalAmount': null,
        'market': null,
        'currencyId': null,
        'isQuote': null,
      });

      expect(asset.totalAmount, '0');
      expect(asset.market, '');
      expect(asset.currencyId, 0);
      expect(asset.isQuote, 0);
    });

    test('只缺部分字段时，其余字段不受影响', () {
      final asset = MSXStockAsset.fromJson({
        'currency': 'TSLA',
        'market': 'US',
        'availableAmount': '5',
      });

      expect(asset.currency, 'TSLA');
      expect(asset.availableAmount, '5');
      expect(asset.totalAmount, '0');
      expect(asset.frozenAmount, '0');
    });
  });

  group('MSXStockAsset.toJson', () {
    test('输出可往返的核心字段', () {
      final json = MSXStockAsset.fromJson({
        'isQuote': 1,
        'frozenAmount': '1.10',
        'market': 'HK',
        'totalAmount': '8',
        'convertBtcAmount': '0.1',
        'convertUsdtAmount': '9',
        'freeze': '0.5',
        'trade': '3',
        'availableAmount': '6',
        'currency': '00700',
        'currencyId': 9,
        'transferAmount': '2',
      }).toJson();

      expect(json['market'], 'HK');
      expect(json['currency'], '00700');
      expect(json['currencyId'], 9);
      expect(json['frozenAmount'], '1.10');
      expect(json['availableAmount'], '6');
      expect(json['transferAmount'], '2');
      expect(json['isQuote'], 1);
    });

    test('当前 toJson 不输出 isStake、stakeFrozenNum、marketValue（记录现状）', () {
      // 这三个字段 fromJson 会解析，但 toJson 不写回；如果后续要持久化需同步补齐。
      final json = MSXStockAsset.fromJson({
        'isStake': 1,
        'stakeFrozenNum': '2',
        'marketValue': '188.88',
      }).toJson();

      expect(json.containsKey('isStake'), isFalse);
      expect(json.containsKey('stakeFrozenNum'), isFalse);
      expect(json.containsKey('marketValue'), isFalse);
    });
  });

  group('MSXWalletStockModel', () {
    test('完整响应解析总额和持仓列表，顺序保持不变', () {
      final model = MSXWalletStockModel.fromJson({
        'totalUsdtAmount': '1000.5',
        'totalBtcAmount': '0.015',
        'assets': [
          {'currency': 'AAPL', 'market': 'US', 'totalAmount': '3'},
          {'currency': '00700', 'market': 'HK', 'totalAmount': '5'},
        ],
      });

      expect(model.totalUsdtAmount, '1000.5');
      expect(model.totalBtcAmount, '0.015');
      expect(model.assets.map((e) => e.currency), ['AAPL', '00700']);
      expect(model.assets.map((e) => e.market), ['US', 'HK']);
    });

    test('空对象（接口返回 null 时仓库用来兜底）得到 0 总额和空列表', () {
      final model = MSXWalletStockModel.fromJson({});

      expect(model.totalUsdtAmount, '0');
      expect(model.totalBtcAmount, '0');
      expect(model.assets, isEmpty);
    });

    test('assets 为 null 时按空列表处理', () {
      final model = MSXWalletStockModel.fromJson({'assets': null});

      expect(model.assets, isEmpty);
    });

    test('toJson 再 fromJson 后总额和持仓数量保持一致', () {
      final source = MSXWalletStockModel.fromJson({
        'totalUsdtAmount': '12.30',
        'totalBtcAmount': '0.0001',
        'assets': [
          {'currency': 'AAPL', 'market': 'US', 'totalAmount': '3'},
        ],
      });

      final restored = MSXWalletStockModel.fromJson(
        jsonDecode(jsonEncode(source.toJson())) as Map,
      );

      expect(restored.totalUsdtAmount, '12.30');
      expect(restored.totalBtcAmount, '0.0001');
      expect(restored.assets, hasLength(1));
      expect(restored.assets.first.currency, 'AAPL');
      expect(restored.assets.first.totalAmount, '3');
    });

    test('msxWalletStockModelFromJson / ToJson 与字符串往返一致', () {
      final model = msxWalletStockModelFromJson(
        '{"totalUsdtAmount":"7","totalBtcAmount":"0.2","assets":[]}',
      );

      expect(model.totalUsdtAmount, '7');
      expect(model.totalBtcAmount, '0.2');
      expect(jsonDecode(msxWalletStockModelToJson(model)), {
        'totalUsdtAmount': '7',
        'totalBtcAmount': '0.2',
        'assets': <dynamic>[],
      });
    });
  });
}
