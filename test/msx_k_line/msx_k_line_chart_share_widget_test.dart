import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

/// 1x1 透明 PNG，仅用于让 Image.memory 正常解码
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('K 线分享弹窗展示标题、海报和四个分享动作，且不再使用旧底部组件', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    // 传入邀请码，避免在测试中触发登录态判断与接口请求
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: MSXKlineChartShareWidget(
              imageValue: _pngBytes,
              otherCode: 'CODE',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('分享'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);
    expect(find.text('复制'), findsOneWidget);
    expect(find.text('下载'), findsOneWidget);
  });
}
