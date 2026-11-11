import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/risk_rule/msx_console_risk_rule_view.dart';

import 'msx_console_test_app.dart';

void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);
  tearDown(Get.reset);

  test('加载规则：有内容、空和失败三种状态', () async {
    final normal = MSXConsoleRiskRuleController();
    await normal.load();
    expect(normal.status.value, MSXConsoleLoadStatus.content);
    expect(normal.html.value, MSXConsoleRiskRuleMockDataSource.sampleHtml);

    final empty = MSXConsoleRiskRuleController(
      dataSource: MSXConsoleRiskRuleMockDataSource(
        scenario: MSXConsoleMockScenario.empty,
      ),
    );
    await empty.load();
    expect(empty.status.value, MSXConsoleLoadStatus.empty);

    final blank = MSXConsoleRiskRuleController(
      dataSource: _FixedRules('   '),
    );
    await blank.load();
    expect(blank.status.value, MSXConsoleLoadStatus.empty);

    final failing = MSXConsoleRiskRuleController(
      dataSource: MSXConsoleRiskRuleMockDataSource(
        scenario: MSXConsoleMockScenario.error,
      ),
    );
    await failing.load();
    expect(failing.status.value, MSXConsoleLoadStatus.error);
  });

  testWidgets('与 Web 一致渲染接口下发的规则 HTML', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
        tester, const Scaffold(body: MSXConsoleRiskRuleView()));
    expect(find.textContaining('Sample rule 1', findRichText: true),
        findsOneWidget);
    expect(
      find.textContaining('Multiple paragraphs are displayed in order.',
          findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('加载失败展示重试，重试成功后展示内容', (tester) async {
    await setUpConsoleTest(tester);
    var failed = false;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleRiskRuleView(
          create: () => MSXConsoleRiskRuleController(
            dataSource: _FlakyRules(onFail: () => failed = true),
          ),
        ),
      ),
    );
    expect(failed, isTrue);
    expect(find.byKey(MSXConsoleStateView.retryKey), findsOneWidget);

    await tester.tap(find.byKey(MSXConsoleStateView.retryKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sample rule 1', findRichText: true),
        findsOneWidget);
  });
}

class _FixedRules implements MSXConsoleRiskRuleDataSource {
  _FixedRules(this.html);

  final String html;

  @override
  Future<String> fetchRules() async => html;
}

/// 第一次请求失败、之后成功的数据源。
class _FlakyRules implements MSXConsoleRiskRuleDataSource {
  _FlakyRules({required this.onFail});

  final VoidCallback onFail;
  var _calls = 0;

  @override
  Future<String> fetchRules() {
    _calls++;
    if (_calls == 1) {
      onFail();
      return Future.error(StateError('network'));
    }
    return MSXConsoleRiskRuleMockDataSource().fetchRules();
  }
}
