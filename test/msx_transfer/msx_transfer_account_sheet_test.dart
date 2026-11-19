import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_transfer/msx_transfer_account_sheet.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('展示标题、账户名、未开通灰标签和选中对勾', (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXTransferAccountSheet(
          options: const [
            MSXTransferAccountOption(
              accountValue: 'SPOT',
              label: '币币现货',
              selected: true,
            ),
            MSXTransferAccountOption(
              accountValue: 'FUTURES_U',
              label: '币币合约',
              showNotActivatedTag: true,
            ),
          ],
          onSelected: (value) => selected = value,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final strings = Lt.of(tester.element(find.text('币币现货')));
    expect(find.text(strings.wallet_select_account), findsOneWidget);
    expect(find.text('币币现货'), findsOneWidget);
    expect(find.text('币币合约'), findsOneWidget);
    expect(find.text(strings.wallet_no_activated), findsOneWidget);

    final checked = find.byWidgetPredicate((widget) {
      if (widget is! SvgPicture) return false;
      final loader = widget.bytesLoader;
      return loader is SvgAssetLoader &&
          loader.assetName
              .contains(ImagesIconAsset.assetSvgCheck.split('/').last);
    });
    expect(checked, findsOneWidget);

    await tester.tap(find.text('币币合约'));
    await tester.pump();
    expect(selected, 'FUTURES_U');
  });

  testWidgets('未开通标签使用灰色功能背景而非品牌绿', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXTransferAccountSheet(
          options: const [
            MSXTransferAccountOption(
              accountValue: 'FUTURES_RWA_U',
              label: 'RWA合约',
              showNotActivatedTag: true,
            ),
          ],
          onSelected: (_) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final strings = Lt.of(tester.element(find.text('RWA合约')));
    final tagText = tester.widget<Text>(find.text(strings.wallet_no_activated));
    // 文案色为二级灰，不是品牌荧光绿。
    expect(tagText.style?.color, isNot(const Color(0xFFBCFF2F)));

    final tagBox = tester.widget<Container>(find
        .ancestor(
          of: find.text(strings.wallet_no_activated),
          matching: find.byType(Container),
        )
        .first);
    final decoration = tagBox.decoration as BoxDecoration?;
    expect(decoration?.color, isNotNull);
    expect(decoration?.color, isNot(const Color(0xFFBCFF2F)));
    expect(decoration?.color, isNot(const Color(0x66BCFF2F)));
  });
}
