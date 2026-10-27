import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_depth_progress.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_depth_type_dialog.dart';

/// 构造一档盘口数据，缺省的一侧表示该档没有挂单
MSXDepthItemWidgetModel level(int index, {String? bid, String? ask}) =>
    MSXDepthItemWidgetModel(
      index: index,
      bid: bid == null ? null : MSXDepthItemModel(amount: bid),
      ask: ask == null ? null : MSXDepthItemModel(amount: ask),
    );

void main() {
  group('depthBidProportion', () {
    test('按买卖数量之和计算买盘占比', () {
      expect(depthBidProportion([level(0, bid: '30', ask: '70')]), 0.3);
    });

    test('默认只统计前 20 档，更深的档位不影响占比', () {
      final items = [
        for (var i = 0; i < 20; i++) level(i, bid: '1', ask: '1'),
        level(20, bid: '1000'),
      ];
      expect(depthBidProportion(items), 0.5);
    });

    test('缺失一侧挂单时该侧按 0 计入', () {
      expect(depthBidProportion([level(0, bid: '10')]), 1.0);
      expect(depthBidProportion([level(0, ask: '10')]), 0.0);
    });

    test('两侧都没有挂单时返回 null，供调用方隐藏占比条', () {
      expect(depthBidProportion([level(0, bid: '0', ask: '0')]), isNull);
      expect(depthBidProportion(const []), isNull);
    });

    test('非法数量按 0 处理，不影响其他档位的占比', () {
      final rate = depthBidProportion([
        level(0, bid: '--', ask: '50'),
        level(1, bid: '50', ask: '--'),
      ]);
      expect(rate, 0.5);
    });
  });

  group('depthProportionFlex', () {
    test('占比换算为百分比权重', () {
      expect(depthProportionFlex(0.64), 64);
    });

    test('占比为 0 的一侧仍保留 1 份权重，避免 flex 取到 0', () {
      expect(depthProportionFlex(0), 1);
    });

    test('占比为 1 时取满权重', () {
      expect(depthProportionFlex(1), 100);
    });
  });

  group('depthProportionPercentText', () {
    test('占比按整数百分比展示', () {
      expect(depthProportionPercentText(0.6432), '64%');
      expect(depthProportionPercentText(0.36), '36%');
      expect(depthProportionPercentText(0), '0%');
    });
  });

  group('depthAmountCurrency', () {
    test('按基础币统计时取 base', () {
      expect(
          depthAmountCurrency(
              depthType: MSXDepthType.countBase,
              baseCurrency: 'BTC',
              quoteCurrency: 'USDT'),
          'BTC');
      expect(
          depthAmountCurrency(
              depthType: MSXDepthType.accumulateBase,
              baseCurrency: 'BTC',
              quoteCurrency: 'USDT'),
          'BTC');
    });

    test('按计价币统计时取 quote', () {
      expect(
          depthAmountCurrency(
              depthType: MSXDepthType.countQuote,
              baseCurrency: 'BTC',
              quoteCurrency: 'USDT'),
          'USDT');
      expect(
          depthAmountCurrency(
              depthType: MSXDepthType.accumulateQuote,
              baseCurrency: 'BTC',
              quoteCurrency: 'USDT'),
          'USDT');
    });
  });

  group('msxDepthBookSideTitle', () {
    test('买盘在左时表头是买盘和卖盘', () {
      expect(
        msxDepthBookSideTitle(
          sellOnLeft: false,
          isLeft: true,
          buyLabel: '买盘',
          sellLabel: '卖盘',
        ),
        '买盘',
      );
      expect(
        msxDepthBookSideTitle(
          sellOnLeft: false,
          isLeft: false,
          buyLabel: '买盘',
          sellLabel: '卖盘',
        ),
        '卖盘',
      );
      expect(
        msxDepthBookSideTitle(
          sellOnLeft: false,
          isLeft: true,
          buyLabel: '买盘',
          sellLabel: '卖盘',
          unit: 'AAPL.M',
        ),
        '买盘(AAPL.M)',
      );
      expect(
        msxDepthBookSideTitle(
          sellOnLeft: false,
          isLeft: false,
          buyLabel: '买盘',
          sellLabel: '卖盘',
          unit: 'AAPL.M',
        ),
        '卖盘(AAPL.M)',
      );
    });
  });

  group('msxDepthProportionSideText', () {
    test('卖盘在左时左边带卖盘，买盘在左时左边带买盘', () {
      final spot = msxDepthProportionSideText(
        sellOnLeft: true,
        buyLabel: '买盘',
        sellLabel: '卖盘',
        bidPercent: '62%',
        askPercent: '37%',
      );
      final futures = msxDepthProportionSideText(
        sellOnLeft: false,
        buyLabel: '买盘',
        sellLabel: '卖盘',
        bidPercent: '50.72%',
        askPercent: '49.27%',
      );

      expect(spot.left, '卖盘 37%');
      expect(spot.right, '62% 买盘');
      expect(futures.left, '买盘 50.72%');
      expect(futures.right, '49.27% 卖盘');
    });
  });

  group('msxDepthShowsProportion', () {
    test('RWA 现货、现货和合约展示占比，链上不展示', () {
      expect(msxDepthShowsProportion(MSXKlineMarketType.stock), isTrue);
      expect(msxDepthShowsProportion(MSXKlineMarketType.spot), isTrue);
      expect(msxDepthShowsProportion(MSXKlineMarketType.rwaFutures), isTrue);
      expect(msxDepthShowsProportion(MSXKlineMarketType.uType), isTrue);
      expect(msxDepthShowsProportion(MSXKlineMarketType.onChainType), isFalse);
    });
  });

  group('depthItemAmount', () {
    test('优先使用不带分隔符的十进制字符串', () {
      expect(
          depthItemAmount(
              MSXDepthItemModel(amount: '1,5', amountDecimal: '15')),
          15);
    });

    test('数量缺失、非法或非正数时按 0 处理', () {
      expect(depthItemAmount(null), 0);
      expect(depthItemAmount(MSXDepthItemModel(amount: '--')), 0);
      expect(depthItemAmount(MSXDepthItemModel(amount: '0')), 0);
      expect(depthItemAmount(MSXDepthItemModel(amount: '-1')), 0);
    });

    test('柱宽仍按该侧最大数量归一化', () {
      final items = [
        MSXDepthItemModel(amount: '10'),
        MSXDepthItemModel(amount: '5'),
      ];
      final maxAmount = maxDepthAmount(items);
      expect(maxAmount, 10);
      expect(depthAmountProgress(items[0], maxAmount), 1.0);
      expect(depthAmountProgress(items[1], maxAmount), 0.5);
    });
  });
}
