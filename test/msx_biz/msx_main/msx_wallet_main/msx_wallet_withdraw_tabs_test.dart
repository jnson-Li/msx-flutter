import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget_v2.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_withdraw_action_button.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  for (final type in [WALLET_OVERVIEW, WALLET_SPOT, WALLET_CONTRACT]) {
    testWidgets('资产功能区 $type 使用对应提现入口', (tester) async {
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: MSXWalletFunctionsWidgetV2(type: type)),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(MSXWithdrawActionButton),
          type == WALLET_CONTRACT ? findsNothing : findsOneWidget);
    });
  }
}
