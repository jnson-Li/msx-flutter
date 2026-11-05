import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_new_funding_history_page.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  late MSXUserInfoModel? previousUser;

  setUp(() async {
    await Lokalise.initMock();
    // 未登录时资金流水页直接进入空状态，不发真实请求。
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = null;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  Future<void> mountEntry(WidgetTester tester) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => pushNewFundingHistory(context),
              child: const Text('entry'),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('充值、提现等入口打开资金流水页，而不是旧的资金历史记录页', (tester) async {
    await mountEntry(tester);

    await tester.tap(find.text('entry'));
    await tester.pumpAndSettle();

    expect(find.byType(MSXWalletNewFundingHistoryPage), findsOneWidget);
    expect(find.byType(MSXSpotFundsHistoryMainPage), findsNothing);
    final strings =
        Lt.of(tester.element(find.byType(MSXWalletNewFundingHistoryPage)));
    expect(find.text(strings.wallet_new_funding_history_title), findsOneWidget);
    expect(find.text(strings.wallet_new_funding_no_record), findsOneWidget);
  });

  testWidgets('从资金流水页返回后释放页面 Controller', (tester) async {
    await mountEntry(tester);

    await tester.tap(find.text('entry'));
    await tester.pumpAndSettle();
    expect(Get.isRegistered<MSXWalletNewFundingHistoryController>(), isTrue);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pumpAndSettle();

    expect(find.byType(MSXWalletNewFundingHistoryPage), findsNothing);
    expect(Get.isRegistered<MSXWalletNewFundingHistoryController>(), isFalse);
  });
}
