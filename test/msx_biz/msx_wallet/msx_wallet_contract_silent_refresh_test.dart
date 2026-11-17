import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 用 Completer 控制余额返回时机，不发真实请求；折算直接返回原值，不依赖汇率缓存。
class _FakeRepository extends MSXWalletRepository {
  final balanceCalls = <Completer<List<MSXWalletContractModel?>?>>[];
  final urls = <String>[];
  String coupon = '0';

  @override
  Future<String> fetchCouponBalanceText({bool isU = true}) async => coupon;

  @override
  Future<List<MSXWalletContractModel?>?> getFuturesUOrBHaveAmountCoinList({
    required String urlStr,
  }) {
    urls.add(urlStr);
    final completer = Completer<List<MSXWalletContractModel?>?>();
    balanceCalls.add(completer);
    return completer.future;
  }

  @override
  String? calculatePricingCurrency(String coinName, String coinAmount) =>
      coinAmount;
}

MSXWalletContractModel _balance(String coin, String wallet) {
  return MSXWalletContractModel()
    ..coin = coin
    ..walletBalance = wallet
    ..totalAmount = wallet
    ..convertUsdtAmount = wallet
    ..convertBtcAmount = '0'
    ..notProfit = '0'
    ..amount = wallet
    ..bonus = '0'
    ..coupon = '0';
}

MSXWalletContractCoinModel _row(String name, String wallet) {
  return MSXWalletContractCoinModel()
    ..futuresName = name
    ..futuresLogo = '$name.png'
    ..precision = 8
    ..balanceAmount = wallet
    ..unrealizedProfitLossAmount = '0'
    ..accountEquityAmount = '0'
    ..freeMarginAmount = '0'
    ..bonus = '0'
    ..coupon = '0';
}

/// 让控制器内部先 await 的卡券请求完成，余额请求才会发出。
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late MSXUserInfoModel? previousUser;
  late _FakeRepository repository;
  late MSXWalletContractController controller;

  setUp(() {
    Get.testMode = true;
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    repository = _FakeRepository();
  });

  tearDown(() {
    controller.onClose();
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  /// 控制器构造时会读取全局 kGlobalRef（折算零值文案），先挂载 ProviderScope 注入。
  /// 之后创建控制器并放入一份已成功加载的资产行。
  Future<void> setUpController(
    WidgetTester tester,
    List<MSXWalletContractCoinModel> rows,
  ) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Consumer(builder: (ctx, ref, child) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ),
    ));
    controller = MSXWalletContractController()..repository = repository;
    controller.debugMarkLoaded(rows: rows);
  }

  String? walletOf(String name) => controller.oldList
      .firstWhere((e) => e?.futuresName == name)
      ?.balanceAmount;

  group('普通合约静默刷新', () {
    testWidgets('成功时替换余额，并在 USDT 行写入卡券，不改 loading', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10')]);
        repository.coupon = '5.1';

        final future = controller.refreshSilently();
        await _flush();
        repository.balanceCalls.single.complete([_balance('usdt', '25.5')]);
        await future;

        expect(walletOf('USDT'), '25.5');
        expect(controller.oldList.single?.coupon, '5.1');
        expect(controller.oldList.single?.futuresLogo, 'USDT.png');
        expect(controller.isWaitingLoad.value, isFalse);
        expect(controller.list.single?.balanceAmount, '25.5');
      });
    });

    testWidgets('响应里没有返回的币种重置为 0，不保留旧余额', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10'), _row('BTC', '3')]);

        final future = controller.refreshSilently();
        await _flush();
        repository.balanceCalls.single.complete([_balance('usdt', '12')]);
        await future;

        expect(walletOf('USDT'), '12');
        expect(walletOf('BTC'), '0');
        // 有余额的排在余额为 0 的前面。
        expect(controller.oldList.first?.futuresName, 'USDT');
      });
    });

    testWidgets('请求失败或返回 null 时保留旧数据', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10')]);

        var future = controller.refreshSilently();
        await _flush();
        repository.balanceCalls.last.completeError(StateError('network'));
        await future;
        expect(walletOf('USDT'), '10');

        future = controller.refreshSilently();
        await _flush();
        repository.balanceCalls.last.complete(null);
        await future;
        expect(walletOf('USDT'), '10');
        expect(controller.isWaitingLoad.value, isFalse);
      });
    });

    testWidgets('未完成首次加载或未登录时不请求', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10')]);

        controller.isWaitingLoad.value = true;
        await controller.refreshSilently();
        expect(repository.balanceCalls, isEmpty);

        controller.isWaitingLoad.value = false;
        MSXUserInfoCase().setUserInfoCase = null;
        await controller.refreshSilently();
        expect(repository.balanceCalls, isEmpty);
      });
    });

    testWidgets('手动刷新开始后，此前发出的静默结果被丢弃', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10')]);

        final silent = controller.refreshSilently();
        await _flush();
        // 切换合约类型、下拉刷新、回到前台都会走 onRefresh，它开头就递增代次。
        controller.debugBeginManualRefresh();
        repository.balanceCalls.single.complete([_balance('usdt', '99')]);
        await silent;

        expect(walletOf('USDT'), '10', reason: '过期的静默结果不得覆盖');
      });
    });

    testWidgets('请求使用发起时的合约类型地址', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10')]);

        final future = controller.refreshSilently();
        await _flush();
        repository.balanceCalls.single.complete([_balance('usdt', '1')]);
        await future;

        expect(repository.urls.single, controller.apiUrl.value);
      });
    });
  });

  group('普通合约轮询启停', () {
    testWidgets('重复 start 只有一个轮询，stop 后停止，可重新 start', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10')]);

        controller.startPolling();
        controller.startPolling();
        expect(controller.isPolling, isTrue);

        controller.stopPolling();
        expect(controller.isPolling, isFalse);

        controller.startPolling();
        expect(controller.isPolling, isTrue);
        controller.stopPolling();
      });
    });

    testWidgets('Controller 关闭时释放 Timer', (tester) async {
      await tester.runAsync(() async {
        await setUpController(tester, [_row('USDT', '10')]);

        controller.startPolling();
        controller.onClose();
        expect(controller.isPolling, isFalse);
      });
    });
  });
}
