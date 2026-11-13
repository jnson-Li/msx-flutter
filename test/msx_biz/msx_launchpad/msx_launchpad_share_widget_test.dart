import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_share_widget.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('Launchpad 分享弹窗展示标题、海报邀请码、二维码和分享动作', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    // 传入邀请码，避免在测试中触发登录态判断与接口请求
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: MSXLaunchpadShareWidget(
              id: 12345,
              otherCode: 'PAD_INVITE_888',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('分享'), findsOneWidget);
    expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('PAD_INVITE_888'), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);
    expect(find.text('复制'), findsOneWidget);
    expect(find.text('下载'), findsOneWidget);
    expect(find.text('更多'), findsOneWidget);
  });
}
