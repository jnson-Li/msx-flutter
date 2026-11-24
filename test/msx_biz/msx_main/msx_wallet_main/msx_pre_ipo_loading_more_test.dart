import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_pre_ipo_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_display.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_pre_ipo_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 不发网络请求的 Pre-IPO 控制器：预置持仓并打开加载更多态，用于断言列表底部 loading。
class _StubPreIpoController extends MSXWalletPreIpoController {
  // 不调用 super.onInit，避免挂登录监听与真实列表请求。
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void gettingStatus() {}

  @override
  Future<void> loadLists() async {}
}

MSXPreIpoHolding _holding() {
  return const MSXPreIpoHolding(
    symbol: 'SPACEX',
    status: MSXPreIpoAssetStatus.open,
    latestPrice: '10',
    quantity: '1',
    valuation: '10',
    floatingPnl: '0',
    floatingPnlRate: '0',
    balance: '10',
    costPrice: '10',
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
  });

  tearDown(Get.reset);

  testWidgets('Pre-IPO 列表加载更多展示缩小版 Logo loading，不展示 Material 转圈',
      (tester) async {
    final controller = _StubPreIpoController();
    controller.holdings.assignAll([_holding()]);
    controller.holdingLoadingMore.value = true;
    Get.put<MSXWalletPreIpoController>(controller);

    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const Scaffold(body: MSXWalletPreIpoPage()),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();

    final logo = tester.widget<MSXLogoLoadingIndicator>(
      find.byType(MSXLogoLoadingIndicator),
    );
    expect(logo.size, 18);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
