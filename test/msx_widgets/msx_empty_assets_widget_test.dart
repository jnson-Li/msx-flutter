import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('空资产状态展示说明和增加资产按钮', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXEmptyAssetsWidget(
          onTapIncrease: () {},
          onTapTransfer: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No available assets'), findsOneWidget);
    expect(find.textContaining('Increase Assets'), findsOneWidget);
    expect(find.text('Transfer'), findsNothing);
    expect(find.byType(Expanded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('普通资产列表仍可按渠道配置隐藏划转按钮', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: MSXEmptyAssetsWidget(
          onTapIncrease: () {},
          onTapTransfer: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Increase Assets'), findsOneWidget);
    // Mock 渠道配置未开启 showTransfer 时，Transfer 遵循全局配置并隐藏。
    expect(find.text('Transfer'), findsNothing);
  });
}
