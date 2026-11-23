import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  const double screenWidth = 390;
  const double rightInset = 16;

  Widget createSubject(MSXJCAppBar appBar) {
    return MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        theme: MSXJCThemeData.light,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          appBar: appBar,
          body: const SizedBox.expand(),
        ),
      ),
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(screenWidth, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('title 为空字符串且存在右侧 action 时，返回按钮与分享按钮不重叠', (tester) async {
    configureViewport(tester);
    await tester.pumpWidget(
      createSubject(
        const MSXJCAppBar(
          title: '',
          actions: [
            SizedBox(key: Key('share-action'), width: 40, height: 40),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final backFinder = find.descendant(
      of: find.byType(MSXJCAppBar),
      matching: find.byType(SvgPicture),
    );
    final shareFinder = find.byKey(const Key('share-action'));

    expect(backFinder, findsOneWidget);
    expect(shareFinder, findsOneWidget);

    final backRect = tester.getRect(backFinder);
    final shareRect = tester.getRect(shareFinder);

    expect(shareRect.right, screenWidth - rightInset);
    expect(backRect.overlaps(shareRect), isFalse);
    expect(shareRect.left, greaterThan(backRect.right));
  });

  testWidgets('title 为 null 且存在右侧 action 时，action 固定在右上角不重叠', (tester) async {
    configureViewport(tester);
    await tester.pumpWidget(
      createSubject(
        const MSXJCAppBar(
          actions: [
            SizedBox(key: Key('share-action'), width: 40, height: 40),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final backFinder = find.descendant(
      of: find.byType(MSXJCAppBar),
      matching: find.byType(SvgPicture),
    );
    final shareFinder = find.byKey(const Key('share-action'));

    expect(backFinder, findsOneWidget);
    expect(shareFinder, findsOneWidget);

    final backRect = tester.getRect(backFinder);
    final shareRect = tester.getRect(shareFinder);

    expect(shareRect.right, screenWidth - rightInset);
    expect(backRect.overlaps(shareRect), isFalse);
    expect(shareRect.left, greaterThan(backRect.right));
  });

  testWidgets('title 非空且存在右侧 action 时，返回、标题与 action 各自对齐不重叠', (tester) async {
    configureViewport(tester);
    await tester.pumpWidget(
      createSubject(
        const MSXJCAppBar(
          title: 'Help Center',
          actions: [
            SizedBox(key: Key('share-action'), width: 40, height: 40),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final backFinder = find.descendant(
      of: find.byType(MSXJCAppBar),
      matching: find.byType(SvgPicture),
    );
    final titleFinder = find.text('Help Center');
    final shareFinder = find.byKey(const Key('share-action'));

    expect(backFinder, findsOneWidget);
    expect(titleFinder, findsOneWidget);
    expect(shareFinder, findsOneWidget);

    final backRect = tester.getRect(backFinder);
    final titleRect = tester.getRect(titleFinder);
    final shareRect = tester.getRect(shareFinder);

    expect(shareRect.right, screenWidth - rightInset);
    expect(backRect.overlaps(titleRect), isFalse);
    expect(titleRect.overlaps(shareRect), isFalse);
    expect(backRect.overlaps(shareRect), isFalse);
  });

  testWidgets('backIconShow 为 false 且无标题时，右侧 action 仍在右上角不被裁剪', (tester) async {
    configureViewport(tester);
    await tester.pumpWidget(
      createSubject(
        const MSXJCAppBar(
          backIconShow: false,
          title: '',
          actions: [
            SizedBox(key: Key('share-action'), width: 40, height: 40),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final backFinder = find.descendant(
      of: find.byType(MSXJCAppBar),
      matching: find.byType(SvgPicture),
    );
    final shareFinder = find.byKey(const Key('share-action'));

    expect(backFinder, findsNothing);
    expect(shareFinder, findsOneWidget);

    final shareRect = tester.getRect(shareFinder);
    expect(shareRect.right, screenWidth - rightInset);
  });
}
