import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:decimal/decimal.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_market_shell.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('美股总览先挂三大指数骨架、名人持仓和热门榜单', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(MSXQuotaHotRankPage(
        celebritySource: _FakeCelebritySource(),
        indexSource: _PendingIndexSource(),
        macroSource: _PendingMacroSource(),
      )),
    );
    // 本地化下一帧才挂上页面。只刷这一帧，避免热门榜单去建自选和行情连接。
    // 名人持仓此时还是占位卡，真实数据在其它用例里断言。
    await tester.pump();

    expect(find.byType(MSXQuotaOverviewSections), findsOneWidget);
    expect(find.byType(MSXQuotaIndexSkeleton), findsNWidgets(3));
    expect(find.text('道琼斯'), findsNothing);
    expect(find.text('纳斯达克'), findsNothing);
    expect(find.text('标普500'), findsNothing);
    expect(find.text('名人持仓'), findsOneWidget);
    // 名单还没回来，名称、收益、说明和走势图都是骨架，不先写出文案。
    expect(find.text('250日收益'), findsNothing);
    expect(find.byType(MSXQuotaCelebrityBone), findsNWidgets(8));
    expect(find.text('宏观数据'), findsOneWidget);
    expect(find.text('美国CPI'), findsOneWidget);
    expect(find.text('零售销售环比'), findsNothing);
    expect(find.byType(MSXQuotaMacroSkeleton), findsOneWidget);
    expect(find.text('热门榜单'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('三大指数使用接口名称，默认展示美国CPI，切到零售后保留双轴', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _FakeCelebritySource(),
          indexSource: _ReadyIndexSource(),
          macroSource: _ReadyMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('道琼斯'), findsNothing);
    expect(find.text('纳斯达克'), findsNothing);
    expect(find.text('标普500'), findsNothing);
    expect(find.text('Dow Jones'), findsOneWidget);
    expect(find.text('Nasdaq'), findsOneWidget);
    expect(find.text('S&P 500'), findsOneWidget);
    expect(find.text('51,966.03'), findsOneWidget);
    expect(find.text('26,430.89'), findsOneWidget);
    expect(find.text('7,690.73'), findsOneWidget);
    expect(find.text('宏观数据'), findsOneWidget);
    // 默认停在美国 CPI。零售的金额轴和环比轴要点对应 Tab 才出现。
    expect(find.text('美国CPI'), findsOneWidget);
    expect(find.text('CPI同比'), findsOneWidget);
    expect(find.text('CPI同比预测值'), findsOneWidget);
    expect(find.text('零售销售环比'), findsNothing);
    expect(find.text('+5%'), findsOneWidget);

    await tester.ensureVisible(find.text('美国零售销售'));
    await tester.tap(find.text('美国零售销售'));
    await tester.pump();

    expect(find.text('零售销售'), findsOneWidget);
    expect(find.text('零售销售环比'), findsOneWidget);
    expect(find.text('8000亿'), findsOneWidget);
    expect(find.text('2016'), findsOneWidget);
    // 左轴贴着折线，只留 8 的缝，不再空出固定列宽。
    final axisLabel = tester.getRect(find.text('8000亿'));
    final firstYear = tester.getRect(find.text('2016'));
    final lastYear = tester.getRect(find.text('2026'));
    final rightLabel = tester.getRect(find.text('3%'));
    expect(firstYear.left - axisLabel.right, closeTo(8, 2));
    expect(rightLabel.left - lastYear.right, closeTo(8, 2));
    expect(_textStyle(tester, '51,966.03').color, MSXColors.light().negative);
    expect(_textStyle(tester, '+1.11%').color, MSXColors.light().positive);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is MSXSparklineChartView &&
            widget.size == const Size(90, 28),
      ),
      findsNWidgets(3),
    );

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
          child: MSXQuotaOverviewSections(
            celebritySource: _FakeCelebritySource(),
            indexSource: _ReadyIndexSource(),
            macroSource: _ReadyMacroSource(),
          ),
        ),
        dark: true,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Dow Jones'), findsOneWidget);
    expect(find.text('道琼斯'), findsNothing);
    expect(find.text('宏观数据'), findsOneWidget);
    await tester.ensureVisible(find.text('美国零售销售'));
    await tester.tap(find.text('美国零售销售'));
    await tester.pump();
    expect(
      _textStyle(tester, '零售销售环比').color,
      MSXColors.dark().textSecond,
    );
    expect(_textStyle(tester, '-0.07%').color, MSXColors.dark().negative);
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

  testWidgets('切换语言后指数名称改用新的接口 name', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final source = _SwitchingIndexSource();

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _FakeCelebritySource(),
          indexSource: source,
          macroSource: _ReadyMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Dow Jones'), findsOneWidget);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();

    expect(find.text('道指'), findsOneWidget);
    expect(find.text('Dow Jones'), findsNothing);
    expect(source.calls, 2);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('行情推送更新点位，并把更新的价格接到走势后面', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final socket = _ScriptedIndexSocket();

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _FakeCelebritySource(),
          indexSource: _ReadyIndexSource(),
          indexSocket: socket,
          macroSource: _ReadyMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();

    final before = tester.widget<MSXSparklineChartView>(
      find.byWidgetPredicate(
        (widget) =>
            widget is MSXSparklineChartView &&
            widget.size == const Size(90, 28) &&
            widget.data.isNotEmpty &&
            widget.data.first == 8,
      ),
    );
    socket.add(MSXQuotaIndexTick(
      symbol: 'I:DJI',
      name: 'Dow Live',
      price: Decimal.parse('52000.5'),
      changeValue: Decimal.parse('34.47'),
      changePercent: Decimal.parse('0.07'),
      updatedAt: 20,
    ));
    await tester.pump();

    expect(find.text('Dow Jones'), findsOneWidget);
    expect(find.text('Dow Live'), findsNothing);
    expect(find.text('52,000.50'), findsOneWidget);
    expect(find.text('+0.07%'), findsOneWidget);
    final after = tester.widget<MSXSparklineChartView>(
      find.byWidgetPredicate(
        (widget) =>
            widget is MSXSparklineChartView &&
            widget.size == const Size(90, 28) &&
            widget.data.isNotEmpty &&
            widget.data.first == 8,
      ),
    );
    expect(after.data, [...before.data, 52000.5]);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(socket.stops, 1);
  });

  testWidgets('点宏观指标后换成对应坐标和图例', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _FakeCelebritySource(),
          indexSource: _ReadyIndexSource(),
          macroSource: _ReadyMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();

    expect(
      // Tab 文字现在放在 child 的 Text 中（带统一 Strut），不再使用 Tab.text。
      tester
          .widgetList<Tab>(find.byType(Tab))
          .map((tab) => (tab.child as Text).data)
          .toList(),
      ['美国CPI', '非农就业人数', '美国PCE', '美国零售销售'],
    );
    expect(find.text('CPI同比'), findsOneWidget);
    expect(find.text('CPI同比预测值'), findsOneWidget);
    expect(find.text('零售销售环比'), findsNothing);
    expect(find.text('+5%'), findsOneWidget);
    expect(find.text('8000亿'), findsNothing);

    await tester.ensureVisible(find.text('非农就业人数'));
    await tester.tap(find.text('非农就业人数'));
    await tester.pump();
    expect(find.text('非农就业人数预测值'), findsOneWidget);
    expect(find.text('CPI同比'), findsNothing);

    await tester.ensureVisible(find.text('美国PCE'));
    await tester.tap(find.text('美国PCE'));
    await tester.pump();
    expect(find.text('PCE同比'), findsOneWidget);
    expect(find.text('PCE同比预测值'), findsOneWidget);
    expect(find.text('非农就业人数预测值'), findsNothing);

    await tester.ensureVisible(find.text('美国零售销售'));
    await tester.tap(find.text('美国零售销售'));
    await tester.pump();
    expect(find.text('零售销售'), findsOneWidget);
    expect(find.text('零售销售环比'), findsOneWidget);
    expect(find.text('PCE同比'), findsNothing);
    expect(find.text('8000亿'), findsOneWidget);
    expect(find.text('+5%'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('按住宏观曲线显示弹窗，左右滑动切换数据点，抬起后消失', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _FakeCelebritySource(),
          indexSource: _ReadyIndexSource(),
          macroSource: _ReadyMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('4497.89亿'), findsNothing);

    // 按住曲线测的是零售双轴。默认图是 CPI，先切到美国零售销售。
    await tester.ensureVisible(find.text('美国零售销售'));
    await tester.tap(find.text('美国零售销售'));
    await tester.pump();

    // 曲线区横向范围取横轴首尾年份文字的位置，纵向取横轴文字上方。
    final first = tester.getTopLeft(find.text('2016'));
    final last = tester.getTopRight(find.text('2026'));
    final y = first.dy - 60;

    final gesture = await tester.startGesture(Offset(first.dx + 1, y));
    await tester.pump();
    expect(find.text('2016-07'), findsOneWidget);
    expect(find.textContaining('4497.89亿'), findsOneWidget);
    expect(find.textContaining('-0.10%'), findsOneWidget);

    // 滑到最右侧，弹窗换成最后一个数据点。
    await gesture.moveTo(Offset(last.dx - 1, y));
    await tester.pump();
    expect(find.text('2026-09'), findsOneWidget);
    expect(find.textContaining('7450.21亿'), findsOneWidget);
    expect(find.textContaining('0.77%'), findsOneWidget);
    expect(find.text('2016-07'), findsNothing);

    await gesture.up();
    await tester.pump();
    expect(find.text('2026-09'), findsNothing);
    expect(find.textContaining('7450.21亿'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('宏观数据请求失败时卡片显示暂无数据', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _FakeCelebritySource(),
          indexSource: _ReadyIndexSource(),
          macroSource: _FailingMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('宏观数据'), findsOneWidget);
    expect(find.text('美国CPI'), findsOneWidget);
    expect(find.text('暂无数据'), findsOneWidget);
    expect(find.text('零售销售环比'), findsNothing);
    expect(find.byType(MSXQuotaMacroSkeleton), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('指数涨跌幅极小时按符号着色，不因转 double 下溢而丢色', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // 1e-400 超出 double 下限，toDouble() 会得到 0.0；Decimal 比较仍能保留符号。
    // 展示文案按两位小数舍入后都是 0.00%，颜色只能靠符号区分。
    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _FakeCelebritySource(),
          indexSource: _TinyPercentIndexSource(),
          macroSource: _ReadyMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('+0.00%'), findsOneWidget);
    expect(find.text('-0.00%'), findsOneWidget);
    expect(find.text('0.00%'), findsOneWidget);
    expect(_textStyle(tester, '+0.00%').color, MSXColors.light().positive);
    expect(_textStyle(tester, '-0.00%').color, MSXColors.light().negative);
    // 真正为零时仍用中性色。
    expect(_textStyle(tester, '0.00%').color, MSXColors.light().textFirst);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('名人持仓收益极小时同样按符号着色', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(SingleChildScrollView(
        child: MSXQuotaOverviewSections(
          celebritySource: _TinyRateCelebritySource(),
          indexSource: _ReadyIndexSource(),
          macroSource: _ReadyMacroSource(),
        ),
      )),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('+0.00%'), findsOneWidget);
    expect(find.text('-0.00%'), findsOneWidget);
    expect(_textStyle(tester, '+0.00%').color, MSXColors.light().positive);
    expect(_textStyle(tester, '-0.00%').color, MSXColors.light().negative);

    await tester.pumpWidget(const SizedBox.shrink());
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

class _ScriptedIndexSocket implements MSXQuotaIndexSocket {
  final StreamController<MSXQuotaIndexTick> _ticks =
      StreamController<MSXQuotaIndexTick>.broadcast();
  int stops = 0;

  @override
  Stream<MSXQuotaIndexTick> get ticks => _ticks.stream;

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {
    stops++;
    if (!_ticks.isClosed) {
      await _ticks.close();
    }
  }

  void add(MSXQuotaIndexTick tick) {
    if (!_ticks.isClosed) {
      _ticks.add(tick);
    }
  }
}

class _PendingIndexSource implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() =>
      Completer<MSXQuotaIndexOverview>().future;
}

class _PendingMacroSource implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() =>
      Completer<MSXQuotaMacroGroup>().future;
}

class _ReadyMacroSource implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse(_macroFixture);
  }
}

class _FailingMacroSource implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    throw StateError('macro');
  }
}

const Map<String, dynamic> _macroFixture = {
  'us_retail_sales': [
    {'date': '2021-01', 'retail_sales': 500000000000, 'mom': 1.11},
    {'date': '2016-07', 'retail_sales': 449789000000, 'mom': -0.1},
    {'date': '2026-09', 'retail_sales': 745021000000, 'mom': 0.77},
  ],
  'cpi': [
    {'date': '2026-03', 'previous_amout': 3.26, 'forecast_amout': 3.4},
    {'date': '2026-02', 'previous_amout': 2.41, 'forecast_amout': 2.4},
  ],
  'us_non_farm': [
    {'date': '2024-01', 'previous_amout': 102000, 'forecast_amout': 187000},
    {'date': '2026-02', 'previous_amout': -156000, 'forecast_amout': 58000},
  ],
  'pce': [
    {'date': '2026-09', 'previous_amout': 3.65, 'forecast_amout': 2.8},
  ],
};

class _ReadyIndexSource implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return MSXQuotaIndexOverview.parse(jsonDecode(_indexJson('Dow Jones')));
  }
}

/// 三个指数的涨跌幅分别是极小的正数、极小的负数和 0。
/// 用字符串下发，避免 JSON 数字先被解析成 double。
class _TinyPercentIndexSource implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    String entry(String symbol, String name, String percent) =>
        '{"symbol":"$symbol","name":"$name","price":"100","openPrice":"0",'
        '"changeValue":"0","changePercent":"$percent","updatedAt":10,'
        '"trend":[{"timestamp":1,"value":1},{"timestamp":2,"value":2}]}';
    return MSXQuotaIndexOverview.parse(jsonDecode(
      '{"range":"1d","list":['
      '${entry('I:DJI', 'Dow Jones', '1e-400')},'
      '${entry('I:COMP', 'Nasdaq', '-1e-400')},'
      '${entry('I:SPX', 'S&P 500', '0')}'
      ']}',
    ));
  }
}

/// 两位名人的 250 日收益是极小的正数和负数。
class _TinyRateCelebritySource implements MSXQuotaCelebritySource {
  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    return MSXQuotaCelebrity.parseList({
      'list': [
        {'id': 28, 'avatar': '', 'name': 'Tiny Up', 'rate_250d': '1e-400'},
        {'id': 31, 'avatar': '', 'name': 'Tiny Down', 'rate_250d': '-1e-400'},
      ],
    });
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _SwitchingIndexSource implements MSXQuotaIndexSource {
  int calls = 0;

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    calls++;
    final name = calls == 1 ? 'Dow Jones' : '道指';
    return MSXQuotaIndexOverview.parse(jsonDecode(_indexJson(name)));
  }
}

String _indexJson(String dowName) {
  return jsonEncode({
    'range': '1d',
    'list': [
      {
        'symbol': 'I:DJI',
        'name': dowName,
        'price': 51966.03,
        'openPrice': 0,
        'changeValue': -36.4,
        'changePercent': -0.07,
        'updatedAt': 10,
        'trend': [
          {'timestamp': 1, 'value': 8},
          {'timestamp': 2, 'value': 7},
        ],
      },
      {
        'symbol': 'I:COMP',
        'name': 'Nasdaq',
        'price': 26430.89,
        'openPrice': 0,
        'changeValue': 290.2,
        'changePercent': 1.11,
        'updatedAt': 10,
        'trend': [
          {'timestamp': 1, 'value': 2},
          {'timestamp': 2, 'value': 3},
        ],
      },
      {
        'symbol': 'I:SPX',
        'name': 'S&P 500',
        'price': 7690.73,
        'openPrice': 0,
        'changeValue': 31.4,
        'changePercent': 0.41,
        'updatedAt': 10,
        'trend': [
          {'timestamp': 1, 'value': 3},
          {'timestamp': 2, 'value': 4},
        ],
      },
    ],
  });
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
