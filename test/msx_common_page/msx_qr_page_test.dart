import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common_page/msx_qr_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
const _previewKey = ValueKey('test-camera-preview');

void main() {
  setUp(() async => Lokalise.initMock());

  Future<GoRouter> openScanner(
    WidgetTester tester, {
    required bool permissionGranted,
    required List<String> permissionCalls,
    required ValueChanged<ValueChanged<BarcodeCapture>> captureDetector,
    required ValueChanged<String?> onResult,
  }) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_permissions, (call) async {
      permissionCalls.add(call.method);
      switch (call.method) {
        case 'checkPermissionStatus':
          return permissionGranted ? 1 : 0;
        case 'requestPermissions':
          return {1: 0};
        default:
          throw UnsupportedError(call.method);
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_permissions, null));

    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                onResult(await context.push<String>('/scan')),
            child: const Text('Open scanner'),
          ),
        ),
      ),
      GoRoute(
        path: '/scan',
        builder: (_, __) => MSXQrPage(
          cameraPreviewBuilder: (onDetect) {
            captureDetector(onDetect);
            return const SizedBox.expand(key: _previewKey);
          },
        ),
      ),
    ]);
    addTearDown(router.dispose);

    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open scanner'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return router;
  }

  testWidgets('未授权时显示权限入口，拒绝后仍不启动预览', (tester) async {
    final calls = <String>[];
    await openScanner(
      tester,
      permissionGranted: false,
      permissionCalls: calls,
      captureDetector: (_) => fail('未获权限时不应构建相机预览'),
      onResult: (_) {},
    );

    expect(calls, ['checkPermissionStatus']);
    expect(find.byKey(_previewKey), findsNothing);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(calls, [
      'checkPermissionStatus',
      'checkPermissionStatus',
      'requestPermissions',
    ]);
    expect(find.byType(ElevatedButton), findsOneWidget);
    expect(find.byKey(_previewKey), findsNothing);
  });

  testWidgets('普通扫码原样返回旧支付码文本', (tester) async {
    final results = <String?>[];
    late ValueChanged<BarcodeCapture> detect;
    await openScanner(
      tester,
      permissionGranted: true,
      permissionCalls: [],
      captureDetector: (callback) => detect = callback,
      onResult: results.add,
    );

    const payload = 'fixture-704-VN';
    detect(const BarcodeCapture(barcodes: [Barcode(rawValue: payload)]));
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();

    expect(results, [payload]);
    expect(find.text('Open scanner'), findsOneWidget);
  });

  for (final leaveEarly in [false, true]) {
    testWidgets('重复识别或提前退出不会影响上一页 (提前退出=$leaveEarly)', (tester) async {
      final results = <String?>[];
      late ValueChanged<BarcodeCapture> detect;
      final router = await openScanner(
        tester,
        permissionGranted: true,
        permissionCalls: [],
        captureDetector: (callback) => detect = callback,
        onResult: results.add,
      );
      expect(find.byKey(_previewKey), findsOneWidget);

      detect(const BarcodeCapture(barcodes: [Barcode(rawValue: 'first')]));
      detect(const BarcodeCapture(barcodes: [Barcode(rawValue: 'second')]));
      if (leaveEarly) {
        router.pop();
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pumpAndSettle();

      expect(results, [leaveEarly ? null : 'first']);
      expect(find.text('Open scanner'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
