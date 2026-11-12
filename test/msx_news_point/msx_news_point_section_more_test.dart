import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_news_point/views/msx_news_point_page.dart';

void main() {
  group('msxNewsPointSectionShowsMore', () {
    test('featured section hides More', () {
      expect(
        msxNewsPointSectionShowsMore(MSXNewsPointSectionConfig.featured),
        isFalse,
      );
    });

    test('market news and other sections keep More', () {
      expect(
        msxNewsPointSectionShowsMore(MSXNewsPointSectionConfig.marketNews),
        isTrue,
      );
      expect(
        msxNewsPointSectionShowsMore(MSXNewsPointSectionConfig.fallback),
        isTrue,
      );
    });
  });
}
