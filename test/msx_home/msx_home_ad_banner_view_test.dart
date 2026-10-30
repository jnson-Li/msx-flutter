import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_banner_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_ad_banner_view.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _longTitle = 'First Order Follow-up Support for every new futures '
    'trader who joins this month and places the first copy order';
const _longContent = 'First-time orders can enjoy a guarantee reward of up '
    'to 25 USDT. The reward is credited after the order is filled and the '
    'position is held for at least 24 hours, subject to campaign rules.';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // 曝光埋点走原生通道，测试里直接应答，避免 MissingPluginException。
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
  });

  tearDown(Get.reset);

  // 覆盖常见手机宽度，确认长标题/长描述只截断、不溢出。
  // App 根部（msx_app.dart）统一使用 TextScaler.noScaling，测试保持一致。
  for (final width in [320.0, 375.0, 430.0]) {
    testWidgets('长标题和长描述在宽 $width 下截断且不溢出', (tester) async {
      await _mount(tester, width: width);

      expect(tester.takeException(), isNull);

      final card = tester.getRect(find.byKey(MSXHomeAdBannerView.cardKey));
      final title = find.text(_longTitle);
      final content = find.text(_longContent);
      expect(title, findsOneWidget);
      expect(content, findsOneWidget);

      // 标题限 1 行、描述限 2 行，超出部分省略。
      expect(tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
          isTrue);
      expect(tester.renderObject<RenderParagraph>(content).didExceedMaxLines,
          isTrue);

      // 文本区域完整落在卡片内，不被裁切。
      final titleRect = tester.getRect(title);
      final contentRect = tester.getRect(content);
      expect(titleRect.top, greaterThanOrEqualTo(card.top));
      expect(contentRect.bottom, lessThanOrEqualTo(card.bottom));
      expect(titleRect.right, lessThanOrEqualTo(card.right));
      expect(contentRect.right, lessThanOrEqualTo(card.right));

      // 右上角页码胶囊不能压住标题。
      final pager = tester.getRect(find.byKey(MSXHomeAdBannerView.pagerKey));
      expect(pager.overlaps(titleRect), isFalse);

      await _unmount(tester);
    });
  }

  testWidgets('长标题配短描述时不溢出，描述不截断', (tester) async {
    await _mount(
      tester,
      width: 320,
      news: [MSXHomeCardNewsModel(subTitle: _longTitle, content: 'Desc')],
    );

    expect(tester.takeException(), isNull);
    expect(
        tester
            .renderObject<RenderParagraph>(find.text(_longTitle))
            .didExceedMaxLines,
        isTrue);
    expect(
        tester
            .renderObject<RenderParagraph>(find.text('Desc'))
            .didExceedMaxLines,
        isFalse);

    await _unmount(tester);
  });

  testWidgets('标题和描述为空时不报错', (tester) async {
    await _mount(tester, width: 375, news: [MSXHomeCardNewsModel()]);

    expect(tester.takeException(), isNull);
    expect(find.byKey(MSXHomeAdBannerView.cardKey), findsOneWidget);

    await _unmount(tester);
  });

  testWidgets('多条横幅时页码显示 1/2', (tester) async {
    await _mount(
      tester,
      width: 375,
      news: [
        MSXHomeCardNewsModel(subTitle: 'Short', content: 'Desc'),
        MSXHomeCardNewsModel(subTitle: 'Second', content: 'Desc 2'),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('/2'), findsOneWidget);

    await _unmount(tester);
  });
}

Future<void> _mount(
  WidgetTester tester, {
  required double width,
  List<MSXHomeCardNewsModel>? news,
}) async {
  Get.put<MSXHomeBannerController>(
    _FakeBannerController(
      news ??
          [MSXHomeCardNewsModel(subTitle: _longTitle, content: _longContent)],
    ),
    permanent: true,
  );
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      theme: MSXJCThemeData.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: child!,
      ),
      home: const Scaffold(body: MSXHomeAdBannerView()),
    ),
  ));
  await tester.pump();
}

/// 卸载页面，释放轮播自动播放的定时器。
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

/// 不请求网络，直接给出固定的横幅数据。
class _FakeBannerController extends MSXHomeBannerController {
  _FakeBannerController(this._news);

  final List<MSXHomeCardNewsModel> _news;

  @override
  Future<void> loadNewsData({bool forceRefresh = false}) async {
    newsList.assignAll(_news);
    isLoading.value = false;
  }
}
