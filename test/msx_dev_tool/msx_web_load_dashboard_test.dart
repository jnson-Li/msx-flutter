import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_web_load_dashboard.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_performance/msx_web_load_history.dart';

void main() {
  testWidgets('通用 WebView 分开显示 DOM、完成和取消前经过的时间', (tester) async {
    final history = MSXWebLoadHistory();
    addTearDown(history.dispose);
    for (final outcome in [MSXLoadOutcome.success, MSXLoadOutcome.cancelled]) {
      history.record(
        page: '/preipo',
        webGame: false,
        environment: jcEnv,
        elapsedMs: outcome == MSXLoadOutcome.success ? 1400 : 6200,
        outcome: outcome,
        domReadyMs: 400,
      );
    }
    history.record(
      page: '/web-game',
      webGame: true,
      environment: jcEnv,
      elapsedMs: 700,
      outcome: MSXLoadOutcome.success,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: MSXWebLoadDashboardBody(history: history)),
    ));

    expect(find.textContaining('最近 DOM 就绪 400 ms · onPageFinished —'),
        findsOneWidget);
    expect(find.textContaining('最近 700 ms · 成功 1'), findsOneWidget);
    await tester.tap(find.text('/preipo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('DOM 就绪 400 ms · onPageFinished 1400 ms'),
        findsOneWidget);
    expect(find.textContaining('结束前经过 6200 ms'), findsOneWidget);
    expect(find.textContaining('onPageFinished 6200 ms'), findsNothing);
    final timingNote = find.textContaining('两个耗时都从同一次导航开始计算');
    expect(timingNote, findsOneWidget);
    expect(find.textContaining('DOM 就绪：HTML 已解析'), findsOneWidget);
    expect(find.textContaining('WebView 报告主文档导航完成'), findsOneWidget);
    expect(tester.getTopLeft(timingNote).dy,
        greaterThan(tester.getBottomLeft(find.byType(ListView)).dy));

    await tester.tap(find.text('WebGame'));
    await tester.pumpAndSettle();
    expect(timingNote, findsNothing);
  });
}
