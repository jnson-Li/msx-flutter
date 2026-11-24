import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_main.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  testWidgets('提现页配置未返回前展示 Logo 描边 loading，不展示 Material 转圈', (tester) async {
    // 一直挂起配置请求，只断言 loading；不 complete，避免后续风控接口再发真实网络。
    final completer = Completer<MSXCurrencyConfig?>();

    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXWalletsWithdrawMain(
            coin: 'USDT',
            withdrawType: '0',
            currencyConfigLoader: (_) => completer.future,
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();

    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
