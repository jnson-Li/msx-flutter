import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_withdraw_action_button.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  testWidgets('等待时延迟显示按钮内加载并阻止重复请求，完成后可再次点击', (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
          home: Scaffold(
              body: MSXWithdrawActionButton(
        title: '提现',
        onPressed: () {
          calls++;
          return pending.future;
        },
      ))),
    ));
    await tester.tap(find.text('提现'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('提现'));
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 101));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('提现'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('提现'));
    expect(calls, 2);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('快速完成时不显示加载，页面销毁后完成不会更新界面', (tester) async {
    final pending = Completer<void>();
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
          home: Scaffold(
              body: MSXWithdrawActionButton(
        title: '提现',
        onPressed: () => pending.future,
      ))),
    ));
    await tester.tap(find.text('提现'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });
}
