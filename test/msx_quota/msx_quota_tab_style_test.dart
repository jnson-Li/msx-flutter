import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';
import 'package:msx/msx_quota/msx_quota_text_tab_bar.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

void main() {
  testWidgets('美股二级文字 Tab 使用 14 号字重 500，选中项没有短横线', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: const MaterialApp(
          home: Scaffold(body: _TextTabHost(underlined: true)),
        ),
      ),
    );

    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.indicator, isA<BoxDecoration>());
    expect((bar.indicator! as BoxDecoration).color, isNull);
    expect(bar.labelStyle?.fontSize, 14);
    expect(bar.labelStyle?.fontWeight, FontWeight.w500);
    expect(bar.unselectedLabelStyle?.fontSize, 14);
    expect(bar.unselectedLabelStyle?.fontWeight, FontWeight.w500);
    expect(bar.labelPadding, const EdgeInsets.symmetric(horizontal: 8));
    expect(find.byType(MSXCommonDividerLine), findsOneWidget);
    expect(find.text('总览'), findsOneWidget);
    expect(find.text('财报日历'), findsOneWidget);
  });

  testWidgets('加密货币文字 Tab 使用 14 号字重 500，底部有分割线、没有短横线', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: const MaterialApp(
          home: Scaffold(body: _TextTabHost(underlined: true)),
        ),
      ),
    );

    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.indicator, isA<BoxDecoration>());
    expect((bar.indicator! as BoxDecoration).color, isNull);
    expect(bar.labelStyle?.fontSize, 14);
    expect(bar.labelStyle?.fontWeight, FontWeight.w500);
    expect(bar.unselectedLabelStyle?.fontSize, 14);
    expect(bar.unselectedLabelStyle?.fontWeight, FontWeight.w500);
    expect(find.byType(MSXCommonDividerLine), findsOneWidget);
  });

  testWidgets('美股三级胶囊字重 500，标签间距 8', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: const MaterialApp(
          home: Scaffold(body: _CapsuleHost(mediumCompact: true)),
        ),
      ),
    );

    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.labelStyle?.fontSize, 12);
    expect(bar.labelStyle?.fontWeight, FontWeight.w500);
    expect(bar.unselectedLabelStyle?.fontWeight, FontWeight.w500);
    expect(bar.labelPadding, const EdgeInsets.only(right: 8));
    expect(find.text('全部'), findsOneWidget);
    expect(find.text('黄金'), findsOneWidget);
  });

  testWidgets('加密货币胶囊保持字重 400，标签间距 12', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: const MaterialApp(
          home: Scaffold(body: _CapsuleHost()),
        ),
      ),
    );

    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.labelStyle?.fontSize, 12);
    expect(bar.labelStyle?.fontWeight, FontWeight.w400);
    expect(bar.unselectedLabelStyle?.fontWeight, FontWeight.w400);
    expect(bar.labelPadding, const EdgeInsets.only(right: 12));
  });
}

class _TextTabHost extends StatefulWidget {
  const _TextTabHost({this.underlined = false});

  final bool underlined;

  @override
  State<_TextTabHost> createState() => _TextTabHostState();
}

class _TextTabHostState extends State<_TextTabHost>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MSXQuotaTextTabBar(
      controller: _controller,
      underlined: widget.underlined,
      labels: const ['总览', '财报日历'],
    );
  }
}

class _CapsuleHost extends StatefulWidget {
  const _CapsuleHost({this.mediumCompact = false});

  final bool mediumCompact;

  @override
  State<_CapsuleHost> createState() => _CapsuleHostState();
}

class _CapsuleHostState extends State<_CapsuleHost>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return msxQuotaCapsuleTabBar(
      context: context,
      controller: _controller,
      mediumCompact: widget.mediumCompact,
      labels: const ['全部', '黄金'],
    );
  }
}
