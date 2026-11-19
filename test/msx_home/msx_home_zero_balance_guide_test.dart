import 'package:msx/msx_home/msx_new/msx_widget/msx_home_head_widget.dart';
import 'package:msx/msx_home/msx_deposit/msx_controller/msx_home_deposit_guide_controller.dart';
import 'dart:async';
import 'dart:ffi';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_balance_skeleton.dart';

import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_profit_loss_analysis_model.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home/msx_deposit/msx_widget/msx_deposit_assets_limit.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_home_balance_card_controller.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_balance_view.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    MMKVPluginPlatform.instance ??= _EmptyPreferences();
    await MSXMMKVUtil.initialize(rootDir: 'home-balance-test');
  });
  setUp(() {
    Get.testMode = true;
    // 折合法币可能触发汇率补拉，使用本地空响应隔离外部服务。
    final dio = MSXRequest().dioForTesting;
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 0, 'result': <String, dynamic>{}}));
    });
    dio.interceptors.insert(0, interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
    final previous = MSXUserInfoCase().getUserInfoCase;
    final oldBalance = MSXAssetsCommon.totalUsdtAmount;
    addTearDown(() {
      MSXUserInfoCase().setUserInfoCase = previous;
      MSXAssetsCommon.totalUsdtAmount = oldBalance;
      Get.reset();
    });
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-session');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('sensors_analytics_flutter_plugin'),
        (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(
        const MethodChannel('sensors_analytics_flutter_plugin'), null));
  });

  for (final amount in [
    '0',
    '0.0000',
    '2',
    '4.9999',
    '5',
    '128.50',
    '0.000000000000000000000000000000000001',
    null,
    'error',
    'missing'
  ]) {
    testWidgets('资产接口返回 $amount 时仅零资产展示充值引导', (tester) async {
      final response = Completer<MSXProfitLossAnalysisModel?>();
      var nextResponse = response;
      var requests = 0;
      final controller = _IsolatedController(balanceFetcher: ({
        String quoteCurrency = 'btc',
        int type = 7,
      }) {
        requests++;
        expect(quoteCurrency, 'usdt');
        expect(type, 1);
        return nextResponse.future;
      });
      Get.put<MSXHomeBalanceCardController>(controller);
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const Scaffold(body: MSXHomeBalanceView()),
        ),
      ));
      // 走真实资产请求及解析链，等待时不能提前判断为零资产。
      await tester.pump();
      expect(requests, 1);
      expect(find.text('--'), findsNothing);
      expect(find.byType(MSXHomeBalanceSkeleton), findsOneWidget);
      expect(find.byType(MSXAssetsLimit), findsNothing);
      if (amount == 'error') {
        response.completeError(StateError('fixture failure'));
      } else {
        response.complete(amount == null
            ? null
            : MSXProfitLossAnalysisModel(
                totalBalanceUsdt: amount == 'missing' ? null : amount,
                totalBalanceBtc: '0',
                todayPnl: '0',
                todayPnlRate: '0',
              ));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final zero = amount == '0' || amount == '0.0000';
      expect(controller.isShowDepositCard.value, zero);
      expect(find.byType(MSXAssetsLimit), zero ? findsOneWidget : findsNothing);
      if (amount == null || amount == 'error' || amount == 'missing') {
        expect(find.text('--'), findsNothing);
        expect(find.byType(MSXHomeBalanceSkeleton), findsNothing);
        expect(find.text('加载失败'), findsOneWidget);
        nextResponse = Completer<MSXProfitLossAnalysisModel?>();
        await tester.tap(find.text('重试'));
        await tester.pump();
        expect(find.byType(MSXHomeBalanceSkeleton), findsOneWidget);
        nextResponse.complete(MSXProfitLossAnalysisModel(
            totalBalanceUsdt: '2', totalBalanceBtc: '0'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('总资产估值 (USDT)'), findsOneWidget);
      } else if (!zero) {
        expect(find.text('总资产估值 (USDT)'), findsOneWidget);
        expect(find.text(controller.balance.value), findsOneWidget);
      }
      if (amount != null && amount != 'error' && amount != 'missing') {
        expect(MSXAssetsCommon.totalUsdtAmount, amount);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('活动判断到资产查询共用骨架，正资产返回后不经过 --', (tester) async {
    final pending = <Completer<MSXProfitLossAnalysisModel?>>[];
    final controller = _IsolatedController(
        balanceFetcher: ({String quoteCurrency = 'btc', int type = 7}) {
      final response = Completer<MSXProfitLossAnalysisModel?>();
      pending.add(response);
      return response.future;
    });
    Get.put<MSXHomeBalanceCardController>(controller);
    final guide = Get.put<MSXHomeDepositGuideController>(_GuideController());
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        theme: MSXJCThemeData.light,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: const Scaffold(
            body: Column(children: [MSXHomeHeadWidget(), Text('后续内容')])),
      ),
    ));
    await tester.pump();
    final initialTop = tester.getTopLeft(find.text('后续内容')).dy;
    expect(find.byType(MSXHomeBalanceSkeleton), findsOneWidget);
    expect(pending, isEmpty);
    guide.pageType.value = HOME_HEAD_ASSETS;
    await tester.pump();
    expect(pending, hasLength(1));
    expect(find.byType(MSXHomeBalanceSkeleton), findsOneWidget);
    expect(find.text('--'), findsNothing);
    expect(tester.getTopLeft(find.text('后续内容')).dy, initialTop);
    MSXProfitLossAnalysisModel result(String amount) =>
        MSXProfitLossAnalysisModel(
            totalBalanceUsdt: amount,
            totalBalanceBtc: '0',
            todayPnl: '0',
            todayPnlRate: '0');
    pending[0].complete(result('2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MSXHomeBalanceSkeleton), findsNothing);
    expect(find.text('总资产估值 (USDT)'), findsOneWidget);
    expect(tester.getTopLeft(find.text('后续内容')).dy, closeTo(initialTop, 1));

    // 同账号刷新保留内容，切换账号则重新显示骨架，旧请求不得覆盖新账号。
    controller.updateCoinConvert('usdt');
    await tester.pump();
    expect(find.byType(MSXHomeBalanceSkeleton), findsNothing);
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(userId: 2, token: 'fixture-second');
    controller.updateCoinConvert('usdt');
    await tester.pump();
    expect(find.byType(MSXHomeBalanceSkeleton), findsOneWidget);
    pending[1].complete(result('100'));
    await tester.pump();
    expect(find.byType(MSXHomeBalanceSkeleton), findsOneWidget);
    pending[2].complete(result('0'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MSXAssetsLimit), findsOneWidget);
    controller.clearBalanceData();
    await tester.pump();
    expect(find.byType(MSXHomeBalanceSkeleton), findsOneWidget);
    expect(find.byType(MSXAssetsLimit), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    MSXHomeHeadWidget.myController = null;
  });
}

class _IsolatedController extends MSXHomeBalanceCardController {
  _IsolatedController({required HomeBalanceAnalysisFetcher balanceFetcher})
      : super(balanceFetcher: balanceFetcher);

  // 保留真实请求和结果处理，仅隔离登录订阅与本地隐私偏好初始化。
  @override
  // ignore: must_call_super
  void onInit() {}
}

/// 本用例只读未设置的资产显示偏好，不访问原生 MMKV。
class _EmptyPreferences extends MMKVPluginPlatform {
  final _handle = calloc<Uint8>().cast<Void>();
  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() => (_, __, ___, ____) => 1;
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;
  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => _handle;
  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() => (_, __) => 0;
}

class _GuideController extends MSXHomeDepositGuideController {
  @override
  void requestServerTimeAndDepositActive() {}
}
