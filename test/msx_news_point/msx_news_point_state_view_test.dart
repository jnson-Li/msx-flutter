import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_state_view.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import 'news_point_test_utils.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  group('MSXNewsPointStateView.error', () {
    testWidgets('中文环境下展示网络错误插画、标题、副标题与刷新按钮', (tester) async {
      var retryClicked = false;
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(
          Builder(builder: (context) {
            return MSXNewsPointStateView.error(
              context,
              onRetry: () => retryClicked = true,
            );
          }),
          locale: const Locale('zh', 'CN'),
        ),
      );

      // 图标为网络错误 SVG 插画
      final svgFinder = find.byType(SvgPicture);
      expect(svgFinder, findsOneWidget);
      final svg = tester.widget<SvgPicture>(svgFinder);
      expect(
        (svg.bytesLoader as dynamic).assetName,
        'assets/images/empty/network.svg',
      );

      // 主标题与副标题
      expect(find.byKey(MSXNewsPointStateView.titleKey), findsOneWidget);
      expect(find.text('数据加载失败'), findsOneWidget);
      expect(find.byKey(MSXNewsPointStateView.messageKey), findsOneWidget);
      expect(find.text('请检查网络后重试'), findsOneWidget);

      // 刷新按钮及点击重试
      expect(find.byKey(MSXNewsPointStateView.buttonKey), findsOneWidget);
      expect(find.text('刷新'), findsOneWidget);
      await tester.tap(find.byKey(MSXNewsPointStateView.buttonKey));
      await tester.pump();
      expect(retryClicked, isTrue);
    });

    testWidgets('英文环境下展示多语言文案及重试按钮', (tester) async {
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(
          Builder(builder: (context) {
            return MSXNewsPointStateView.error(
              context,
              onRetry: () {},
            );
          }),
          locale: const Locale('en'),
        ),
      );

      expect(find.text('Failed to load data'), findsOneWidget);
      expect(find.text('Check the network and try again'), findsOneWidget);
      expect(find.text('Reload'), findsOneWidget);
    });

    testWidgets('支持自定义标题、说明与按钮文案', (tester) async {
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(
          Builder(builder: (context) {
            return MSXNewsPointStateView.error(
              context,
              title: '自定义错误',
              message: '自定义详情说明',
              buttonLabel: '立即重新加载',
              onRetry: () {},
            );
          }),
          locale: const Locale('zh', 'CN'),
        ),
      );

      expect(find.text('自定义错误'), findsOneWidget);
      expect(find.text('自定义详情说明'), findsOneWidget);
      expect(find.text('立即重新加载'), findsOneWidget);
    });
  });

  group('MSXNewsPointStateView.empty', () {
    testWidgets('中文默认展示暂无数据插画与文案，无按钮', (tester) async {
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(
          Builder(builder: (context) {
            return MSXNewsPointStateView.empty(context);
          }),
          locale: const Locale('zh', 'CN'),
        ),
      );

      // 图标为 order.svg 折角文档插画
      final svgFinder = find.byType(SvgPicture);
      expect(svgFinder, findsOneWidget);
      final svg = tester.widget<SvgPicture>(svgFinder);
      expect(
        (svg.bytesLoader as dynamic).assetName,
        'assets/images/empty/order.svg',
      );

      // 默认「暂无数据」
      expect(find.text('暂无数据'), findsOneWidget);
      expect(find.byKey(MSXNewsPointStateView.titleKey), findsNothing);
      expect(find.byKey(MSXNewsPointStateView.buttonKey), findsNothing);
    });

    testWidgets('英文默认展示 No Data', (tester) async {
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(
          Builder(builder: (context) {
            return MSXNewsPointStateView.empty(context);
          }),
          locale: const Locale('en'),
        ),
      );

      expect(find.text('No Data'), findsOneWidget);
    });

    testWidgets('传入自定义 message 时正确显示，如暂无快讯', (tester) async {
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(
          Builder(builder: (context) {
            return MSXNewsPointStateView.empty(
              context,
              message: '暂无快讯',
            );
          }),
          locale: const Locale('zh', 'CN'),
        ),
      );

      expect(find.text('暂无快讯'), findsOneWidget);
      expect(find.byKey(MSXNewsPointStateView.buttonKey), findsNothing);
    });
  });

  group('MSXNewsPointStateView 基础构造函数', () {
    testWidgets('兼容自定义 icon 与重试按钮', (tester) async {
      await pumpNewsPointApp(
        tester,
        wrapNewsPointTestApp(
          const MSXNewsPointStateView(
            message: 'Fallback Icon Test',
            icon: Icons.ac_unit,
          ),
          locale: const Locale('en'),
        ),
      );

      expect(find.byIcon(Icons.ac_unit), findsOneWidget);
      expect(find.text('Fallback Icon Test'), findsOneWidget);
      expect(find.byType(MSXGeneralButton), findsNothing);
    });
  });
}
