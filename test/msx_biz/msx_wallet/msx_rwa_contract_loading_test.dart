import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 用 Completer 控制开通查询和余额列表各自的返回时机，不发真实请求。
/// 余额成功只返回空列表：非空列表会触发补 logo，它依赖本地存储和网络，无法注入。
class _FakeContractRepository extends MSXWalletRepository {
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

/// 页面上一次成功加载留下的余额，用来验证失败或未开通时会被清掉。
const _previousBalance = MSXRwaContractBalance(
  coin: 'usdt',
  walletBalance: '10',
  availableBalance: '10',
  bonus: '0',
  coupon: '0',
);

/// 让开通查询返回后的余额请求发出。
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late MSXUserInfoModel? previousUser;
  late _FakeContractRepository repository;
  late MSXWalletRwaController controller;

  setUp(() {
    previousUser = MSXUserInfoCase().getUserInfoCase;
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
      ..userId = 1
      ..token = 'mock-token';
    repository = _FakeContractRepository();
    controller = MSXWalletRwaController(
      MSXWalletRwaAccountType.contract,
      repository: repository,
    );
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = previousUser;
  });

  /// 模拟页面已有一份成功的余额。
  void seedPreviousBalance() {
    controller.contractBalances.assignAll([_previousBalance]);
    controller.contractLogos['usdt'] = 'usdt.png';
    controller.contractKind.value = MSXRwaContractViewKind.success;
  }

  test('已开通时再请求余额列表，成功后为 success', () async {
    final future = controller.loadBalance();
    expect(repository.balanceCalls, isEmpty);
    repository.accountCalls.single.complete(_opened);
    await _flush();
    expect(repository.balanceCalls, hasLength(1));
    repository.balanceCalls.single.complete(const []);
    await future;
    expect(controller.contractKind.value, MSXRwaContractViewKind.success);
    expect(controller.contractBalances, isEmpty);
  });

  test('账户 data 为 null 或 open 为 false 时判定未开通，不请求余额', () async {
    for (final account in [
      null,
      const MSXRwaContractAccountInfo(open: false),
    ]) {
      seedPreviousBalance();
      final future = controller.loadBalance();
      repository.accountCalls.last.complete(account);
      await future;
      expect(controller.contractKind.value, MSXRwaContractViewKind.notOpened);
      expect(controller.contractBalances, isEmpty);
      expect(controller.visibleContractBalances, isEmpty);
    }
    expect(repository.balanceCalls, isEmpty);
  });

  test('开通查询抛错时判定失败，不当成未开通', () async {
    seedPreviousBalance();
    final future = controller.loadBalance();
    repository.accountCalls.single.completeError(StateError('account'));
    await future;
    expect(controller.contractKind.value, MSXRwaContractViewKind.failed);
    expect(controller.contractBalances, isEmpty);
    expect(controller.contractLogos, isEmpty);
    expect(repository.balanceCalls, isEmpty);
  });

  test('余额列表抛错或返回 null 时判定失败，并清掉上一次余额', () async {
    for (final fail in <void Function(Completer<List<MSXRwaContractBalance>?>)>[
      (call) => call.completeError(StateError('balance')),
      (call) => call.complete(null),
    ]) {
      seedPreviousBalance();
      final future = controller.loadBalance();
      repository.accountCalls.last.complete(_opened);
      await _flush();
      fail(repository.balanceCalls.last);
      await future;
      expect(controller.contractKind.value, MSXRwaContractViewKind.failed);
      expect(controller.contractBalances, isEmpty);
      expect(controller.contractLogos, isEmpty);
    }
  });

  test('旧请求晚返回时不覆盖新请求的结果', () async {
    final first = controller.loadBalance();
    // 下拉刷新强制重新发起，作废进行中的旧请求。
    final second = controller.loadBalance(force: true);
    expect(repository.accountCalls, hasLength(2));

    repository.accountCalls.last.complete(_opened);
    await _flush();
    repository.balanceCalls.single.complete(const []);
    await second;
    expect(controller.contractKind.value, MSXRwaContractViewKind.success);

    repository.accountCalls.first.completeError(StateError('stale'));
    await first;
    expect(controller.contractKind.value, MSXRwaContractViewKind.success);
    expect(repository.balanceCalls, hasLength(1));
  });

  test('开通查询进行中被清空时，返回结果不再写回也不请求余额', () async {
    final future = controller.loadBalance();
    controller.clearContract();
    repository.accountCalls.single.complete(_opened);
    await future;
    expect(controller.contractKind.value, MSXRwaContractViewKind.cleared);
    expect(repository.balanceCalls, isEmpty);
  });

  test('余额请求进行中退出登录时按清空处理', () async {
    final future = controller.loadBalance();
    repository.accountCalls.single.complete(_opened);
    await _flush();
    MSXUserInfoCase().setUserInfoCase = null;
    repository.balanceCalls.single.complete(const []);
    await future;
    expect(controller.contractKind.value, MSXRwaContractViewKind.cleared);
    expect(controller.contractBalances, isEmpty);
  });

  test('未登录时直接清空，不发请求', () async {
    seedPreviousBalance();
    MSXUserInfoCase().setUserInfoCase = null;
    await controller.loadBalance();
    expect(repository.accountCalls, isEmpty);
    expect(controller.contractKind.value, MSXRwaContractViewKind.cleared);
    expect(controller.contractBalances, isEmpty);
    expect(controller.contractLogos, isEmpty);
  });
}
