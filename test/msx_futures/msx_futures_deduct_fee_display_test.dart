import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_futures_tradeinfo.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_fee_display.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_order_model.dart';

void main() {
  // 两个市场共用详情页和模型，使用各自返回的数据验证金额与币种成对切换。
  for (final symbol in ['btcusdt', 'aaplusdt']) {
    group('$symbol 详情手续费', () {
      test('成交明细优先展示抵扣手续费并将币种转为大写', () {
        final trade = MSXJCFuturesTradeInfo.fromJson({
          'symbol': symbol,
          'fee': '0.03',
          'feeCoin': 'usdt',
          'deductFee': '0.012345678901234567',
          'deductCoin': 'mSx',
        });

        expect(
          formatFuturesFee(
            fallbackText: '${trade.fee} USDT',
            deductFee: trade.deductFee,
            deductCoin: trade.deductCoin,
          ),
          '0.012345678901234567 MSX',
        );
        expect(trade.fee, '0.03');
        expect(trade.feeCoin, 'usdt');
        expect(trade.deductCoin, 'mSx');
      });

      test('订单汇总使用 totalDeductFee，序列化保留精度且不误用 deductFee', () {
        final order = MSXFuturesOrderModel.fromMap({
          'symbol': symbol,
          'totalFee': '0.03',
          'totalDeductFee': '0.010012345678901234',
          'deductFee': '0.0099',
          'deductCoin': 'msx',
        });
        final restored = MSXFuturesOrderModel.fromMap(order.toMap());

        expect(restored.totalDeductFee, '0.010012345678901234');
        expect(restored.deductFee, '0.0099');
        expect(restored.deductCoin, 'msx');
        expect(
          formatFuturesOrderFee(
            order: restored,
            fallbackText: '${restored.totalFee} USDT',
          ),
          '0.010012345678901234 MSX',
        );
      });

      // 汇总仅在 null 时回退 totalFee，即使旧 deductFee 有值也不能代替。
      for (final fields in <Map<String, dynamic>>[
        {},
        {'totalDeductFee': null},
      ]) {
        test('订单汇总 totalDeductFee 为 null 时保留原手续费：$fields', () {
          final order = MSXFuturesOrderModel.fromMap({
            'symbol': symbol,
            'totalFee': '0.0400',
            'deductFee': '0.0099',
            'deductCoin': 'msx',
            ...fields,
          });

          expect(
            formatFuturesOrderFee(
              order: order,
              fallbackText: '${order.totalFee} USDT',
            ),
            '0.0400 USDT',
          );
        });
      }

      for (final amount in ['', '0', '-0.00100']) {
        test('订单汇总非 null 金额不额外过滤：$amount', () {
          final order = MSXFuturesOrderModel.fromMap({
            'symbol': symbol,
            'totalDeductFee': amount,
            'deductCoin': 'mSx',
          });

          expect(
            formatFuturesOrderFee(order: order, fallbackText: '0.03 USDT'),
            '$amount MSX',
          );
        });
      }

      test('订单汇总金额存在但币种缺失时不回退原手续费', () {
        final order = MSXFuturesOrderModel.fromMap({
          'symbol': symbol,
          'totalDeductFee': '1.2000',
          'deductCoin': null,
        });

        expect(
          formatFuturesOrderFee(order: order, fallbackText: '0.03 USDT'),
          '1.2000',
        );
      });
    });
  }

  for (final fields in <Map<String, dynamic>>[
    {},
    {'deductFee': null, 'deductCoin': null},
    {'deductFee': '0.01', 'deductCoin': null},
    {'deductFee': null, 'deductCoin': 'msx'},
  ]) {
    test('缺少完整抵扣字段时保留原手续费：$fields', () {
      final trade = MSXJCFuturesTradeInfo.fromJson({
        'fee': '-0.0200',
        ...fields,
      });
      final order = MSXFuturesOrderModel.fromMap({
        'totalFee': '0.0400',
        ...fields,
      });

      expect(
        formatFuturesFee(
          fallbackText: '${trade.fee} USDT',
          deductFee: trade.deductFee,
          deductCoin: trade.deductCoin,
        ),
        '-0.0200 USDT',
      );
      expect(
        formatFuturesOrderFee(
          order: order,
          fallbackText: '${order.totalFee} USDT',
        ),
        '0.0400 USDT',
      );
    });
  }

  for (final amount in ['0', '-0.00100']) {
    test('零值和负值只按非 null 条件展示：$amount', () {
      expect(
        formatFuturesFee(
          fallbackText: '0.03 USDT',
          deductFee: amount,
          deductCoin: 'msx',
        ),
        '$amount MSX',
      );
    });
  }

  test('数值类型抵扣金额可解析为展示文本', () {
    final trade = MSXJCFuturesTradeInfo.fromJson({
      'deductFee': 0,
      'deductCoin': 'msx',
    });
    final order = MSXFuturesOrderModel.fromMap({
      'totalDeductFee': 0,
      'deductFee': 0,
      'deductCoin': 'msx',
    });

    expect(trade.deductFee, '0');
    expect(order.totalDeductFee, '0');
    expect(order.deductFee, '0');
  });
}
