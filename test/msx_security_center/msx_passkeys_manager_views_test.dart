import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkeys_manager_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_item_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_open_tip_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 覆盖通行密钥管理页拆分出的两个子 widget 形态：
/// 1. 空列表子 widget 整页只展示开通引导（无关闭按钮）；
/// 2. 列表子 widget 展示骨架屏/条目，并带底部「新增」按钮。
void main() {
  setUp(() async {
    // l10n 走 mock 数据，避免测试请求 Lokalise 远端配置
    await Lokalise.initMock();
  });

  Future<void> pumpWidgetUnderTest(
    WidgetTester tester,
    Widget child, {
    // 骨架屏动画不会停止，无法 pumpAndSettle，调用方需用固定时长 pump
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(body: child))));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('空列表子 widget 只展示开通引导且无关闭按钮', (tester) async {
    await pumpWidgetUnderTest(tester, const MSXPasskeysManagerEmptyView());
    // 引导内容完整展示：标题、说明卡片和添加按钮
    expect(find.byType(MSXPasskeysOpenTipWidget), findsOneWidget);
    expect(find.text('通行密钥'), findsOneWidget);
    expect(find.text('添加通行密钥'), findsOneWidget);
    // 空列表态只有引导自带的添加按钮，不重复展示列表底部按钮，也不展示关闭图标
    expect(find.byType(MSXGeneralButton), findsOneWidget);
    expect(find.byType(SvgPicture), findsNothing);
    // 引导内的添加按钮固定在可视区底部（屏幕 844 - 按钮外边距 10 = 834）
    final buttonRect = tester.getRect(find.byType(MSXGeneralButton));
    expect(buttonRect.bottom, closeTo(834, 0.5));
  });

  testWidgets('列表子 widget 加载中展示骨架屏和添加按钮', (tester) async {
    final controller = RefreshController(initialRefresh: false);
    addTearDown(controller.dispose);
    await pumpWidgetUnderTest(
      tester,
      MSXPasskeysManagerListView(
        items: null,
        refreshController: controller,
        onRefresh: () {},
        onAddPasskey: () {},
        onEdit: (_) {},
        onDelete: (_) {},
      ),
      settle: false,
    );
    // 加载中展示 5 个骨架屏占位
    expect(find.byType(MSXPasskeysShimmerItemWidget), findsNWidgets(5));
    expect(find.byType(MSXPasskeysItemWidget), findsNothing);
    // 底部添加按钮
    expect(find.text('添加通行密钥'), findsOneWidget);
  });

  testWidgets('列表子 widget 有数据时展示条目和添加按钮', (tester) async {
    final controller = RefreshController(initialRefresh: false);
    addTearDown(controller.dispose);
    var editTapped = 0;
    await pumpWidgetUnderTest(
      tester,
      MSXPasskeysManagerListView(
        items: [
          MSXPasskeysItemWidgetModel(id: 1, displayName: '我的通行密钥'),
        ],
        refreshController: controller,
        onRefresh: () {},
        onAddPasskey: () {},
        onEdit: (_) {
          editTapped++;
        },
        onDelete: (_) {},
      ),
    );
    // 有数据时不再展示骨架屏和引导内容
    expect(find.byType(MSXPasskeysShimmerItemWidget), findsNothing);
    expect(find.byType(MSXPasskeysOpenTipWidget), findsNothing);
    expect(find.byType(MSXPasskeysItemWidget), findsOneWidget);
    expect(find.text('我的通行密钥'), findsOneWidget);
    expect(find.text('添加通行密钥'), findsOneWidget);
    // 条目展示新文案「添加于」，不再使用旧的「创建时间」
    expect(find.textContaining('添加于'), findsOneWidget);
    // 编辑入口是条目内的编辑图标按钮，点击触发编辑回调
    final editIconFinder = find.descendant(
      of: find.byType(MSXPasskeysItemWidget),
      matching: find.byType(InkWell),
    );
    expect(editIconFinder, findsAtLeastNWidgets(2));
    await tester.tap(editIconFinder.first);
    expect(editTapped, 1);
  });
}
