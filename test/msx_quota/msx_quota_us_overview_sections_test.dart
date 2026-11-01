import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('美股总览目前只展示名人持仓和热门榜单', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(MSXQuotaHotRankPage(celebritySource: _FakeCelebritySource())),
    );
    // 本地化下一帧才挂上页面。只刷这一帧，避免热门榜单去建自选和行情连接。
    // 名人持仓此时还是占位卡，真实数据在其它用例里断言。
    await tester.pump();

    expect(find.byType(MSXQuotaOverviewSections), findsOneWidget);
    expect(find.text('道琼斯'), findsNothing);
    expect(find.text('纳斯达克'), findsNothing);
    expect(find.text('标普500'), findsNothing);
    expect(find.text('名人持仓'), findsOneWidget);
    // 名单还没回来，名称、收益、说明和走势图都是骨架，不先写出文案。
    expect(find.text('250日收益'), findsNothing);
    expect(find.byType(MSXQuotaCelebrityBone), findsNWidgets(8));
    expect(find.text('宏观数据'), findsNothing);
    expect(find.text('零售销售'), findsNothing);
    expect(find.text('热门榜单'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('未接接口的指数和宏观数据不展示，名人持仓标题仍在', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child:
            MSXQuotaOverviewSections(celebritySource: _FakeCelebritySource()),
      )),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('道琼斯'), findsNothing);
    expect(find.text('美国零售销售'), findsNothing);
    expect(find.text('宏观数据'), findsNothing);

    final title = tester.getRect(find.text('名人持仓'));
    // 标题旁一个箭头，两张卡片名称右侧各一个。
    expect(find.byType(SvgPicture), findsNWidgets(3));
    final titleArrow = tester.getRect(find.byType(SvgPicture).first);
    expect(titleArrow.left, closeTo(title.right, 1));
    final name = tester.getRect(find.text('Buffett Holdings'));
    final cardArrow = tester.getRect(find.byType(SvgPicture).at(1));
    expect(cardArrow.left, greaterThan(name.right));
    expect(cardArrow.width, closeTo(16, 0.5));
    expect(cardArrow.height, closeTo(16, 0.5));
    expect(find.byType(Image), findsNothing);
    // 没有头像地址时是灰色圆，不再用名称首字母占位。
    expect(find.text('B'), findsNothing);
    expect(find.text('S'), findsNothing);

    final avatarBorder = _avatarBorder(tester).border! as Border;
    expect(avatarBorder.top.color, MSXColors.light().borderBorder);
    expect(avatarBorder.top.width, closeTo(0.833, 0.001));
    expect(_avatarFill(tester), MSXColors.light().bgThird);
    expect(tester.getSize(_avatarFinder.first), const Size(40, 40));
  });

  testWidgets('暗色卡片、头像描边和坐标虚线跟设计稿走', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        SingleChildScrollView(
          child:
              MSXQuotaOverviewSections(celebritySource: _FakeCelebritySource()),
        ),
        dark: true,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('道琼斯'), findsNothing);
    expect(find.text('宏观数据'), findsNothing);
    expect(
      (_avatarBorder(tester).border! as Border).top.color,
      MSXColors.dark().borderDefault,
    );
    expect(_avatarFill(tester), MSXColors.dark().bgThird);
    expect(tester.getSize(_avatarFinder.first), const Size(40, 40));
    expect(_textStyle(tester, 'Buffett Holdings').color,
        MSXColors.dark().textFirst);
    expect(_textStyle(tester, '250日收益').color, MSXColors.dark().textThird);
  });
}

TextStyle _textStyle(WidgetTester tester, String text) {
  final widget = tester.widget<Text>(find.text(text).first);
  return widget.style ??
      DefaultTextStyle.of(tester.element(find.text(text).first)).style;
}

final Finder _avatarFinder = find.byWidgetPredicate((widget) {
  if (widget is! Container || widget.decoration is! BoxDecoration) {
    return false;
  }
  final decoration = widget.decoration! as BoxDecoration;
  return decoration.shape == BoxShape.circle && decoration.border != null;
});

BoxDecoration _avatarBorder(WidgetTester tester) {
  return tester.widget<Container>(_avatarFinder.first).decoration!
      as BoxDecoration;
}

Color _avatarFill(WidgetTester tester) {
  return _avatarBorder(tester).color!;
}

/// 头像地址留空，避免测试里加载网络图片。
class _FakeCelebritySource implements MSXQuotaCelebritySource {
  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    return MSXQuotaCelebrity.parseList({
      'list': [
        {
          'id': 28,
          'avatar': '',
          'name': 'Buffett Holdings',
          'rate_250d': '64.13',
        },
        {
          'id': 31,
          'avatar': '',
          'name': 'Soros Holdings',
          'rate_250d': '79.39',
        },
      ],
    });
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

Widget _host(Widget child, {bool dark = false}) {
  return MSXAppTheme(
    theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}
