import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_refresh.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';

void main() {
  testWidgets('下拉显示 Logo 并执行刷新，完成后可再次刷新', (tester) async {
    var calls = 0;
    Completer<void> pending = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MSXConsoleRefresh(
          onRefresh: () {
            calls++;
            return pending.future;
          },
          child: ListView(children: const [SizedBox(height: 1200)]),
        ),
      ),
    ));
    await tester.timedDrag(find.byType(CustomScrollView), const Offset(0, 500),
        const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MSXLogoRefreshHeader), findsOneWidget);
    expect(calls, 1);
    pending.complete();
    await tester.pumpAndSettle();
    pending = Completer<void>();
    await tester.timedDrag(find.byType(CustomScrollView), const Offset(0, 500),
        const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
    pending.complete();
    await tester.pumpAndSettle();
  });
}
