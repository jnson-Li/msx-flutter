import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: Center(child: child),
      ),
    );
  }

  testWidgets('支持配置标准分享动作（Telegram、X、复制、下载、更多）及点击回调', (tester) async {
    bool tgClicked = false;
    bool xClicked = false;
    bool copyClicked = false;
    bool saveClicked = false;
    bool moreClicked = false;

    await tester.pumpWidget(
      buildTestApp(
        MSXShareBottomActionWidget(
          actions: [
            MSXShareActionItem.telegram(onTap: () => tgClicked = true),
            MSXShareActionItem.x(onTap: () => xClicked = true),
            MSXShareActionItem.copy(onTap: () => copyClicked = true),
            MSXShareActionItem.save(onTap: () => saveClicked = true),
            MSXShareActionItem.more(onTap: () => moreClicked = true),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);
    expect(find.text('复制'), findsOneWidget);
    expect(find.text('下载'), findsOneWidget);
    expect(find.text('更多'), findsOneWidget);

    await tester.tap(find.text('Telegram'));
    await tester.tap(find.text('X'));
    await tester.tap(find.text('复制'));
    await tester.tap(find.text('下载'));
    await tester.tap(find.text('更多'));

    expect(tgClicked, isTrue);
    expect(xClicked, isTrue);
    expect(copyClicked, isTrue);
    expect(saveClicked, isTrue);
    expect(moreClicked, isTrue);
  });

  testWidgets('支持自由配置动作数量与顺序（如仅配置保存与更多2个动作）', (tester) async {
    bool saveClicked = false;
    bool moreClicked = false;

    final moreAction = MSXShareActionItem.more(onTap: () => moreClicked = true);
    expect(
        moreAction.resolveIcon(), MsximageAsset.assetSvgMsxIconsShareMoreIcon);

    await tester.pumpWidget(
      buildTestApp(
        MSXShareBottomActionWidget(
          actions: [
            MSXShareActionItem.save(onTap: () => saveClicked = true),
            moreAction,
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('下载'), findsOneWidget);
    expect(find.text('更多'), findsOneWidget);
    expect(find.text('Telegram'), findsNothing);
    expect(find.text('X'), findsNothing);
    expect(find.text('复制'), findsNothing);

    await tester.tap(find.text('更多'));
    expect(moreClicked, isTrue);
    await tester.tap(find.text('下载'));
    expect(saveClicked, isTrue);
  });

  testWidgets('支持自定义标题和自定义动作项', (tester) async {
    bool customClicked = false;

    await tester.pumpWidget(
      buildTestApp(
        MSXShareBottomActionWidget(
          actions: [
            MSXShareActionItem.save(
              title: '保存海报',
              onTap: () {},
            ),
            MSXShareActionItem.custom(
              title: '自定义分享',
              icon: '',
              onTap: () => customClicked = true,
              key: const Key('custom_action_key'),
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('保存海报'), findsOneWidget);
    expect(find.text('自定义分享'), findsOneWidget);

    await tester.tap(find.byKey(const Key('custom_action_key')));
    expect(customClicked, isTrue);
  });

  testWidgets('禁用状态下不触发点击回调', (tester) async {
    bool tgClicked = false;

    await tester.pumpWidget(
      buildTestApp(
        MSXShareBottomActionWidget(
          actions: [
            MSXShareActionItem.telegram(
              onTap: () => tgClicked = true,
              enabled: false,
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Telegram'));
    expect(tgClicked, isFalse);
  });

  testWidgets('空动作列表时渲染 SizedBox.shrink', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        const MSXShareBottomActionWidget(actions: []),
      ),
    );
    await tester.pump();

    expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('开启 scrollable 时渲染横向滚动视图', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        MSXShareBottomActionWidget(
          scrollable: true,
          actions: [
            MSXShareActionItem.telegram(onTap: () {}),
            MSXShareActionItem.x(onTap: () {}),
            MSXShareActionItem.copy(onTap: () {}),
            MSXShareActionItem.save(onTap: () {}),
            MSXShareActionItem.more(onTap: () {}),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('更多'), findsOneWidget);
  });

  group('MSXSharePosterBottomWidget', () {
    testWidgets('正常渲染邀请码、默认扫码提示文案与二维码', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          const MSXSharePosterBottomWidget(
            inviteCode: 'TEST1234',
            qrData: 'https://test.msxzcun.click/register?ref=TEST1234',
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('TEST1234'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);

      final qrWidget = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(
        (qrWidget.key! as ValueKey<String>).value,
        'https://test.msxzcun.click/register?ref=TEST1234',
      );
    });

    testWidgets('支持自定义文案、Padding、二维码大小与 qrKey', (tester) async {
      const customKey = ValueKey('custom_qr_key');
      await tester.pumpWidget(
        buildTestApp(
          const MSXSharePosterBottomWidget(
            inviteCode: 'ABC999',
            codeLabel: '专属邀请码',
            hintText: '自定义扫码提示',
            qrData: 'https://example.com/qr',
            padding: EdgeInsets.fromLTRB(16, 10, 16, 10),
            qrSize: 72,
            qrKey: customKey,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('专属邀请码: ABC999'), findsOneWidget);
      expect(find.text('自定义扫码提示'), findsOneWidget);

      final qrWidget = tester.widget<QrImageView>(find.byKey(customKey));
      expect(qrWidget.key, customKey);
    });

    testWidgets('inviteCode 为空时正常展示', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          const MSXSharePosterBottomWidget(
            inviteCode: null,
            qrData: 'https://example.com/qr',
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(QrImageView), findsOneWidget);
    });

    testWidgets('支持展示 richHint 富文本提示及自定义 hintWidget', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          const MSXSharePosterBottomWidget(
            inviteCode: 'BONUS100',
            qrData: 'https://example.com/bonus',
            richHint: TextSpan(
              children: [
                TextSpan(text: '注册并赢取高达 '),
                TextSpan(text: r'$10,000'),
                TextSpan(text: ' 奖励!'),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining(r'$10,000'), findsOneWidget);

      await tester.pumpWidget(
        buildTestApp(
          const MSXSharePosterBottomWidget(
            inviteCode: 'BONUS100',
            qrData: 'https://example.com/bonus',
            hintWidget: Text('自定义组件提示'),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('自定义组件提示'), findsOneWidget);
    });
  });
}
