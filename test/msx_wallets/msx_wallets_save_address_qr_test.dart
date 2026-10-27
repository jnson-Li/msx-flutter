import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_save_address_qr.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  testWidgets('保存图片进入独立页展示海报和底部分享栏，不会自动关闭', (tester) async {
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        // ignore: prefer_const_constructors
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const Scaffold(
            body: MSXWalletsSaveAddressQr(
              coin: 'USDT',
              name: 'Tether',
              chain: 'TRC20',
              memo: '',
              address: 'TUiDebugMockTronAddrDoNotUse0001',
              coinUrl: '',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(MSXWalletsSaveAddressQr.posterKey), findsOneWidget);
    expect(find.textContaining('USDT'), findsWidgets);
    expect(find.text('TRC20'), findsOneWidget);
    expect(find.byKey(MSXWalletsSaveAddressQr.saveKey), findsOneWidget);
    expect(find.byKey(MSXWalletsSaveAddressQr.xKey), findsOneWidget);
    expect(find.byKey(MSXWalletsSaveAddressQr.telegramKey), findsOneWidget);
    expect(find.byKey(MSXWalletsSaveAddressQr.moreKey), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(MSXWalletsSaveAddressQr.posterKey), findsOneWidget);
  });
}
