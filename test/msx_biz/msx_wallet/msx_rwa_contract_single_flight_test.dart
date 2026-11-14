import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 用 Completer 控制开通查询和余额返回时机，并统计各接口的请求次数，不发真实请求。
/// 余额成功只返回空列表：非空列表会触发补 logo，它依赖本地存储和网络，无法注入。
class _FakeRepository extends MSXWalletRepository {
  final accountCalls = <Completer<MSXRwaContractAccountInfo?>>[];
  final balanceCalls = <Completer<List<MSXRwaContractBalance>?>>[];

  @override
  Future<MSXRwaContractAccountInfo?> getRwaContractAccountInfo() {
    final completer = Completer<MSXRwaContractAccountInfo?>();
    accountCalls.add(completer);
    return completer.future;
  }

  @override
  Future<List<MSXRwaContractBalance>?> getRwaContractBalances() {
    final completer = Completer<List<MSXRwaContractBalance>?>();
    balanceCalls.add(completer);
    return completer.future;
  }
}

const _opened = MSXRwaContractAccountInfo(open: true);
const _notOpened = MSXRwaContractAccountInfo(open: false);

/// 让开通查询返回后的余额请求发出。
Future<void> _flush() => Future<void>.delayed(Duration.zero);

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
    controller = MSXWalletRwaController(
      MSXWalletRwaAccountType.contract,
      repository: repository,
    );
  });

  tearDown(() {
    controller.onClose();
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  group('RWA 合约加载去重', () {
    test('进入页面时 Controller 创建、Tab 回调、visible/active 连续触发，只查一次开通状态', () async {
      // 对应抓包：同一次进入内 account/info 在 3 个时刻共发出 4 次。
      final futures = [
        controller.loadBalance(),
        controller.loadBalance(),
        controller.loadBalance(),
        controller.loadBalance(),
      ];
      expect(repository.accountCalls, hasLength(1));

      repository.accountCalls.single.complete(_opened);
      await _flush();
      expect(repository.balanceCalls, hasLength(1));
      repository.balanceCalls.single.complete(const []);
      await Future.wait(futures);

      expect(controller.contractKind.value, MSXRwaContractViewKind.success);
      expect(repository.accountCalls, hasLength(1));
      expect(repository.balanceCalls, hasLength(1));
    });

    test('加载结束后再次进入会重新请求，不复用已完成的结果', () async {
      final first = controller.loadBalance();
      repository.accountCalls.single.complete(_notOpened);
      await first;
      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened);

      final second = controller.loadBalance();
      expect(repository.accountCalls, hasLength(2));
      repository.accountCalls.last.complete(_notOpened);
      await second;
    });

    test('加载失败后也会清掉登记，下次能重新请求', () async {
      final first = controller.loadBalance();
      repository.accountCalls.single.completeError(StateError('account'));
      await first;
      expect(controller.contractKind.value, MSXRwaContractViewKind.failed);

      final second = controller.loadBalance();
      expect(repository.accountCalls, hasLength(2));
      repository.accountCalls.last.complete(_notOpened);
      await second;
      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened);
    });

    test('下拉刷新（force）不复用在途请求，旧结果被丢弃', () async {
      final background = controller.loadBalance();
      final pull = controller.refreshBalance();
      expect(repository.accountCalls, hasLength(2));

      repository.accountCalls.last.complete(_opened);
      await _flush();
      repository.balanceCalls.single.complete(const []);
      expect(await pull, isTrue);
      expect(controller.contractKind.value, MSXRwaContractViewKind.success);

      // 被取代的旧请求晚返回，不能把状态改回未开通。
      repository.accountCalls.first.complete(_notOpened);
      await background;
      expect(controller.contractKind.value, MSXRwaContractViewKind.success);
      expect(repository.balanceCalls, hasLength(1));
    });

    test('清空后不复用被作废的在途请求', () async {
      final stale = controller.loadBalance();
      controller.clearContract();

      final fresh = controller.loadBalance();
      expect(repository.accountCalls, hasLength(2));

      repository.accountCalls.last.complete(_notOpened);
      await fresh;
      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened);

      repository.accountCalls.first.complete(_opened);
      await stale;
      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened,
          reason: '作废的旧结果不得写回');
    });

    test('未登录直接清空，不发请求也不留下在途登记', () async {
      MSXUserInfoCase().setUserInfoCase = null;
      await controller.loadBalance();
      await controller.loadBalance();
      expect(repository.accountCalls, isEmpty);
      expect(controller.contractKind.value, MSXRwaContractViewKind.cleared);
    });
  });

  group('RWA 合约轮询跟随开通状态', () {
    test('未开通时登记轮询也不创建 Timer', () async {
      controller.startContractPolling();
      expect(controller.isPollingContract, isFalse, reason: '首次加载未完成，开通状态未知');

      final future = controller.loadBalance();
      repository.accountCalls.single.complete(_notOpened);
      await future;

      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened);
      expect(controller.isPollingContract, isFalse);
      expect(repository.balanceCalls, isEmpty);
    });

    test('开通查询失败时不轮询', () async {
      controller.startContractPolling();
      final future = controller.loadBalance();
      repository.accountCalls.single.completeError(StateError('account'));
      await future;
      expect(controller.isPollingContract, isFalse);
    });

    test('已开通且加载成功后自动启动轮询，无需页面重新调用', () async {
      controller.startContractPolling();
      expect(controller.isPollingContract, isFalse);

      final future = controller.loadBalance();
      repository.accountCalls.single.complete(_opened);
      await _flush();
      repository.balanceCalls.single.complete(const []);
      await future;

      expect(controller.contractKind.value, MSXRwaContractViewKind.success);
      expect(controller.isPollingContract, isTrue);
    });

    test('页面没有登记轮询意图时，加载成功也不启动', () async {
      final future = controller.loadBalance();
      repository.accountCalls.single.complete(_opened);
      await _flush();
      repository.balanceCalls.single.complete(const []);
      await future;
      expect(controller.isPollingContract, isFalse);
    });

    test('离开页面停止轮询，之后的加载成功不会重新启动', () async {
      controller.startContractPolling();
      var future = controller.loadBalance();
      repository.accountCalls.last.complete(_opened);
      await _flush();
      repository.balanceCalls.last.complete(const []);
      await future;
      expect(controller.isPollingContract, isTrue);

      controller.stopContractPolling();
      expect(controller.isPollingContract, isFalse);

      future = controller.loadBalance();
      repository.accountCalls.last.complete(_opened);
      await _flush();
      repository.balanceCalls.last.complete(const []);
      await future;
      expect(controller.isPollingContract, isFalse);
    });

    test('轮询中重新加载变为未开通时停止轮询', () async {
      controller.startContractPolling();
      var future = controller.loadBalance();
      repository.accountCalls.last.complete(_opened);
      await _flush();
      repository.balanceCalls.last.complete(const []);
      await future;
      expect(controller.isPollingContract, isTrue);

      future = controller.refreshBalance();
      repository.accountCalls.last.complete(_notOpened);
      await future;
      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened);
      expect(controller.isPollingContract, isFalse);
    });

    test('退出登录清空后停止轮询', () async {
      controller.startContractPolling();
      final future = controller.loadBalance();
      repository.accountCalls.single.complete(_opened);
      await _flush();
      repository.balanceCalls.single.complete(const []);
      await future;
      expect(controller.isPollingContract, isTrue);

      controller.clearContract();
      expect(controller.isPollingContract, isFalse);
    });

    test('RWA 现货实例不轮询', () async {
      final spot = MSXWalletRwaController(
        MSXWalletRwaAccountType.spot,
        repository: repository,
      );
      addTearDown(spot.onClose);
      spot.startContractPolling();
      expect(spot.isPollingContract, isFalse);
    });
  });
}
