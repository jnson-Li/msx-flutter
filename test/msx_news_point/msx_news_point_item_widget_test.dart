import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_item_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_skeleton_widget.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';

Widget _wrapWithTheme(Widget child) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      home: Scaffold(
        body: child,
      ),
    ),
  );
}

void main() {
  group('MSXNewsPointItemWidget Tests', () {
    testWidgets('renders title, abstract and reacts to tap', (tester) async {
      bool tapped = false;
      const item = MSXNewsPointArticleItem(
        articleId: 88,
        title: '英伟达财报大超预期',
        abstractText: 'AI算力芯片供不应求...',
        coverImgUrl: null,
        ctime: 1761900000000,
      );

      await tester.pumpWidget(
        _wrapWithTheme(
          MSXNewsPointItemWidget(
            item: item,
            onTap: () {
              tapped = true;
            },
          ),
        ),
      );

      expect(find.text('英伟达财报大超预期'), findsOneWidget);
      expect(find.text('AI算力芯片供不应求...'), findsOneWidget);

      await tester.tap(find.byType(MSXNewsPointItemWidget));
      expect(tapped, isTrue);
    });

    testWidgets('renders skeleton list and detail without crashing',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const MSXNewsPointSkeletonWidget(isDetail: false),
        ),
      );
      expect(find.byType(ListView), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithTheme(
          const MSXNewsPointSkeletonWidget(isDetail: true),
        ),
      );
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });
}
