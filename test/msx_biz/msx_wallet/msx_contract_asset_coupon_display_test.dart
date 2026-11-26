import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_contract_item.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_rwa_page.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _ContractController extends MSXWalletContractController {
  // 资产行测试只读取已填充的状态，隔离真实控制器的网络、存储和事件订阅。
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _RwaController extends MSXWalletRwaController {
  _RwaController() : super(MSXWalletRwaAccountType.contract);

  // 使用预置余额，隔离真实控制器的余额查询与登录订阅。
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void gettingStatus() {}

  @override
  Future<void> loadBalance({bool force = false}) async {}
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    final interceptors = MSXRequest().dioForTesting.interceptors;
    final mock = dio.InterceptorsWrapper(onRequest: (options, handler) {
      handler.resolve(dio.Response(
        requestOptions: options,
        statusCode: 200,
        data: {'code': 200, 'data': const <Object>[]},
      ));
    });
    interceptors.insert(0, mock);
    addTearDown(() => interceptors.remove(mock));
  });
  tearDown(Get.reset);

  Widget host(Widget child) => ProviderScope(
        overrides: [
          fiatConvertProvider.overrideWith((_) => 'usd'),
          coinCovertDataProvider.overrideWith((_) => 'usdt'),
        ],
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            locale: const Locale('zh', 'CN'),
            navigatorObservers: [defaultLifecycleObserver],
            home: Consumer(builder: (_, ref, __) {
              kGlobalRef = ref;
              return Scaffold(body: child);
            }),
          ),
        ),
      );

  void expectTrialWithoutDeduction(WidgetTester tester, Finder page) {
    final l10n = Lt.of(tester.element(page));
    expect(find.text(l10n.futures_contract_bill), findsWidgets);
    expect(find.text(l10n.flutter_wallet_deductions), findsNothing);
    expect(find.text('37.25'), findsOneWidget);
    expect(find.text('128.5'), findsNothing);
  }

  testWidgets('普通合约资产行保留体验金，移除抵扣金', (tester) async {
    await tester.pumpWidget(host(const SizedBox.shrink()));
    await tester.pumpAndSettle();
    final controller =
        Get.put<MSXWalletContractController>(_ContractController());
    controller.balanceModel.value.isShowAsset.value = true;
    await tester.pumpWidget(host(const MSXWalletContractItemWidget(
      futuresLogo: '',
      futuresName: 'USDT',
      sort: 1,
      accountEquityAmount: '80',
      freeMarginAmount: '40',
      bonus: '37.25',
      coupon: '128.5',
      isShowAsset: true,
      type: 'U',
    )));
    await tester.pumpAndSettle();
    expectTrialWithoutDeduction(
        tester, find.byType(MSXWalletContractItemWidget));
  });

  testWidgets('RWA 合约资产页面保留体验金，移除抵扣金', (tester) async {
    final controller = _RwaController()
      ..contractKind.value = MSXRwaContractViewKind.success
      ..isShowAsset.value = true
      ..contractBalances.assignAll(const [
        MSXRwaContractBalance(
          coin: 'USDT',
          walletBalance: '80',
          availableBalance: '40',
          bonus: '37.25',
          coupon: '128.5',
        ),
      ]);
    Get.put<MSXWalletRwaController>(
      controller,
      tag: MSXWalletRwaAccountType.contract.tag,
    );
    await tester.pumpWidget(host(
      const MSXWalletRwaPage(type: MSXWalletRwaAccountType.contract),
    ));
    await tester.pumpAndSettle();
    expectTrialWithoutDeduction(tester, find.byType(MSXWalletRwaPage));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
