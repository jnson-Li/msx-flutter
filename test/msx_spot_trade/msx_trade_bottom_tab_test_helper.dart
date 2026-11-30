import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

Finder findTradeBottomTab(String title, [int? count]) {
  return find.byWidgetPredicate((widget) {
    if (widget is! Tab) return false;
    final tabFinder = find.byWidget(widget);
    final hasTitle = find
        .descendant(of: tabFinder, matching: find.text(title))
        .evaluate()
        .isNotEmpty;
    if (!hasTitle) return false;
    if (count == null) {
      return find
          .descendant(of: tabFinder, matching: find.textContaining('('))
          .evaluate()
          .isEmpty;
    }
    return find
        .descendant(of: tabFinder, matching: find.text('($count)'))
        .evaluate()
        .isNotEmpty;
  });
}

Future<void> verifyTradeBottomTabLayout(
  WidgetTester tester, {
  required Widget barWidget,
  required String firstTitle,
  required int firstCount,
  required String secondTitle,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: barWidget),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);

  final firstTab = findTradeBottomTab(firstTitle, firstCount);
  final secondTab = findTradeBottomTab(secondTitle);
  expect(firstTab, findsOneWidget);
  expect(secondTab, findsOneWidget);

  final firstTitleFinder = find.descendant(
    of: firstTab,
    matching: find.text(firstTitle),
  );
  final countFinder = find.descendant(
    of: firstTab,
    matching: find.text('($firstCount)'),
  );
  final secondTitleFinder = find.descendant(
    of: secondTab,
    matching: find.text(secondTitle),
  );

  final firstTitleRect = tester.getRect(firstTitleFinder);
  final countRect = tester.getRect(countFinder);
  final secondTitleRect = tester.getRect(secondTitleFinder);
  final firstTabRect = tester.getRect(firstTab);
  final secondTabRect = tester.getRect(secondTab);
  final tabBarFinder = find.byType(TabBar);
  final tabBarRect = tester.getRect(tabBarFinder);
  final barContainerRect = tester.getRect(
    find.ancestor(of: tabBarFinder, matching: find.byType(Container)).first,
  );

  // 外层容器总高度 40（含 0.5px 底边线），Tab 栏文字底部对齐，标题与括号间距 2px，距离 3px 下划线上沿 6px（距 TabBar 底边 9px）
  expect(barContainerRect.height, 40.0);
  expect(tabBarRect.height, 39.5);
  expect(countRect.left - firstTitleRect.right, closeTo(2.0, 0.1));
  expect(firstTitleRect.bottom, closeTo(countRect.bottom, 0.1));
  expect(firstTabRect.bottom - firstTitleRect.bottom, closeTo(6.0, 0.5));
  expect(secondTabRect.bottom - secondTitleRect.bottom, closeTo(6.0, 0.5));
  expect(tabBarRect.bottom - firstTitleRect.bottom, closeTo(9.0, 0.5));
  expect(firstTitleRect.bottom, closeTo(secondTitleRect.bottom, 0.1));

  final tabBar = tester.widget<TabBar>(tabBarFinder);
  expect(tabBar.indicatorWeight, 3);
  expect(tabBar.labelStyle?.fontSize, 14);
  expect(tabBar.labelStyle?.fontWeight, FontWeight.w500);
  expect(tabBar.unselectedLabelStyle?.fontSize, 14);
  expect(tabBar.unselectedLabelStyle?.fontWeight, FontWeight.w500);

  final titleStyle =
      DefaultTextStyle.of(tester.element(firstTitleFinder)).style;
  expect(titleStyle.fontSize, 14);
  expect(titleStyle.fontWeight, FontWeight.w500);

  // 右侧订单记录图标底边与文字底边对齐
  final historyIcon = find.byWidgetPredicate((widget) {
    if (widget is! SvgPicture) return false;
    final loader = widget.bytesLoader;
    return loader is SvgAssetLoader &&
        loader.assetName == MsximageAsset.assetSvgMsxSpotOrder;
  });
  expect(historyIcon, findsOneWidget);
  final iconRect = tester.getRect(historyIcon);
  expect(iconRect.bottom, closeTo(firstTitleRect.bottom, 0.5));
}
