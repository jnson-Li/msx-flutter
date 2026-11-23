import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import '../msx_console_test_app.dart';

class _Row {
  const _Row(this.uid, this.amount);

  final String uid;
  final String amount;
}

const _rows = [_Row('10000001', '12.80 USDT'), _Row('10000002', '8.40 USDT')];

List<MSXConsoleTableColumn<_Row>> _columns({ValueChanged<_Row>? onUidTap}) => [
      MSXConsoleTableColumn<_Row>(
        title: '交易用户UID',
        width: 132,
        text: (row) => row.uid,
        onTap: onUidTap,
      ),
      MSXConsoleTableColumn<_Row>(
        title: '日期',
        width: 184,
        text: (_) => '2026-10-26 14:30:00',
      ),
      MSXConsoleTableColumn<_Row>(
        title: '我的佣金',
        width: 300,
        text: (row) => row.amount,
      ),
    ];

Widget _table({
  MSXConsoleLoadStatus status = MSXConsoleLoadStatus.content,
  List<_Row> rows = _rows,
  bool hasMore = false,
  bool loadingMore = false,
  bool loadMoreFailed = false,
  VoidCallback? onLoadMore,
  VoidCallback? onRetry,
  ValueChanged<_Row>? onUidTap,
}) {
  return Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: MSXConsoleScrollTable<_Row>(
        columns: _columns(onUidTap: onUidTap),
        rows: rows,
        fixedColumnCount: 1,
        status: status,
        hasMore: hasMore,
        loadingMore: loadingMore,
        loadMoreFailed: loadMoreFailed,
        onLoadMore: onLoadMore,
        onRetry: onRetry,
      ),
    ),
  );
}

void main() {
  testWidgets('展示表头、原样展示单元格文案，表格下方不再有横滑提示', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _table());

    expect(find.text('交易用户UID'), findsOneWidget);
    expect(find.text('10000002'), findsOneWidget);
    expect(find.text('12.80 USDT'), findsOneWidget);
    expect(find.text('左右滑动查看更多'), findsNothing);
  });

  testWidgets('固定列不随横向滚动移动，其余列可横向滚动', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _table());

    final uidBefore = tester.getTopLeft(find.text('10000001'));
    final amountBefore = tester.getTopLeft(find.text('12.80 USDT'));
    await tester.drag(
      find.byKey(MSXConsoleScrollTable.scrollAreaKey),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('10000001')), uidBefore);
    expect(tester.getTopLeft(find.text('12.80 USDT')).dx,
        lessThan(amountBefore.dx));
  });

  testWidgets('点击可点击列回调对应行数据', (tester) async {
    await setUpConsoleTest(tester);
    _Row? tapped;
    await pumpConsoleApp(tester, _table(onUidTap: (row) => tapped = row));

    await tester.tap(find.byKey(MSXConsoleScrollTable.cellKey(1, 0)));
    expect(tapped?.uid, '10000002');
  });

  testWidgets('加载中、空数据和失败分别展示对应状态', (tester) async {
    await setUpConsoleTest(tester);
    var retried = 0;

    await pumpConsoleFrames(
      tester,
      _table(status: MSXConsoleLoadStatus.loading),
    );
    expect(find.byKey(MSXConsoleScrollTable.loadingKey), findsOneWidget);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('10000001'), findsNothing);
    expect(find.text('交易用户UID'), findsOneWidget);

    await tester.pumpWidget(
      buildConsoleTestApp(_table(status: MSXConsoleLoadStatus.empty, rows: [])),
    );
    await tester.pump();
    expect(find.byKey(MSXConsoleScrollTable.emptyKey), findsOneWidget);

    await tester.pumpWidget(
      buildConsoleTestApp(
        _table(status: MSXConsoleLoadStatus.error, onRetry: () => retried++),
      ),
    );
    await tester.pump();
    expect(find.byKey(MSXConsoleScrollTable.errorKey), findsOneWidget);
    await tester.tap(find.byKey(MSXConsoleScrollTable.retryKey));
    expect(retried, 1);
  });

  testWidgets('还有更多但未在加载时底部不展示「加载更多」按钮', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _table(hasMore: true, onLoadMore: () {}));

    expect(find.byKey(MSXConsoleScrollTable.loadMoreKey), findsNothing);
    expect(find.byKey(MSXConsoleScrollTable.loadMoreRetryKey), findsNothing);
    expect(find.text('加载更多'), findsNothing);
  });

  testWidgets('加载下一页时底部展示转圈，点击不会重复请求', (tester) async {
    await setUpConsoleTest(tester);
    var loads = 0;
    await pumpConsoleFrames(
      tester,
      _table(hasMore: true, loadingMore: true, onLoadMore: () => loads++),
    );

    final footer = find.byKey(MSXConsoleScrollTable.loadMoreKey);
    expect(footer, findsOneWidget);
    expect(
      find.descendant(
        of: footer,
        matching: find.byType(MSXLogoLoadingIndicator),
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(footer, warnIfMissed: false);
    expect(loads, 0);
  });

  testWidgets('加载下一页失败时底部展示重试，点击重新请求', (tester) async {
    await setUpConsoleTest(tester);
    var loads = 0;
    await pumpConsoleApp(
      tester,
      _table(hasMore: true, loadMoreFailed: true, onLoadMore: () => loads++),
    );
    final l10n = consoleL10n(tester);

    final retry = find.byKey(MSXConsoleScrollTable.loadMoreRetryKey);
    expect(retry, findsOneWidget);
    expect(
      find.descendant(
        of: retry,
        matching: find.text(l10n.partner_console_load_failed),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: retry, matching: find.text(l10n.auth_retry)),
      findsOneWidget,
    );
    await tester.tap(retry);
    expect(loads, 1);
  });

  testWidgets('没有更多时底部不展示分页状态', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _table(loadMoreFailed: true));
    expect(find.byKey(MSXConsoleScrollTable.loadMoreKey), findsNothing);
    expect(find.byKey(MSXConsoleScrollTable.loadMoreRetryKey), findsNothing);
  });
}
