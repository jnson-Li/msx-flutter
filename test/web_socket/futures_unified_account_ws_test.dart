import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_ws_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_futures_user_repository.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

class _StatusListener extends MSXFuturesHomeListener {
  final events = <Map<String, dynamic>>[];
  final feeInvalidations = <String?>[];

  @override
  void didInvalidateFuturesFeeDeduction(String? productLine) {
    feeInvalidations.add(productLine);
  }

  @override
  void didReceiveRwaMarketState(Map<String, dynamic> data, String? symbol) {
    events.add({...data, if (symbol != null) 'matchedSymbol': symbol});
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ordinary = MSXKlineMarketType.uType;
  const rwa = MSXKlineMarketType.rwaFutures;

  setUp(() {
    final previousBlocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
    final previousAccount = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() {
      MSXUserInfoCase().setUserInfoCase = previousAccount;
      MSXEnvironmentSwitchGate.blocked = previousBlocked;
    });
  });

  testWidgets('普通和 RWA 私有订阅共享引用，重连回调不增加引用', (tester) async {
    final manager = ordinary.wsManager(isUser: true);
    expect(rwa.wsManager(isUser: true), same(manager));
    expect(manager.wsService.enableMessageQueue, isFalse);
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture-token');
    var recovered = 0;
    final cryptoRepo = MSXFuturesUserRepository(type: ordinary);
    final rwaRepo = MSXFuturesUserRepository(
        type: rwa, onUserConnectionRestored: () => recovered++);
    addTearDown(cryptoRepo.dispose);
    addTearDown(rwaRepo.dispose);

    cryptoRepo.startUserFollow();
    rwaRepo.startUserFollow();
    rwaRepo.startUserFollow();
    final cached = manager.channelList['sub_user']!;
    expect(cached.first, 2);
    final subscription = jsonDecode(cached.last as String) as Map;
    expect(subscription['method'], 'SUBSCRIBE');
    expect(subscription['listenKey'], 'fixture-token');
    expect(
        subscription['params'], containsAll(['order', 'balance', 'position']));

    rwaRepo.connectionDidChanged(manager, true);
    expect(recovered, 1);
    expect(manager.channelList['sub_user']!.first, 2);
    cryptoRepo.stopUserFollow();
    expect(manager.channelList['sub_user']!.first, 1);
    rwaRepo.stopUserFollow();
    expect(manager.channelList.containsKey('sub_user'), isFalse);

    // 账号切换后旧订阅退订不得影响新账号。
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'other-fixture');
    cryptoRepo.startUserFollow();
    manager.removeUserChannel('fixture-token');
    expect(manager.channelList['sub_user']!.first, 1);
    cryptoRepo.stopUserFollow();
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('RWA 时段按币对订阅、切换和释放，仅分发新 topic', (tester) async {
    final manager = rwa.wsManager();
    final listener = _StatusListener();
    final repo = MSXFuturesHomeWSRepository(type: rwa, delegate: listener);
    addTearDown(repo.dispose);

    repo.startSymbolFollow(symbol: 'aapl_usdt');
    expect(manager.channelList['rwa_status@aapl_usdt']!.first, 1);
    manager.parseData({
      'topic': 'rwa_status',
      'data': {'s': 'aapl_usdt', 'si': '12'},
    });
    manager.parseData({
      'event': 'rwa_market_state',
      'data': {'s': 'aapl_usdt'},
    });
    expect(listener.events, [
      {'s': 'aapl_usdt', 'si': '12', 'matchedSymbol': 'aapl_usdt'},
    ]);

    repo.startSymbolFollow(symbol: 'tsla_usdt');
    expect(manager.channelList.containsKey('rwa_status@aapl_usdt'), isFalse);
    expect(manager.channelList['rwa_status@tsla_usdt']!.first, 1);
    repo.dispose();
    expect(manager.channelList.containsKey('rwa_status@tsla_usdt'), isFalse);
    expect(manager.listeners, isNot(contains(repo)));
  });

  testWidgets('公开抵扣频道无参数，按产品线分发并随页面释放', (tester) async {
    const key = 'fee_deduction_line_status';
    final manager = rwa.wsManager();
    final cryptoListener = _StatusListener();
    final rwaListener = _StatusListener();
    final cryptoRepo =
        MSXFuturesHomeWSRepository(type: ordinary, delegate: cryptoListener);
    final rwaRepo =
        MSXFuturesHomeWSRepository(type: rwa, delegate: rwaListener);
    addTearDown(cryptoRepo.dispose);
    addTearDown(rwaRepo.dispose);
    rwaRepo.addListener();
    final cached = manager.channelList[key]!;
    expect(cached.first, 2);
    expect(jsonDecode(cached.last as String), {
      'method': 'subscribe',
      'params': [key],
    });
    expect(rwa.wsManager(isUser: true).channelList.containsKey(key), isFalse);
    for (final productLine in [
      'RWA_FUTURES',
      'CRYPTO_FUTURES',
      'RWA_SPOT',
      1
    ]) {
      manager.parseData({
        'topic': key,
        'data': {'productLine': productLine},
      });
    }
    expect(cryptoListener.feeInvalidations, ['CRYPTO_FUTURES']);
    expect(rwaListener.feeInvalidations, ['RWA_FUTURES']);
    rwaRepo.startSymbolFollow(symbol: 'aapl_usdt');
    rwaRepo.connectionDidChanged(manager, true);
    expect(rwaListener.feeInvalidations, ['RWA_FUTURES', null]);
    expect(manager.channelList[key]!.first, 2);
    rwaRepo.dispose();
    expect(manager.channelList[key]!.first, 1);
    cryptoRepo.dispose();
    expect(manager.channelList.containsKey(key), isFalse);
  });
}
