import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/logger.dart' as app_logging;
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_overview_sections.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'support/msx_quota_index_controller_support.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('行情连接在页面创建时建立一次，重复 build 不再建立，销毁时停止', (tester) async {
    final socket = FakeIndexSocket();
    var created = 0;
    final probes = <int>[];
    final host = GlobalKey<_ProbeHostState>();

    await tester.pumpWidget(
      _app(
        _ProbeHost(
          key: host,
          onProbe: () => probes.add(socket.starts),
          child: MSXQuotaOverviewSections(
            indexSocketFactory: (_) {
              created++;
              return socket;
            },
            indexSource: _QuietIndex(),
            celebritySource: _EmptyCelebrity(),
            macroSource: _EmptyMacro(),
          ),
        ),
      ),
    );
    await tester.pump();

    // 兄弟组件 build 时，首帧回调还没启动连接。
    expect(created, 1);
    expect(probes, [0]);
    expect(socket.starts, 1);

    host.currentState!.rebuild();
    await tester.pump();

    expect(created, 1);
    expect(socket.starts, 1);
    expect(probes, [0, 1]);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(socket.stops, 1);
  });

  testWidgets('已经传入行情连接时不再调用替换工厂', (tester) async {
    final socket = FakeIndexSocket();
    var created = 0;

    await tester.pumpWidget(
      _app(
        MSXQuotaOverviewSections(
          indexSocket: socket,
          indexSocketFactory: (_) {
            created++;
            return FakeIndexSocket();
          },
          indexSource: _QuietIndex(),
          celebritySource: _EmptyCelebrity(),
          macroSource: _EmptyMacro(),
        ),
      ),
    );
    await tester.pump();

    expect(created, 0);
    expect(socket.starts, 1);
  });

  testWidgets('指数概览失败时记录类型，不记录异常原文', (tester) async {
    final previous = app_logging.logger;
    final output = _MemoryOutput();
    final captured = Logger(
      filter: ProductionFilter(),
      printer: SimplePrinter(),
      output: output,
    );
    await captured.init;
    app_logging.logger = captured;
    addTearDown(() async {
      app_logging.logger = previous;
      await captured.close();
    });

    await tester.pumpWidget(
      _app(
        MSXQuotaOverviewSections(
          indexSource: _FailingIndex(),
          celebritySource: _EmptyCelebrity(),
          macroSource: _EmptyMacro(),
        ),
      ),
    );
    await tester.pump();

    expect(output.messages, contains('三大指数加载失败 type=StateError'));
    expect(output.messages.join('\n'), isNot(contains('secret-token')));
  });
}

class _MemoryOutput extends LogOutput {
  final messages = <String>[];

  @override
  void output(OutputEvent event) {
    messages.add(event.origin.message.toString());
  }
}

class _ProbeHost extends StatefulWidget {
  const _ProbeHost({super.key, required this.child, required this.onProbe});

  final Widget child;
  final VoidCallback onProbe;

  @override
  State<_ProbeHost> createState() => _ProbeHostState();
}

class _ProbeHostState extends State<_ProbeHost> {
  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) {
    // 指数区块先挂载。这里的探针能区分连接是创建时启动，还是首帧之后启动。
    return Column(
      children: [
        widget.child,
        Builder(builder: (_) {
          widget.onProbe();
          return const SizedBox(height: 1);
        }),
      ],
    );
  }
}

class _QuietIndex implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    return MSXQuotaIndexOverview.parse({
      'range': '1d',
      'list': [
        {'symbol': 'I:DJI', 'name': '道琼斯', 'price': 1, 'trend': []},
      ],
    });
  }
}

class _FailingIndex implements MSXQuotaIndexSource {
  @override
  Future<MSXQuotaIndexOverview> fetchOverview() {
    return Future.error(StateError('secret-token'));
  }
}

class _EmptyCelebrity implements MSXQuotaCelebritySource {
  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async => const [];

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    return const MSXQuotaCelebrityChart(points: []);
  }
}

class _EmptyMacro implements MSXQuotaMacroSource {
  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    return MSXQuotaMacroGroup.parse(const {});
  }
}

Widget _app(Widget child) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}
