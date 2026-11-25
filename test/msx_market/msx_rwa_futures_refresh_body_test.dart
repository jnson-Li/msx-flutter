import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_refresh_result.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_ui/msx_rwa_futures_refresh_body.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

void main() {
  Widget body(Future<MSXRwaFuturesRefreshResult> Function() refresh,
          {Key? key}) =>
      MSXRwaFuturesRefreshBody(
        key: key,
        onRefresh: refresh,
        child: ListView(children: const [Text('RWA')]),
      );

  Future<void> mount(WidgetTester tester, Widget child) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

  for (final result in [...MSXRwaFuturesRefreshResult.values, null]) {
    testWidgets('pull refresh reports success/failure/error result=$result',
        (tester) async {
      await mount(tester, body(() async {
        if (result == null) throw StateError('offline');
        return result;
      }));
      final refresher =
          tester.widget<SmartRefresher>(find.byType(SmartRefresher));
      refresher.onRefresh!();
      await tester.pump();
      expect(
          refresher.controller.headerStatus,
          result == MSXRwaFuturesRefreshResult.success
              ? RefreshStatus.completed
              : result == MSXRwaFuturesRefreshResult.cancelled
                  ? RefreshStatus.idle
                  : RefreshStatus.failed);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  // 真实刷新组件在请求尚未返回时关闭；成功、业务失败和异常均不能触碰旧通知器，
  // 随后重新打开的组件应有全新控制器，且不受旧请求完成状态影响。
  for (final result in [...MSXRwaFuturesRefreshResult.values, null]) {
    testWidgets('close and reopen while refresh is in flight result=$result',
        (tester) async {
      final pending = Completer<MSXRwaFuturesRefreshResult>();
      await mount(
          tester, body(() => pending.future, key: const ValueKey('old')));
      final old = tester.widget<SmartRefresher>(find.byType(SmartRefresher));
      final oldHeader = old.controller.headerMode!;
      old.onRefresh!();
      await tester.pumpWidget(const SizedBox());
      expect(() => oldHeader.addListener(() {}), throwsFlutterError);
      await mount(
          tester,
          body(() async => MSXRwaFuturesRefreshResult.success,
              key: const ValueKey('new')));
      final current =
          tester.widget<SmartRefresher>(find.byType(SmartRefresher));
      expect(current.controller, isNot(same(old.controller)));
      if (result == null) {
        pending.completeError(StateError('offline'));
      } else {
        pending.complete(result);
      }
      await tester.pump();
      expect(current.controller.headerStatus, RefreshStatus.idle);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
