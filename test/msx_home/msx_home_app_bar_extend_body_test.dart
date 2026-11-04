import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_un_login_top_view.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_card_widget.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  Widget createSubject({EdgeInsets mediaQueryPadding = EdgeInsets.zero}) {
    return MaterialApp(
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(padding: mediaQueryPadding),
        child: const Scaffold(
          body: SingleChildScrollView(
            child: MSXHomeUnLoginTopView(),
          ),
        ),
      ),
    );
  }

  testWidgets('未登录顶部礼盒图片固定从顶部8px开始布局，不因状态栏高度重复偏移', (tester) async {
    // 模拟带有状态栏高度 59 的设备
    await tester.pumpWidget(createSubject(
      mediaQueryPadding: const EdgeInsets.only(top: 59),
    ));
    await tester.pump();

    final imageFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/msxImage/msx_home_unlogin_gift_static.png',
    );
    expect(imageFinder, findsOneWidget);

    final positionedFinder = find.ancestor(
      of: imageFinder,
      matching: find.byType(Positioned),
    );
    expect(positionedFinder, findsWidgets);

    final positioned = tester.widget<Positioned>(positionedFinder.first);
    expect(positioned.top, 8.0);
  });

  testWidgets('未登录顶部 Stack 高度为 336 紧凑尺寸', (tester) async {
    await tester.pumpWidget(createSubject());
    await tester.pump();

    final sizedBoxFinder = find.descendant(
      of: find.byType(MSXHomeUnLoginTopView),
      matching: find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.height == 336.0,
      ),
    );
    expect(sizedBoxFinder, findsOneWidget);
  });

  testWidgets('首页卡片分发正常加载 MSXHomeUnLoginTopView', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (context) {
        final card = MSXHomeCardWidget(
          card: MSXHomeCardModel(
            id: 'unlogin_gift',
            type: MSXHomeCardType.unLoginGift,
          ),
        );
        final result = card.build(context) as RepaintBoundary;
        expect(result.child, isA<MSXHomeUnLoginTopView>());
        return const SizedBox.shrink();
      }),
    ));
  });
}
