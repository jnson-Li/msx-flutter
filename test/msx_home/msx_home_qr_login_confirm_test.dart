import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_home/msx_home_login_page.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

/// 记录扫码登录状态上报的请求替身，由测试控制每次请求何时、以何种结果返回。
class _FakeQrLoginRequest {
  final calls = <Map<String, String>>[];
  final completers = <Completer<MSXQrLoginClient?>>[];

  Future<MSXQrLoginClient?> call({
    required String qrKey,
    required String sign,
    required String scanStatus,
    required String timestamp,
  }) {
    calls.add({'qrKey': qrKey, 'sign': sign, 'scanStatus': scanStatus});
    final completer = Completer<MSXQrLoginClient?>();
    completers.add(completer);
    return completer.future;
  }
}

const _homeText = 'home';
const _successToast = '扫码登录成功';
const _errorToast = '二维码已失效或扫描功能出现故障';

void main() {
  late _FakeQrLoginRequest repository;
  late GoRouter router;
  late List<String> signedTexts;
  Object? signError;

  setUp(() async {
    await Lokalise.initMock();
    repository = _FakeQrLoginRequest();
    signedTexts = [];
    signError = null;
    MSXLoading.config(false);
    // 固定指示器、关闭动画，避免无限旋转干扰 pumpAndSettle
    EasyLoading.instance
      ..indicatorWidget = const SizedBox(width: 24, height: 24)
      ..animationDuration = Duration.zero;
  });

  Future<String> fakeSigner({required String text, required String key}) async {
    signedTexts.add(text);
    final error = signError;
    if (error != null) throw error;
    return 'signed';
  }

  // 首页 → 确认页的真实路由栈，用于验证确认/取消后页面是否关闭；
  // 外层 Overlay 与应用一致，供全局 Toast 与 Loading 使用。
  Future<void> pumpConfirmPage(WidgetTester tester) async {
    router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text(_homeText)),
        ),
        GoRoute(
          path: '/qr',
          builder: (_, __) => MSXHomeLoginPage(
            isSuccress: true,
            qrKey: 'qr-key',
            privateKey: 'private-key',
            qrLoginRequest: repository.call,
            signer: fakeSigner,
          ),
        ),
      ],
    );
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        builder: (context, child) => EasyLoading.init()(
          context,
          Overlay(initialEntries: [OverlayEntry(builder: (_) => child!)]),
        ),
      ),
    ));
    // 路由解析为异步，首页渲染完成后再进入确认页
    await tester.pumpAndSettle();
    router.push('/qr');
    await tester.pumpAndSettle();
    expect(find.text('确认登录'), findsOneWidget);
  }

  // 等待 Toast 的 2 秒自动消失计时结束，避免测试结束时残留计时器
  Future<void> flushToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  group('扫码登录确认操作', () {
    testWidgets('确认成功：请求期间展示 Loading 且重复点击只发起一次请求，成功后提示并关闭页面', (tester) async {
      await pumpConfirmPage(tester);

      await tester.tap(find.text('确认登录'));
      await tester.pump();
      // 全局 Loading 允许点击穿透，再次点击确认与取消都不得产生新请求
      await tester.tap(find.text('确认登录'), warnIfMissed: false);
      await tester.tap(find.text('取消'), warnIfMissed: false);
      await tester.pump();

      expect(EasyLoading.isShow, true);
      expect(repository.calls, hasLength(1));
      expect(repository.calls.single['scanStatus'], '3');
      expect(repository.calls.single['qrKey'], 'qr-key');
      expect(repository.calls.single['sign'], 'signed');
      expect(signedTexts.single, startsWith('timestamp='));
      expect(signedTexts.single, endsWith('&qrKey=qr-key'));

      repository.completers.single.complete(MSXQrLoginClient());
      await tester.pumpAndSettle();

      expect(EasyLoading.isShow, false);
      expect(find.text(_successToast), findsOneWidget);
      expect(find.text(_homeText), findsOneWidget);
      expect(find.text('确认登录'), findsNothing);
      await flushToast(tester);
    });

    testWidgets('接口失败：关闭 Loading，提示错误并关闭页面', (tester) async {
      await pumpConfirmPage(tester);

      await tester.tap(find.text('确认登录'));
      await tester.pump();
      repository.completers.single.completeError(Exception('network'));
      await tester.pumpAndSettle();

      expect(EasyLoading.isShow, false);
      expect(find.text(_errorToast), findsOneWidget);
      expect(find.text(_successToast), findsNothing);
      expect(find.text(_homeText), findsOneWidget);
      await flushToast(tester);
    });

    testWidgets('签名失败：不调用登录接口，提示错误并关闭页面', (tester) async {
      signError = Exception('sign failed');
      await pumpConfirmPage(tester);

      await tester.tap(find.text('确认登录'));
      await tester.pumpAndSettle();

      expect(repository.calls, isEmpty);
      expect(EasyLoading.isShow, false);
      expect(find.text(_errorToast), findsOneWidget);
      expect(find.text(_homeText), findsOneWidget);
      await flushToast(tester);
    });

    testWidgets('请求返回前页面已关闭：不再弹提示，也不额外关闭其他页面', (tester) async {
      await pumpConfirmPage(tester);

      await tester.tap(find.text('确认登录'));
      await tester.pump();
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text(_homeText), findsOneWidget);

      repository.completers.single.complete(MSXQrLoginClient());
      await tester.pumpAndSettle();

      expect(EasyLoading.isShow, false);
      expect(find.text(_successToast), findsNothing);
      expect(find.text(_homeText), findsOneWidget);
    });
  });

  group('扫码登录取消操作', () {
    testWidgets('取消：以取消状态通知服务端并立即关闭页面，接口失败不影响首页', (tester) async {
      await pumpConfirmPage(tester);

      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();

      expect(find.text(_homeText), findsOneWidget);
      expect(repository.calls, hasLength(1));
      expect(repository.calls.single['scanStatus'], '2');
      expect(EasyLoading.isShow, false);

      repository.completers.single.completeError(Exception('network'));
      await tester.pumpAndSettle();
      expect(find.text(_homeText), findsOneWidget);
      expect(find.text(_errorToast), findsNothing);
    });
  });
}
