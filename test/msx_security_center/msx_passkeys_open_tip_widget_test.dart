import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_passkeys_open_tip_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 覆盖通行密钥开通引导的两种展示形态：
/// 1. 弹窗模式（默认）展示左上角关闭按钮，说明区可滚动；
/// 2. 子 widget 模式（showCloseButton=false）隐藏关闭按钮，内容随高度自适应。
void main() {
  setUp(() async {
    // l10n 走 mock 数据，避免测试请求 Lokalise 远端配置
    await Lokalise.initMock();
  });

  Future<void> pumpTipWidget(
    WidgetTester tester,
    MSXPasskeysOpenTipWidget widget,
  ) async {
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
            home: Scaffold(body: widget))));
    // 等待图片资源加载完成，避免带异常完成测试
    await tester.pumpAndSettle();
  }

  testWidgets('弹窗模式展示关闭按钮、说明卡片和添加按钮', (tester) async {
    await pumpTipWidget(tester, const MSXPasskeysOpenTipWidget());
    // 标题与三条特性说明
    expect(find.text('通行密钥'), findsOneWidget);
    expect(find.text('登录无需密码和验证码'), findsOneWidget);
    expect(find.text('保证您的账户安全'), findsOneWidget);
    expect(find.text('可在您的所有设备上使用'), findsOneWidget);
    // 弹窗模式必须展示左上角关闭图标
    expect(find.byType(SvgPicture), findsOneWidget);
    // 底部操作按钮使用「添加通行密钥」文案
    expect(find.text('添加通行密钥'), findsOneWidget);
    // 说明区在弹窗内可滚动
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('子 widget 模式隐藏关闭按钮且保留内容', (tester) async {
    var completed = 0;
    await pumpTipWidget(
      tester,
      MSXPasskeysOpenTipWidget(
          showCloseButton: false,
          onCompleted: () {
            completed++;
          }),
    );
    // 标题与说明卡片仍然展示
    expect(find.text('通行密钥'), findsOneWidget);
    expect(find.text('登录无需密码和验证码'), findsOneWidget);
    expect(find.text('添加通行密钥'), findsOneWidget);
    // 子 widget 模式不得出现左上角关闭图标
    expect(find.byType(SvgPicture), findsNothing);
    expect(completed, 0);
    // 高度有界时操作按钮固定在可视区底部（屏幕 844 - 按钮外边距 10 = 834）
    final buttonRect = tester.getRect(find.byType(MSXGeneralButton));
    expect(buttonRect.bottom, closeTo(834, 0.5));
  });
}
