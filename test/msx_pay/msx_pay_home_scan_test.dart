import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_qr_result_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_cexpay_qr_parse_tool.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

class _PayRepository {
  final result = Completer<MSXPayQrResultModel?>();
  final requests = <String>[];

  Future<MSXPayQrResultModel?> parseQr(String qrCodeId) {
    requests.add(qrCodeId);
    return result.future;
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  Future<GoRouter> openScanner(
    WidgetTester tester,
    _PayRepository repository,
  ) async {
    MSXLoading.config(false);
    final loading = EasyLoading.instance;
    final oldIndicator = loading.indicatorWidget;
    loading.indicatorWidget = const SizedBox(width: 24, height: 24);
    addTearDown(() {
      MSXLoading.dismiss();
      loading.indicatorWidget = oldIndicator;
    });
    late MSXPayHomeController controller;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => controller.handleFeatureTap(
                context,
                MSXPayFeatureId.scan,
                null,
              ),
              child: const Text('scan'),
            ),
          ),
        ),
        GoRoute(
          path: MSXRouterManifest.scanQrPage,
          builder: (_, __) => const Scaffold(body: Text('scanner')),
        ),
        GoRoute(
          path: MSXPayRouterManifest.msxPayEnterAmount,
          builder: (_, __) => const Scaffold(body: Text('payment amount')),
        ),
        GoRoute(
          path: MSXPayRouterManifest.MSXPayGatewayConfirmPayPage,
          builder: (_, state) {
            final args = state.extra as MSXPayEnterAmountPageArgs;
            return Scaffold(
              body: Text('${args.fromType.name}:${args.qrCodeResult?.currency}'),
            );
          },
        ),
        GoRoute(
          path: '/exited',
          builder: (_, __) => const Scaffold(body: Text('exited')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (_, ref, __) {
            kGlobalRef = ref;
            controller = MSXPayHomeController(parseQr: repository.parseQr)
              ..assetOverviewModel = MSXPayAssetOverviewModel(
                assets: [MSXPayAssetItemModel(currency: 'USDT')],
              );
            return MSXAppTheme(
              theme: MSXAppThemeData.light(),
              child: MaterialApp.router(
                routerConfig: router,
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales,
                builder: EasyLoading.init(),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    expect(find.text('scanner'), findsOneWidget);
    return router;
  }

  test('Aeon 地区码不再被识别为支付码', () {
    for (final payload in ['fixture-704-VN', 'fixture-608-PH', '0002-986-BR']) {
      expect(MSXPayQRParseTool.isPayQR(payload), isFalse, reason: payload);
    }
  });

  testWidgets('旧 Aeon 码提示不支持且不进入支付流程', (tester) async {
    final repository = _PayRepository();
    final router = await openScanner(tester, repository);
    router.pop('fixture-704-VN');
    await tester.pumpAndSettle();

    final context = tester.element(find.text('scan'));
    expect(find.text(Lt.of(context).msx_pay_scan_supported_qr), findsOneWidget);
    expect(repository.requests, isEmpty);
    expect(find.text('payment amount'), findsNothing);
    expect(EasyLoading.isShow, isFalse);
  });

  testWidgets('网关扫码仍只解析一次并进入网关确认页', (tester) async {
    final repository = _PayRepository();
    final router = await openScanner(tester, repository);
    router.pop('https://example.invalid/gateway?jupay=1&qr=fixture-gateway');
    await tester.pumpAndSettle();

    expect(repository.requests, ['fixture-gateway']);
    repository.result.complete(MSXPayQrResultModel(currency: 'USDT', amount: 1));
    await tester.pumpAndSettle();

    expect(find.text('gatewayScanPay:USDT'), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
  });

  for (final viaCloseButton in [false, true]) {
    testWidgets('取消扫码不解析、不弹窗 (close=$viaCloseButton)', (tester) async {
      final repository = _PayRepository();
      final router = await openScanner(tester, repository);
      if (viaCloseButton) {
        router.pop(tester.element(find.text('scanner')));
      } else {
        router.pop();
      }
      await tester.pumpAndSettle();

      expect(repository.requests, isEmpty);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('scan'), findsOneWidget);
    });
  }

  testWidgets('不支持的支付码弹出提示且不请求解析', (tester) async {
    final repository = _PayRepository();
    final router = await openScanner(tester, repository);
    router.pop('not-a-payment-qr');
    await tester.pumpAndSettle();

    final context = tester.element(find.text('scan'));
    expect(find.text(Lt.of(context).msx_pay_scan_supported_qr), findsOneWidget);
    expect(repository.requests, isEmpty);
  });

  testWidgets('有效支付码只解析一次，并进入金额输入页', (tester) async {
    final repository = _PayRepository();
    final router = await openScanner(tester, repository);
    router.pop('jupay:test-qr');
    await tester.pumpAndSettle();

    expect(repository.requests, ['jupay:test-qr']);
    repository.result.complete(MSXPayQrResultModel(currency: 'USDT'));
    await tester.pumpAndSettle();

    expect(find.text('payment amount'), findsOneWidget);
    expect(EasyLoading.isShow, isFalse);
  });

  testWidgets('支付页退出后，迟到的解析结果不会弹窗或跳转', (tester) async {
    final repository = _PayRepository();
    final router = await openScanner(tester, repository);
    router.pop('jupay:test-qr');
    await tester.pumpAndSettle();
    expect(repository.requests, ['jupay:test-qr']);

    router.go('/exited');
    await tester.pumpAndSettle();
    expect(find.text('scan'), findsNothing);
    repository.result.complete(MSXPayQrResultModel(currency: 'USDT'));
    await tester.pumpAndSettle();

    expect(find.text('exited'), findsOneWidget);
    expect(find.text('payment amount'), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(EasyLoading.isShow, isFalse);
    expect(tester.takeException(), isNull);
  });
}
