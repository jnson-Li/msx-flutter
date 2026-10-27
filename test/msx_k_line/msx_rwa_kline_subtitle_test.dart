import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_kline_subtitle.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  testWidgets('时段和公司名都在加载时显示两段骨架', (tester) async {
    await _pump(
      tester,
      const MSXRwaKlineSubtitleRow(
        sessionLoading: true,
        session: null,
        nameLoading: true,
        name: '',
      ),
    );

    expect(
        find.byKey(MSXRwaKlineSubtitleRow.sessionSkeletonKey), findsOneWidget);
    expect(find.byKey(MSXRwaKlineSubtitleRow.nameSkeletonKey), findsOneWidget);
    expect(find.text('黄金'), findsNothing);
  });

  testWidgets('时段先到时只保留公司名骨架', (tester) async {
    await _pump(
      tester,
      const MSXRwaKlineSubtitleRow(
        sessionLoading: false,
        session: Text('盘中'),
        nameLoading: true,
        name: '黄金',
      ),
    );

    expect(find.text('盘中'), findsOneWidget);
    expect(find.byKey(MSXRwaKlineSubtitleRow.sessionSkeletonKey), findsNothing);
    expect(find.byKey(MSXRwaKlineSubtitleRow.nameSkeletonKey), findsOneWidget);
    expect(find.text('黄金'), findsNothing);
  });

  testWidgets('都加载完后展示时段和公司名', (tester) async {
    await _pump(
      tester,
      const MSXRwaKlineSubtitleRow(
        sessionLoading: false,
        session: Text('盘中'),
        nameLoading: false,
        name: '黄金',
      ),
    );

    expect(find.text('盘中'), findsOneWidget);
    expect(find.text('黄金'), findsOneWidget);
    expect(find.byKey(MSXRwaKlineSubtitleRow.sessionSkeletonKey), findsNothing);
    expect(find.byKey(MSXRwaKlineSubtitleRow.nameSkeletonKey), findsNothing);
  });
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
  await tester.pump();
}
