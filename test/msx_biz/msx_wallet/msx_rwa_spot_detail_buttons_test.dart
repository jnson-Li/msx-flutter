import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_rwa_spot_detail.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 交易对列表直接返回，不发真实请求。
class _FakeMarketRepository extends MSXWalletRepository {
  _FakeMarketRepository(this.markets);

  final List<MSXSpotTicker24h> markets;

  @override
  Future<List<MSXSpotTicker24h>> getSpotCoinMarketConfig(String coin,
          {MSXSpotProduct product = MSXSpotProduct.spot}) async =>
      markets;
}

/// 公司行动状态不在本文件关注范围内：返回空结果，避免详情页发起真实网络请求。
class _NoHaltRepository extends MSXCorporateActionRepository {
  @override
  Future<Map<String, MSXCorporateActionHaltStatus>> getHaltStatus(
          String symbol) async =>
      const {};
}

void main() {
  // 构造行情模型会初始化开盘价单例，跳过其网络、时区和本地存储依赖。
  MSXOpenPriceManager.debugSkipPlatformBindings = true;

  setUp(() async {
    await Lokalise.initMock();
  });

  /// 挂载详情页：注入的 Controller 不经过 Get.put，不会触发真实余额请求。
  Future<void> mount(
    WidgetTester tester, {
    String currency = 'usdt',
    MSXNewFundingBalanceKind kind = MSXNewFundingBalanceKind.success,
    List<MSXSpotTicker24h>? markets,
  }) async {
    final repository = _FakeMarketRepository(
        markets ?? [MSXSpotTicker24h(symbol: 'aapl.m_usdt', close: '1')]);
    final controller = MSXWalletRwaController(MSXWalletRwaAccountType.spot,
        repository: repository)
      ..balanceKind.value = kind;
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      child: MaterialApp(
        navigatorObservers: [defaultLifecycleObserver],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXWalletRwaSpotDetail(
            currency: currency,
            controller: controller,
            repository: repository,
            corporateActionRepository: _NoHaltRepository()),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Lt strings(WidgetTester tester) =>
      Lt.of(tester.element(find.byType(MSXWalletRwaSpotDetail)));

  Finder button(String label) => find.ancestor(
      of: find.text(label), matching: find.byType(MSXGeneralButton));

  /// 断言按钮可点状态和设计系统背景色一致。
  void expectButton(WidgetTester tester, Finder target,
      {required MSXGeneralButtonStyle style, required bool enabled}) {
    final gesture = tester.widget<GestureDetector>(find.descendant(
        of: target, matching: find.byKey(MSXGeneralButton.tapKey)));
    expect(gesture.onTap != null, enabled);
    final expected = MSXGeneralButtonVisual.resolve(
      colors: tester.element(target).cvColors(),
      style: style,
      enabled: enabled,
      pressed: false,
    );
    final box = tester.widget<AnimatedContainer>(
        find.descendant(of: target, matching: find.byType(AnimatedContainer)));
    expect((box.decoration as BoxDecoration).color, expected.background);
  }

  testWidgets('USDT 详情底部使用设计系统按钮，划转为 secondary、交易为 primary', (tester) async {
    await mount(tester);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expectButton(tester, button(strings(tester).wallet_transfer_f),
        style: MSXGeneralButtonStyle.secondary, enabled: true);
    expectButton(tester, button(strings(tester).home_trade),
        style: MSXGeneralButtonStyle.primary, enabled: true);
  });

  testWidgets('余额未加载成功时划转禁用，交易不受影响', (tester) async {
    await mount(tester, kind: MSXNewFundingBalanceKind.failed);
    expectButton(tester, button(strings(tester).wallet_transfer_f),
        style: MSXGeneralButtonStyle.secondary, enabled: false);
    expectButton(tester, button(strings(tester).home_trade),
        style: MSXGeneralButtonStyle.primary, enabled: true);
  });

  testWidgets('没有交易对时交易禁用', (tester) async {
    await mount(tester, markets: []);
    expectButton(tester, button(strings(tester).home_trade),
        style: MSXGeneralButtonStyle.primary, enabled: false);
  });

  testWidgets('非 USDT 币种只展示交易按钮', (tester) async {
    await mount(tester, currency: 'aapl.m');
    expect(button(strings(tester).wallet_transfer_f), findsNothing);
    expectButton(tester, button(strings(tester).home_trade),
        style: MSXGeneralButtonStyle.primary, enabled: true);
  });
}
