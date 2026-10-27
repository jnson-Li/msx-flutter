import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_account_request_guard.dart';

void main() {
  test('account switch clears cached futures positions, orders, and balances',
      () {
    final notifier = MSXFuturesSateNotifier(MSXKlineMarketType.uType);
    final balance = MSXFuturesBalanceModel.fromMap({
      'coin': 'USDT',
      'availableBalance': '100',
    });
    notifier.state = notifier.state.copyWith(
      balanceM: balance,
      balanceModelList: [balance],
      allPositionList: [MSXFuturesPositionModel.fromMap({})],
      allLimitMarketEntrustList: [MSXFuturesOrderModel.fromMap({})],
      allStopPLEntrustList: [MSXFuturesOrderModel.fromMap({})],
      allPlanEntrustList: [MSXFuturesOrderModel.fromMap({})],
      allTrackOrdersList: [MSXFuturesOrderModel.fromMap({})],
    );

    notifier.clearAccountScopedData();

    expect(notifier.state.allPositionList, isEmpty);
    expect(notifier.state.allLimitMarketEntrustList, isEmpty);
    expect(notifier.state.allStopPLEntrustList, isEmpty);
    expect(notifier.state.allPlanEntrustList, isEmpty);
    expect(notifier.state.allTrackOrdersList, isEmpty);
    expect(notifier.state.balanceModelList, isEmpty);
    expect(notifier.state.balanceM.availableBalance, isEmpty);
  });

  test(
      'account identity change rejects results started for the previous account',
      () {
    final guard = MSXAccountRequestGuard();
    guard.updateIdentity('account-a');
    final oldRequestGeneration = guard.generation;

    expect(
      guard.accepts(generation: oldRequestGeneration, identity: 'account-a'),
      isTrue,
    );

    guard.updateIdentity('account-b');

    expect(
      guard.accepts(generation: oldRequestGeneration, identity: 'account-a'),
      isFalse,
    );
    expect(
      guard.accepts(generation: guard.generation, identity: 'account-b'),
      isTrue,
    );
  });
}
