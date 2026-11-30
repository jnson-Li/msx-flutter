import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_corporate_action/msx_controller/msx_corporate_action_detail_controller.dart';
import 'package:msx/msx_corporate_action/msx_corporate_action_detail_page.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'msx_corporate_action_fake_repository.dart';

/// 列表传入的记录：只有摘要字段，没有详情
const _listItem = MSXCorporateActionItem(
  id: '2002',
  companyName: '',
  symbol: 'AAPL',
  type: MSXCorporateActionType.cashDividend,
  status: MSXCorporateActionStatus.completed,
);

/// 接口详情：同一条记录，补齐了详情字段
const _detailItem = MSXCorporateActionItem(
  id: '2002',
  companyName: '苹果',
  symbol: 'AAPL',
  type: MSXCorporateActionType.cashDividend,
  status: MSXCorporateActionStatus.completed,
  withholdingTaxPercent: '30',
  detail: MSXCorporateActionDetail(
    snapshotShares: '1000',
    dividendPerShare: '0.175',
    grossDividend: '250',
    withholdingTaxAmount: '75',
    expectedPayout: '175',
    expectedPayoutCurrency: 'USDT',
    exDate: '2026-10-06',
    payDate: '2026-10-15',
    arrivedAt: '2026-10-15 09:05:12',
  ),
);

/// 模拟网关返回的业务错误 CA_001
MSXJCBizError _notFoundError() => MSXJCBizError.jc3(
      requestOptions: RequestOptions(path: '/x'),
      code: '400',
      ma: const [],
      reason: 'CA_001',
    );

void main() {
  setUp(() async {
    await Lokalise.initMock();
    isolateCompanyLogoDirectory(addTearDown);
  });

  Future<void> mount(
    WidgetTester tester, {
    required MSXCorporateActionFakeRepository repository,
    MSXCorporateActionItem item = _listItem,
    bool settle = true,
  }) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXCorporateActionDetailPage(item: item, repository: repository),
      ),
    ));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  List<List<String>> rows(WidgetTester tester) {
    final card = find.byKey(const ValueKey('corporate_action_detail_card'));
    final texts = tester
        .widgetList<Text>(
            find.descendant(of: card, matching: find.byType(Text)))
        .map((t) => t.data ?? '')
        .toList();
    return [
      for (var i = 0; i + 1 < texts.length; i += 2) [texts[i], texts[i + 1]]
    ];
  }

  group('进入页面时请求详情', () {
    testWidgets('请求的是列表记录的 id，只请求一次', (tester) async {
      final repo = MSXCorporateActionFakeRepository()
        ..details = {'2002': _detailItem};
      await mount(tester, repository: repo);
      expect(repo.detailCalls, ['2002']);
    });

    testWidgets('接口返回后用详情刷新字段：快照持仓、毛额、预扣税、到账时间都来自接口', (tester) async {
      final repo = MSXCorporateActionFakeRepository()
        ..details = {'2002': _detailItem};
      await mount(tester, repository: repo);

      final all = rows(tester);
      final labels = all.map((e) => e[0]).toList();
      final values = all.map((e) => e[1]).toList();
      expect(values, contains('1,000股'));
      expect(values, contains(r'$0.175 USD'));
      expect(values, contains(r'$250 USD'));
      expect(values, contains(r'-$75 USD'));
      expect(values, contains('+175 USDT'));
      expect(values, contains('2026-10-06'));
      expect(values, contains('2026-10-15'));
      expect(values, contains('2026-10-15 09:05:12'));
      // 预扣税标题带接口换算出的百分比
      expect(labels.any((l) => l.contains('30')), isTrue);
      expect(find.text('苹果 AAPL.M'), findsOneWidget);
    });

    testWidgets('接口返回前先展示列表传入的记录，不出现加载态', (tester) async {
      final gate = Completer<void>();
      final repo = _GatedRepository(gate.future, _detailItem);
      await mount(tester, repository: repo, settle: false);

      expect(find.byKey(const ValueKey('corporate_action_detail_scroll')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_loading')),
          findsNothing);
      expect(find.text('AAPL.M'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('苹果 AAPL.M'), findsOneWidget);
    });

    testWidgets('接口返回前详情字段显示骨架而不是「-」，返回后换成真实值', (tester) async {
      final gate = Completer<void>();
      final repo = _GatedRepository(gate.future, _detailItem);
      await mount(tester, repository: repo, settle: false);

      final skeleton =
          find.byKey(const ValueKey('corporate_action_detail_card_skeleton'));
      expect(skeleton, findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_card')),
          findsNothing);
      expect(find.text('-'), findsNothing);
      final labels = tester.widgetList<Text>(
        find.descendant(of: skeleton, matching: find.byType(Text)),
      );
      expect(labels, isNotEmpty);
      for (final label in labels) {
        expect(label.data, isNotEmpty);
        var kept = false;
        tester.element(find.byWidget(label)).visitAncestorElements((ancestor) {
          final widget = ancestor.widget;
          if (widget is Skeleton &&
              widget.runtimeType.toString().contains('Keep')) {
            kept = true;
            return false;
          }
          return widget is! Skeletonizer;
        });
        expect(kept, isTrue, reason: label.data);
      }

      gate.complete();
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('corporate_action_detail_card_skeleton')),
          findsNothing);
      expect(rows(tester).map((e) => e[1]), contains('1,000股'));
    });

    testWidgets('详情请求失败后结束骨架，回到列表数据的卡片', (tester) async {
      final repo = MSXCorporateActionFakeRepository()..detailFailing = true;
      await mount(tester, repository: repo);
      expect(
          find.byKey(const ValueKey('corporate_action_detail_card_skeleton')),
          findsNothing);
      expect(find.byKey(const ValueKey('corporate_action_detail_card')),
          findsOneWidget);
    });

    testWidgets('详情请求失败时保留列表数据，页面不进入失败态', (tester) async {
      final repo = MSXCorporateActionFakeRepository()..detailFailing = true;
      await mount(tester, repository: repo);

      expect(find.byKey(const ValueKey('corporate_action_detail_scroll')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_failed')),
          findsNothing);
      expect(find.text('AAPL.M'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('响应无法识别（返回空）时同样保留列表数据', (tester) async {
      final repo = MSXCorporateActionFakeRepository();
      await mount(tester, repository: repo);
      expect(find.byKey(const ValueKey('corporate_action_detail_scroll')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_failed')),
          findsNothing);
    });

    testWidgets('记录不存在（CA_001）：不再展示列表数据，提示暂无数据，没有重试按钮', (tester) async {
      final repo = MSXCorporateActionFakeRepository()
        ..detailError = _notFoundError();
      await mount(tester, repository: repo);

      expect(find.byKey(const ValueKey('corporate_action_detail_not_found')),
          findsOneWidget);
      expect(find.text('暂无数据'), findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_scroll')),
          findsNothing);
      expect(find.text('重新加载'), findsNothing);
    });

    testWidgets('页面销毁后在途请求返回，不再更新界面也不抛异常', (tester) async {
      final gate = Completer<void>();
      final repo = _GatedRepository(gate.future, _detailItem);
      await mount(tester, repository: repo, settle: false);

      await tester.pumpWidget(const SizedBox());
      gate.complete();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });

  group('页面结构不变', () {
    testWidgets('标题栏、规则图标、头部与卡片结构保持原样', (tester) async {
      final repo = MSXCorporateActionFakeRepository()
        ..details = {'2002': _detailItem};
      await mount(tester, repository: repo);

      expect(find.text('公司行动详情'), findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_rule_button')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_status_tag')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('corporate_action_detail_card')),
          findsOneWidget);
      expect(find.text('已完成'), findsOneWidget);
    });

    testWidgets('接口没有的字段显示 -，不隐藏行，也不出现空白值', (tester) async {
      const sparse = MSXCorporateActionItem(
        id: '2002',
        companyName: '',
        symbol: 'AAPL',
        type: MSXCorporateActionType.cashDividend,
        status: MSXCorporateActionStatus.completed,
        detail: MSXCorporateActionDetail(snapshotShares: '1000'),
      );
      final repo = MSXCorporateActionFakeRepository()
        ..details = {'2002': sparse};
      await mount(tester, repository: repo);

      final all = rows(tester);
      for (final row in all) {
        expect(row[1], isNotEmpty, reason: row[0]);
      }
      final byLabel = {for (final r in all) r[0]: r[1]};
      expect(byLabel['应得毛额'], '-');
      expect(byLabel['派息日（ET）'], '-');
      expect(byLabel['预扣税率'], '-');
    });
  });

  testWidgets('同一个页面换成另一条记录：展示新记录并重新请求，不残留上一条', (tester) async {
    const other = MSXCorporateActionItem(
      id: '3003',
      companyName: '',
      symbol: 'TSLA',
      type: MSXCorporateActionType.split,
      status: MSXCorporateActionStatus.executing,
      ratio: '1:3',
    );
    final repo = MSXCorporateActionFakeRepository()
      ..details = {'2002': _detailItem};

    Widget host(MSXCorporateActionItem item) => MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MSXCorporateActionDetailPage(item: item, repository: repo),
          ),
        );

    await tester.pumpWidget(host(_listItem));
    await tester.pumpAndSettle();
    expect(find.text('苹果 AAPL.M'), findsOneWidget);

    await tester.pumpWidget(host(other));
    await tester.pumpAndSettle();
    expect(find.text('TSLA.M'), findsOneWidget);
    expect(find.text('苹果 AAPL.M'), findsNothing);
    expect(repo.detailCalls, ['2002', '3003']);
  });

  group('MSXCorporateActionDetailController', () {
    test('没有初始数据：加载中 → 成功后可展示', () async {
      final repo = MSXCorporateActionFakeRepository()
        ..details = {'2002': _detailItem};
      final controller = MSXCorporateActionDetailController(
          recordId: '2002', repository: repo);
      addTearDown(controller.dispose);
      expect(controller.kind, MSXCorporateActionDetailLoadKind.loading);
      expect(controller.item, isNull);

      await controller.load();
      expect(controller.kind, MSXCorporateActionDetailLoadKind.ready);
      expect(controller.item!.companyName, '苹果');
    });

    test('没有初始数据：失败进入失败态，重试成功后恢复', () async {
      final repo = MSXCorporateActionFakeRepository()..detailFailing = true;
      final controller = MSXCorporateActionDetailController(
          recordId: '2002', repository: repo);
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.kind, MSXCorporateActionDetailLoadKind.failed);
      expect(controller.item, isNull);

      repo
        ..detailFailing = false
        ..details = {'2002': _detailItem};
      await controller.load();
      expect(controller.kind, MSXCorporateActionDetailLoadKind.ready);
      expect(controller.item, isNotNull);
    });

    test('没有初始数据：响应为空按失败处理，不当作成功', () async {
      final controller = MSXCorporateActionDetailController(
          recordId: '2002', repository: MSXCorporateActionFakeRepository());
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.kind, MSXCorporateActionDetailLoadKind.failed);
    });

    test('没有初始数据：CA_001 进入记录不存在，而不是失败重试', () async {
      final repo = MSXCorporateActionFakeRepository()
        ..detailError = _notFoundError();
      final controller = MSXCorporateActionDetailController(
          recordId: '2002', repository: repo);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.kind, MSXCorporateActionDetailLoadKind.notFound);
    });

    test('只有非 CA_001 的业务错误才算失败：别的错误码不会被当作记录不存在', () async {
      final repo = MSXCorporateActionFakeRepository()
        ..detailError = MSXJCBizError.jc3(
          requestOptions: RequestOptions(path: '/x'),
          code: '400',
          ma: const [],
          reason: 'CA_002',
        );
      final controller = MSXCorporateActionDetailController(
          recordId: '2002', repository: repo);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.kind, MSXCorporateActionDetailLoadKind.failed);
    });

    test('有初始数据：先 ready，刷新失败仍保留旧数据', () async {
      final repo = MSXCorporateActionFakeRepository()..detailFailing = true;
      final controller = MSXCorporateActionDetailController(
          recordId: '2002', initial: _listItem, repository: repo);
      addTearDown(controller.dispose);
      expect(controller.kind, MSXCorporateActionDetailLoadKind.ready);

      await controller.load();
      expect(controller.kind, MSXCorporateActionDetailLoadKind.ready);
      expect(controller.item, same(_listItem));
    });

    test('旧请求晚于新请求返回时被丢弃，不覆盖新结果', () async {
      final slow = Completer<void>();
      final repo = _SequencedRepository([
        _Step(slow.future, _listItem),
        _Step(Future<void>.value(), _detailItem),
      ]);
      final controller = MSXCorporateActionDetailController(
          recordId: '2002', repository: repo);
      addTearDown(controller.dispose);

      final first = controller.load();
      await controller.load();
      expect(controller.item!.companyName, '苹果');

      slow.complete();
      await first;
      // 旧请求晚到，不能把已更新的详情改回旧数据
      expect(controller.item!.companyName, '苹果');
    });

    test('销毁后在途请求返回不再更新状态', () async {
      final gate = Completer<void>();
      final controller = MSXCorporateActionDetailController(
          recordId: '2002',
          repository: _GatedRepository(gate.future, _detailItem));
      final loading = controller.load();
      controller.dispose();
      gate.complete();
      await loading;
      expect(controller.item, isNull);
    });
  });
}

/// 详情请求挂起到 [gate] 完成后才返回。
class _GatedRepository extends MSXCorporateActionFakeRepository {
  _GatedRepository(this.gate, this.result);

  final Future<void> gate;
  final MSXCorporateActionItem result;

  @override
  Future<MSXCorporateActionItem?> getRecordDetail(String id) async {
    detailCalls.add(id);
    await gate;
    return result;
  }
}

/// 按调用顺序依次返回预置结果，每次可以各自挂起，用来构造乱序返回。
class _SequencedRepository extends MSXCorporateActionFakeRepository {
  _SequencedRepository(this.steps);

  final List<_Step> steps;
  var _index = 0;

  @override
  Future<MSXCorporateActionItem?> getRecordDetail(String id) async {
    final step = steps[_index++];
    await step.gate;
    return step.result;
  }
}

/// 一次详情请求的挂起条件和返回结果。
class _Step {
  const _Step(this.gate, this.result);

  final Future<void> gate;
  final MSXCorporateActionItem result;
}
