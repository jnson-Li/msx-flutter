import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 用 Completer 控制余额返回时机，不发真实请求。
class _FakeRepository extends MSXWalletRepository {
  final balanceCalls = <Completer<List<MSXRwaContractBalance>?>>[];
  int accountCalls = 0;

  @override
  Future<MSXRwaContractAccountInfo?> getRwaContractAccountInfo() async {
    accountCalls++;
    return const MSXRwaContractAccountInfo(open: true);
  }

  @override
  Future<List<MSXRwaContractBalance>?> getRwaContractBalances() {
    final completer = Completer<List<MSXRwaContractBalance>?>();
    balanceCalls.add(completer);
    return completer.future;
  }
}

MSXRwaContractBalance _balance(String coin, String wallet) {
  return MSXRwaContractBalance(
    coin: coin,
    walletBalance: wallet,
    availableBalance: wallet,
    bonus: '0',
    coupon: '0',
    notProfit: '1',
    amount: wallet,
  );
}

void main() {
  late MSXUserInfoModel? previousUser;
  late _FakeRepository repository;
  late MSXWalletRwaController controller;

  setUp(() {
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

  MSXWalletRwaController build(MSXWalletRwaAccountType type) {
    controller = MSXWalletRwaController(type, repository: repository);
    return controller;
  }

  /// 模拟页面已有一份成功的余额。
  void seed(List<MSXRwaContractBalance> balances) {
    controller.contractBalances.assignAll(balances);
    controller.contractLogos['usdt'] = 'usdt.png';
    controller.contractKind.value = MSXRwaContractViewKind.success;
  }

  group('RWA 合约静默刷新', () {
    test('成功时直接替换余额，不重新查开通状态', () async {
      build(MSXWalletRwaAccountType.contract);
      seed([_balance('usdt', '10')]);

      final future = controller.refreshContractSilently();
      repository.balanceCalls.single.complete([_balance('usdt', '25')]);
      await future;

      expect(controller.contractBalances.single.walletBalance, '25');
      expect(controller.contractKind.value, MSXRwaContractViewKind.success);
      expect(repository.accountCalls, 0);
    });

    test('失败或返回 null 时保留旧数据，状态仍为 success', () async {
      build(MSXWalletRwaAccountType.contract);
      seed([_balance('usdt', '10')]);

      var future = controller.refreshContractSilently();
      repository.balanceCalls.last.completeError(StateError('network'));
      await future;
      expect(controller.contractBalances.single.walletBalance, '10');
      expect(controller.contractKind.value, MSXRwaContractViewKind.success);
      expect(controller.contractLogos['usdt'], 'usdt.png');

      future = controller.refreshContractSilently();
      repository.balanceCalls.last.complete(null);
      await future;
      expect(controller.contractBalances.single.walletBalance, '10');
      expect(controller.contractKind.value, MSXRwaContractViewKind.success);
    });

    test('未开通、失败、已清空时不请求', () async {
      build(MSXWalletRwaAccountType.contract);
      for (final kind in [
        MSXRwaContractViewKind.notOpened,
        MSXRwaContractViewKind.failed,
        MSXRwaContractViewKind.cleared,
      ]) {
        controller.contractKind.value = kind;
        await controller.refreshContractSilently();
      }
      expect(repository.balanceCalls, isEmpty);
    });

    test('RWA 现货实例不轮询', () async {
      build(MSXWalletRwaAccountType.spot);
      controller.startContractPolling();
      expect(controller.isPollingContract, isFalse);
      await controller.refreshContractSilently();
      expect(repository.balanceCalls, isEmpty);
    });

    test('下拉刷新开始后，此前发出的静默结果被丢弃', () async {
      build(MSXWalletRwaAccountType.contract);
      seed([_balance('usdt', '10')]);

      final silent = controller.refreshContractSilently();
      // 手动刷新递增请求序号。
      final manual = controller.loadBalance();
      await Future<void>.delayed(Duration.zero);

      repository.balanceCalls.first.complete([_balance('usdt', '99')]);
      await silent;
      expect(controller.contractBalances.single.walletBalance, '10',
          reason: '过期的静默结果不得覆盖');

      repository.balanceCalls.last.complete([_balance('usdt', '30')]);
      await manual;
      expect(controller.contractBalances.single.walletBalance, '30');
    });

    test('手动加载进行中时跳过静默刷新，结束后恢复', () async {
      build(MSXWalletRwaAccountType.contract);
      seed([_balance('usdt', '10')]);

      final manual = controller.loadBalance();
      // 开通查询返回后，手动加载的余额请求已发出且尚未返回。
      await Future<void>.delayed(Duration.zero);
      expect(repository.balanceCalls, hasLength(1));

      await controller.refreshContractSilently();
      expect(repository.balanceCalls, hasLength(1),
          reason: '手动加载进行中，静默刷新不应再发请求');

      repository.balanceCalls.single.complete([_balance('usdt', '30')]);
      await manual;

      final silent = controller.refreshContractSilently();
      expect(repository.balanceCalls, hasLength(2));
      repository.balanceCalls.last.complete([_balance('usdt', '31')]);
      await silent;
      expect(controller.contractBalances.single.walletBalance, '31');
    });

    test('退出登录后静默结果清空，不写回', () async {
      build(MSXWalletRwaAccountType.contract);
      seed([_balance('usdt', '10')]);

      final future = controller.refreshContractSilently();
      MSXUserInfoCase().setUserInfoCase = null;
      repository.balanceCalls.single.complete([_balance('usdt', '25')]);
      await future;

      expect(controller.contractKind.value, MSXRwaContractViewKind.cleared);
      expect(controller.contractBalances, isEmpty);
    });
  });

  group('RWA 合约轮询启停', () {
    test('重复 start 只有一个轮询，stop 后停止', () {
      build(MSXWalletRwaAccountType.contract);
      // 已开通且加载成功，轮询才会真正创建。未开通、失败时的行为见单飞测试文件。
      seed([_balance('usdt', '10')]);
      controller.startContractPolling();
      controller.startContractPolling();
      expect(controller.isPollingContract, isTrue);

      controller.stopContractPolling();
      expect(controller.isPollingContract, isFalse);

      controller.startContractPolling();
      expect(controller.isPollingContract, isTrue);
      controller.stopContractPolling();
    });

    test('Controller 关闭时释放 Timer', () {
      build(MSXWalletRwaAccountType.contract);
      seed([_balance('usdt', '10')]);
      controller.startContractPolling();
      expect(controller.isPollingContract, isTrue);
      controller.onClose();
      expect(controller.isPollingContract, isFalse);
    });
  });
}
