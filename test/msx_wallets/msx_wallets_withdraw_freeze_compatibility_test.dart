import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_show_freeze_page.dart';

void main() {
  testWidgets('历史红包冻结明细隐藏，冻结总额和其他明细保留', (tester) async {
    await Lokalise.initMock();
    final risk = MSXRiskFreezeTotal.fromJson({
      'toUsdtTotalAmountView': '15',
      'details': [
        {
          'type': 2,
          'toUsdtTotalAmountView': '10',
          'unLockTime': 1760000000000,
        },
        {
          'type': 0,
          'toUsdtTotalAmountView': '5',
          'unLockTime': 1760000000000,
        },
      ],
    });
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXWalletShowFreezePage(
              risk: risk,
              type: MSXWalletShowFreezeType.withdraw,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('T+1 Restriction'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.textContaining('5 USDT equivalent assets'), findsOneWidget);
    expect(find.textContaining('10 USDT equivalent assets'), findsNothing);
    expect(find.textContaining('Assets claimed through red packets'),
        findsNothing);
    expect(tester.takeException(), isNull);
  });
}
