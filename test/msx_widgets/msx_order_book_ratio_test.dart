import 'package:flutter/material.dart';
import 'package:rational/rational.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_order_book_depth_area.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_widgets/msx_order_book_ratio.dart';

void main() {
  Rational r(String raw) => Rational.parse(raw);
  group('双侧原始挂单数量占比', () {
    test('按数量而非档位个数统计，双侧分别取前20档', () {
      expect(orderBookBidRatio(['64'], ['36']), r('0.64'));
      expect(orderBookBidRatio(['30'], ['20', '50']), r('0.3'));
      expect(
          orderBookBidRatio(
              [...List.filled(20, '1'), '1000'], List.filled(20, '1')),
          r('0.5'));
    });

    test('空盘口、零数量、非法和单边挂单', () {
      expect(orderBookBidRatio([], []), isNull);
      expect(
          orderBookBidRatio(['0', null, '--', '-1', 'NaN', 'Infinity'], ['0']),
          isNull);
      expect(orderBookBidRatio(['10'], []), Rational.one);
      expect(orderBookBidRatio([], ['10']), Rational.zero);
      expect(orderBookBidRatio(['bad', '10'], ['-10', '30']), r('0.25'));
    });

    test('Decimal 保留小数精度且不会因大数求和溢出', () {
      expect(
          orderBookBidRatio(
              ['0.000000000000000000000001'], ['0.000000000000000000000003']),
          r('0.25'));
      final tiny = '0.${'0' * 100}1';
      expect(orderBookBidRatio([tiny], ['1']), greaterThan(Rational.zero));
      expect(orderBookBidRatio(['1'], [tiny]), lessThan(Rational.one));
      final huge = '1${'0' * 310}';
      expect(orderBookBidRatio([huge, huge], [huge, huge]), r('0.5'));
    });

    test('百分比直接按原始十进制比例缩放，兼容两位小数截断', () {
      expect(orderBookPercentText(r('0.58'), fractionDigits: 2, truncate: true),
          '58.00%');
      expect(
          orderBookPercentText(r('0.589999'),
              fractionDigits: 2, truncate: true),
          '58.99%');
      expect(orderBookPercentText(r('0.145')), '15%');
      expect(
          orderBookPercentText(Rational(BigInt.one, BigInt.from(3)),
              fractionDigits: 2),
          '33.33%');
      expect(() => orderBookPercentText(r('0.58'), fractionDigits: -1),
          throwsArgumentError);
    });

    test('普通及RWA合约四种单位换算后原始占比保持不变，兼容缺少行情', () async {
      // 使用实际合约换算验证面值 0.001、两侧不同杠杆的成本展示，
      // 比例取换算前的张数；金额未知时也不依赖展示值或最新价。
      for (final market in [
        MSXKlineMarketType.uType,
        MSXKlineMarketType.rwaFutures
      ]) {
        for (final unit in [
          MSXUnitType.cont,
          MSXUnitType.amount,
          MSXUnitType.nominalValue,
          MSXUnitType.costValue
        ]) {
          for (final price in <String?>['350', null]) {
            final bids = [
              MSXDepthItemModel(
                  price: price, amount: '1000', amountDecimal: '1000')
            ];
            final asks = [
              MSXDepthItemModel(
                  price: price, amount: '3000', amountDecimal: '3000')
            ];
            final result = await MSXJCFuturesWSHelper().recalculateDepthAmount(
              MSXJCDepthComputeMessage(
                marketType: market,
                currentPrice: price,
                futuresMarketConfig:
                    MSXFuturesSymbolModel.fromMap({'contractSize': '0.001'})
                      ..quoteCoinDisplayPrecision = 4
                      ..baseCoinDisplayPrecision = 8,
                bids: bids,
                asks: asks,
                futuresUnitType: unit,
                bidLeverage: 20,
                askLeverage: 10,
                isChineseLang: false,
                isChineseSimple: false,
                mGroupingSeparator: ',',
                mDecimalSeparator: '.',
              ),
            );
            expect(
                orderBookBidRatio(bids.map((e) => e.amountDecimal),
                    asks.map((e) => e.amountDecimal)),
                r('0.25'));
            final buy = (result[0] as List<MSXDepthItemModel>).single;
            final sell = (result[1] as List<MSXDepthItemModel>).single;
            if (unit == MSXUnitType.costValue && price != null) {
              expect(buy.showAmount, '17.5');
              expect(sell.showAmount, '105');
            }
            if (price == null &&
                (unit == MSXUnitType.costValue ||
                    unit == MSXUnitType.nominalValue)) {
              expect(buy.showAmount, '--');
              expect(sell.showAmount, '--');
            }
          }
        }
      }
    });
  });

  Widget ratio(Rational? rate, {bool reverse = false}) => MSXOrderBookRatio(
        bidRatio: rate,
        buyColor: reverse ? Colors.red : Colors.green,
        sellColor: reverse ? Colors.green : Colors.red,
        buyLabel: '买盘',
        sellLabel: '卖盘',
      );

  testWidgets('比例更新、互补取整、极端值、空数据及涨跌色反转', (tester) async {
    // 同一组件依次接收快照、推送、切换交易对后的空数据，验证不会残留旧比例。
    for (final entry in <Rational?, List<String>>{
      r('0.64'): ['64%', '36%'],
      r('0.505'): ['51%', '49%'],
      Rational.one: ['100%', '0%'],
      Rational.zero: ['0%', '100%'],
      r('0.001'): ['<1%', '>99%'],
      r('0.999'): ['>99%', '<1%'],
      null: [],
    }.entries) {
      await tester.pumpWidget(MaterialApp(
        home: Center(child: SizedBox(width: 125, child: ratio(entry.key))),
      ));
      for (final text in entry.value.toSet()) {
        expect(find.text(text),
            findsNWidgets(entry.value.where((v) => v == text).length));
      }
      if (entry.value.isEmpty) {
        final content = find.descendant(
            of: find.byType(MSXOrderBookRatio), matching: find.byType(Text));
        expect(content, findsNothing);
      }
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(MaterialApp(
      home: Center(
          child: SizedBox(width: 125, child: ratio(r('0.64'), reverse: true))),
    ));
    expect(tester.widget<Text>(find.text('64%')).style!.color, Colors.red);
    expect(tester.widget<Text>(find.text('36%')).style!.color, Colors.green);
  });

  testWidgets('无数据隐藏文字、灰条及语义，恢复数据后精度栏位置保持不变', (tester) async {
    // 模拟加载、数据到达及切换交易对；空占位与真实占比等高，避免盘口和底栏跳动。
    Rect? footerRect;
    for (final rate in <Rational?>[
      null,
      r('0.64'),
      null,
      Rational.zero,
      Rational.one,
    ]) {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 125,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ratio(rate),
                const SizedBox(key: ValueKey('precision-footer'), height: 30),
              ],
            ),
          ),
        ),
      ));
      final ratioFinder = find.byType(MSXOrderBookRatio);
      expect(tester.getSize(ratioFinder).height, 22);
      final currentFooter =
          tester.getRect(find.byKey(const ValueKey('precision-footer')));
      footerRect ??= currentFooter;
      expect(currentFooter, footerRect);
      if (rate == null) {
        expect(find.descendant(of: ratioFinder, matching: find.byType(Text)),
            findsNothing);
        expect(
            find.descendant(of: ratioFinder, matching: find.byType(ColoredBox)),
            findsNothing);
        expect(
            find.descendant(of: ratioFinder, matching: find.byType(Semantics)),
            findsNothing);
      } else {
        expect(find.descendant(of: ratioFinder, matching: find.byType(Text)),
            findsNWidgets(2));
        expect(
            find.descendant(of: ratioFinder, matching: find.byType(ColoredBox)),
            findsWidgets);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('原始数量计算到百分比展示不受浮点半值误差影响', (tester) async {
    // 14.5% 的二进制浮点乘法可能落到 14.499…；高精度半值两侧也不能提前舍入。
    for (final input in [
      ['145', '855', '15%', '85%'],
      ['0.58', '0.42', '58%', '42%'],
      [
        '0.004999999999999999999999',
        '0.995000000000000000000001',
        '<1%',
        '>99%'
      ],
      ['0.994999999999999999999999', '0.005000000000000000000001', '99%', '1%'],
    ]) {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox(
            width: 125,
            child: ratio(orderBookBidRatio([input[0]], [input[1]])),
          ),
        ),
      ));
      expect(find.text(input[2]), findsOneWidget);
      expect(find.text(input[3]), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('深浅主题、窄屏、大字体和RTL保持左买右卖且不溢出', (tester) async {
    for (final width in [80.0, 125.0, 160.0]) {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Center(
                  child: SizedBox(width: width, child: ratio(r('0.64')))),
            ),
          ),
        ));
        expect(tester.takeException(), isNull);
        expect(tester.getCenter(find.text('64%')).dx,
            lessThan(tester.getCenter(find.text('36%')).dx));
      }
    }
  });

  for (final mode in ['both', 'asks', 'bids']) {
    testWidgets('比例条预留高度后 $mode 盘口仅显示完整行', (tester) async {
      for (final height in [143.0, 402.0, 440.0]) {
        final counts = <int>[];
        Widget rows(int count) {
          counts.add(count);
          return SizedBox(height: count * 20.0);
        }

        await tester.pumpWidget(MaterialApp(
          home: Center(
            child: SizedBox(
              height: height,
              width: 125,
              child: Column(children: [
                const SizedBox(height: 38),
                Expanded(
                  child: MSXOrderBookDepthArea(
                    ticker: const SizedBox(height: 40),
                    askBuilder: rows,
                    bidBuilder: rows,
                    showAsks: mode != 'bids',
                    showBids: mode != 'asks',
                  ),
                ),
                ratio(r('0.64')),
                const SizedBox(height: 30),
              ]),
            ),
          ),
        ));
        expect(tester.takeException(), isNull);
        expect(
            counts,
            everyElement(
                ((height - 130) / (mode == 'both' ? 40 : 20)).floor()));
      }
    });
  }
}
