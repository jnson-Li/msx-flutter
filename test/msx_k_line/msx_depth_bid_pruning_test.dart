import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';

void main() {
  // 倒序插入小数价格，确保裁剪依据数值价格，而非插入顺序或字符串顺序。
  Map<String, String> buildBids(int count) => {
        for (var i = count; i >= 1; i--) '$i.5': '$i',
      };

  group('买盘超限裁剪', () {
    for (final count in [0, 1999]) {
      test('$count 档买盘未达到阈值，买卖盘均保持不变', () {
        final bids = buildBids(count);
        final originalBids = Map<String, String>.from(bids);
        final asks = {'1.5': '10', '3000.5': '20'};
        final originalAsks = Map<String, String>.from(asks);
        final depth = MSX_DepthModel(bids: bids, asks: asks);

        depth.trimExcessBids();

        expect(depth.bids, originalBids);
        expect(depth.asks, originalAsks);
      });
    }

    test('恰好 2000 档时删除最低价 1000 档，同价卖盘不被误删', () {
      final asks = {'1.5': '10', '1000.5': '20', '3000.5': '30'};
      final originalAsks = Map<String, String>.from(asks);
      final depth = MSX_DepthModel(bids: buildBids(2000), asks: asks);

      depth.trimExcessBids();

      expect(depth.bids, {
        for (var i = 1001; i <= 2000; i++) '$i.5': '$i',
      });
      expect(depth.asks, originalAsks);

      // 剩余买盘未达到阈值，再次计算不应继续删除档位。
      depth.trimExcessBids();
      expect(depth.bids.length, 1000);
      expect(depth.bids['2000.5'], '2000');
      expect(depth.asks, originalAsks);
    });

    test('超过 2000 档仍按原策略每次删除 1000 档，保留最佳买价', () {
      final depth = MSX_DepthModel(
        bids: buildBids(3500),
        asks: {'4000.5': '10'},
      );

      depth.trimExcessBids();

      expect(depth.bids, {
        for (var i = 1001; i <= 3500; i++) '$i.5': '$i',
      });
      expect(depth.asks, {'4000.5': '10'});

      depth.trimExcessBids();
      expect(depth.bids, {
        for (var i = 2001; i <= 3500; i++) '$i.5': '$i',
      });
    });
  });
}
