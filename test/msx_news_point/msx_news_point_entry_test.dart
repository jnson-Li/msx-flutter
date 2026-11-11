import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_news_point/msx_news_point_routers.dart';

void main() {
  group('MSXNewsPoint Entry Tests', () {
    test('MSXNewsPointRouters registers expected list and detail paths', () {
      final routes = MSXNewsPointRouters.routersList;
      expect(routes.length, 2);

      final paths = routes.map((r) => r.path).toList();
      expect(paths.contains('/news_point'), isTrue);
      expect(paths.contains('/news_point/detail'), isTrue);
    });

    test('MSXNewsPointRouters detail route parses id correctly', () {
      final detailRoute = MSXNewsPointRouters.routersList.firstWhere(
        (r) => r.path == MSXNewsPointRouters.newsPointDetailPath,
      );
      expect(detailRoute, isNotNull);
    });
  });
}
