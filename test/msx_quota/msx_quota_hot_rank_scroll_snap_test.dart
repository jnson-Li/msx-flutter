import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_hot_rank_scroll.dart';

void main() {
  group('msxQuotaHotRankShouldSnapInnerPixels', () {
    test('拖动中的极小负位移需要归零', () {
      expect(
        msxQuotaHotRankShouldSnapInnerPixels(
            pixels: -0.0001, userDragging: true),
        isTrue,
      );
      expect(
        msxQuotaHotRankShouldSnapInnerPixels(pixels: -0.9, userDragging: true),
        isTrue,
      );
    });

    test('真实下拉、正位移、零位移和非拖动阶段不处理', () {
      expect(
        msxQuotaHotRankShouldSnapInnerPixels(pixels: -1, userDragging: true),
        isFalse,
      );
      expect(
        msxQuotaHotRankShouldSnapInnerPixels(pixels: -30, userDragging: true),
        isFalse,
      );
      expect(
        msxQuotaHotRankShouldSnapInnerPixels(pixels: 0, userDragging: true),
        isFalse,
      );
      expect(
        msxQuotaHotRankShouldSnapInnerPixels(pixels: 5, userDragging: true),
        isFalse,
      );
      // 松手后的惯性阶段不能改动位置，否则会破坏回弹动画。
      expect(
        msxQuotaHotRankShouldSnapInnerPixels(pixels: -0.5, userDragging: false),
        isFalse,
      );
    });
  });
}
