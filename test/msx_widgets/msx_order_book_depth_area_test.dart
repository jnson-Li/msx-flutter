import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_order_book_depth_area.dart';

void main() {
  testWidgets('宽盘口买卖盘并排占满各自宽度，每侧按实际高度显示完整档位', (tester) async {
    for (final both in [true, false]) {
      var asks = 0;
      var bids = 0;
      Widget rows(String side, int count) => SizedBox(
        key: ValueKey(side),
        width: double.infinity,
        height: count * 20,
        child: Column(
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(height: 20, child: Text('$side-$i')),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 500,
              height: 300,
              child: MSXOrderBookDepthArea(
                sideBySide: true,
                showAsks: both,
                bidHeader: const SizedBox(height: 20),
                askHeader: const SizedBox(height: 20),
                ticker: const SizedBox(key: ValueKey('ticker'), height: 40),
                askBuilder: (count) {
                  asks = count;
                  return rows('asks', count);
                },
                bidBuilder: (count) {
                  bids = count;
                  return rows('bids', count);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final bid = tester.getRect(find.byKey(const ValueKey('bids')));
      expect(bid.width, both ? 242 : 500);
      if (both) {
        final ask = tester.getRect(find.byKey(const ValueKey('asks')));
        expect(ask.width, 242);
        expect(ask.left - bid.right, 16);
        expect(ask.top, bid.top);
        expect(asks, 12);
        expect(bids, 12);
        expect(
          bid.bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byKey(const ValueKey('ticker'))).top,
          ),
        );
      } else {
        expect(bids, 13);
      }
      expect(tester.takeException(), isNull);
    }
  });

  // 现货旧算法在 402px 时排入 14 档：280 + 38 + 56 + 30 = 404，
  // 恰好溢出 2px；验证实际约束、增高后的面板及单双边切换均只显示完整行。
  for (final mode in ['both', 'asks', 'bids']) {
    testWidgets('盘口 $mode 在临界高度及高度更新后不溢出', (tester) async {
      for (final height in [402.0, 438.0, 440.0, 404.0, 143.0]) {
        final counts = <String, int>{};
        Widget rows(String side, int count) {
          counts[side] = count;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
              count,
              (index) => SizedBox(
                key: ValueKey('$side-$index'),
                height: 20,
                child: Text('$side $index'),
              ),
            ),
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 160,
                height: height,
                child: Column(
                  children: [
                    const SizedBox(height: 38),
                    Expanded(
                      child: MSXOrderBookDepthArea(
                        ticker: const SizedBox(
                          key: ValueKey('ticker'),
                          height: 56,
                        ),
                        askBuilder: (count) => rows('asks', count),
                        bidBuilder: (count) => rows('bids', count),
                        showAsks: mode != 'bids',
                        showBids: mode != 'asks',
                      ),
                    ),
                    const SizedBox(key: ValueKey('footer'), height: 30),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        final expectedCount = ((height - 124) / (mode == 'both' ? 40 : 20))
            .floor();
        expect(counts.values, everyElement(expectedCount));
        expect(counts.length, mode == 'both' ? 2 : 1);
        expect(
          tester.getRect(find.byKey(const ValueKey('footer'))).bottom,
          height,
        );
        for (final side in counts.keys) {
          if (counts[side]! == 0) continue;
          final last = tester.getRect(
            find.byKey(ValueKey('$side-${counts[side]! - 1}')),
          );
          expect(last.height, 20);
          expect(last.bottom, lessThanOrEqualTo(height - 30));
        }
      }
    });
  }

  testWidgets('价格区真实高度增加时自动减少档位', (tester) async {
    var count = -1;
    for (final tickerHeight in [56.0, 76.0, 96.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            height: 334,
            child: Center(
              child: SizedBox(
                height: 334,
                child: MSXOrderBookDepthArea(
                  ticker: SizedBox(height: tickerHeight),
                  askBuilder: (value) {
                    count = value;
                    return SizedBox(height: value * 20.0);
                  },
                  bidBuilder: (value) => SizedBox(height: value * 20.0),
                ),
              ),
            ),
          ),
        ),
      );
      expect(count, ((334 - tickerHeight) / 40).floor());
      expect(tester.takeException(), isNull);
    }
  });
}
