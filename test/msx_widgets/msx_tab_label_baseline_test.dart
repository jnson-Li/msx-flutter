import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_text_tab_bar.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_tab_controller.dart';

/// 纯中文与中英混排的 Tab 文字必须使用同一套固定 Strut，
/// 否则 Switzer 与回退字体 PingFang 的行度量不同，基线会错开几像素。
void main() {
  setUp(() async => Lokalise.initMock());

  const labels = ['自选', 'RWA现货', 'RWA合约', '美国CPI'];

  testWidgets('行情文字 Tab：纯中文和中英混排使用同一 Strut 与行高', (tester) async {
    await _mount(
      tester,
      const _QuotaTabHost(labels: labels),
    );

    for (final label in labels) {
      final text = tester.widget<Text>(find.text(label));
      final strut = text.strutStyle!;
      expect(strut.forceStrutHeight, isTrue, reason: label);
      expect(strut.fontSize, 14, reason: label);
      expect(strut.height, closeTo(20 / 14, 1e-9), reason: label);
      expect(strut.leadingDistribution, TextLeadingDistribution.even);
    }

    // 强制 Strut 后每个标签的文字行高一致，不随内容里是否含英文而变化。
    final heights = [
      for (final label in labels) tester.getSize(find.text(label)).height,
    ];
    expect(heights.toSet().length, 1, reason: '$heights');
    expect(heights.first, closeTo(20, 0.01));

    // 同一行内所有标签垂直位置相同。
    final tops = [
      for (final label in labels) tester.getTopLeft(find.text(label)).dy,
    ];
    for (final top in tops) {
      expect(top, closeTo(tops.first, 0.01));
    }
  });

  testWidgets('顶部 Tab（交易页/资产页共用）：纯中文和中英混排使用同一 Strut 与行高', (tester) async {
    const titles = ['现货', '合约', 'RWA现货', 'RWA合约'];
    await _mount(
      tester,
      MSXJCTabController(
        titles: titles,
        tabPages: [for (final _ in titles) const SizedBox.shrink()],
        callback: (_) {},
      ),
    );

    for (final title in titles) {
      final text = tester.widget<Text>(find.text(title));
      final strut = text.strutStyle!;
      expect(strut.forceStrutHeight, isTrue, reason: title);
      expect(strut.fontSize, 18, reason: title);
      expect(strut.height, closeTo(24 / 18, 1e-9), reason: title);
    }

    final heights = [
      for (final title in titles) tester.getSize(find.text(title)).height,
    ];
    expect(heights.toSet().length, 1, reason: '$heights');
    expect(heights.first, closeTo(24, 0.01));

    // 四个标签的文字垂直位置一致。
    final tops = [
      for (final title in titles) tester.getTopLeft(find.text(title)).dy,
    ];
    for (final top in tops) {
      expect(top, closeTo(tops.first, 0.01));
    }
  });
  testWidgets('Duo账户侧栏使用自然行高，中文英文名称不受固定Tab行高裁切', (tester) async {
    const titles = ['现货', '合约', 'RWA现货', 'RWA合约'];
    await _mount(
      tester,
      MSXJCTabController(
        duoSidebar: true,
        titles: titles,
        tabPages: [for (final _ in titles) const SizedBox.shrink()],
        callback: (_) {},
      ),
      size: const Size(1100, 700),
      height: 600,
    );
    expect(find.byType(ListTile), findsNWidgets(4));
    for (final title in titles) {
      final text = tester.widget<Text>(find.text(title));
      expect(text.strutStyle, isNull, reason: title);
      expect(text.maxLines, isNull, reason: title);
      expect(text.softWrap, isTrue, reason: title);
      expect(text.style?.fontSize, 16, reason: title);
      expect(text.style?.height, 1.4, reason: title);
      final rect = tester.getRect(find.text(title));
      final tile = tester.getRect(find.ancestor(
          of: find.text(title), matching: find.byType(ListTile)));
      expect(rect.top, greaterThanOrEqualTo(tile.top));
      expect(rect.bottom, lessThanOrEqualTo(tile.bottom));
    }
    await tester.tap(find.text('RWA合约'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListTile>(find.byType(ListTile).last).selected,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });
}

/// 行情文字 Tab 需要 TabController，用最小宿主承载。
class _QuotaTabHost extends StatefulWidget {
  const _QuotaTabHost({required this.labels});

  final List<String> labels;

  @override
  State<_QuotaTabHost> createState() => _QuotaTabHostState();
}

class _QuotaTabHostState extends State<_QuotaTabHost>
    with SingleTickerProviderStateMixin {
  late final TabController _controller =
      TabController(length: widget.labels.length, vsync: this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MSXQuotaTextTabBar(controller: _controller, labels: widget.labels);
  }
}

Future<void> _mount(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  double height = 120,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        theme: MSXJCThemeData.light,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.noScaling),
          child: child!,
        ),
        home: Scaffold(
          body: SizedBox(height: height, child: child),
        ),
      ),
    ),
  );
  await tester.pump();
}
