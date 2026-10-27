import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_singleton.dart';

void main() {
  late MSXJCFuturesSingleton visibility;

  setUp(() {
    MSXJCFuturesSingleton.instance.dispose();
    visibility = MSXJCFuturesSingleton.instance;
  });

  tearDown(() => visibility.dispose());

  void select(int index, {bool showFutures = true}) {
    visibility.updateTradePageVisibility(
      index: index,
      futuresTabIndex: showFutures ? 1 : -1,
      rwaFuturesTabIndex: showFutures ? 3 : 2,
    );
  }

  test('entering RWA enables its opening dialog and excludes ordinary futures',
      () {
    select(1);
    expect(visibility.isOnFuturesTradePage, isTrue);
    expect(visibility.isOnRwaFuturesTradePage, isFalse);
    select(3);
    expect(visibility.isOnFuturesTradePage, isFalse);
    expect(visibility.isOnRwaFuturesTradePage, isTrue);
    // 再次选择同一分页仍保留正确状态，开户校验无需依赖上一次切页。
    select(3);
    expect(visibility.isOnRwaFuturesTradePage, isTrue);
  });

  test('leaving and returning to RWA restores the opening dialog eligibility',
      () {
    select(3);
    for (final index in [0, 1, 2, 4, -1]) {
      select(index);
      expect(visibility.isOnRwaFuturesTradePage, isFalse);
      select(3);
      expect(visibility.isOnRwaFuturesTradePage, isTrue);
    }
    select(-1);
    expect(visibility.isOnFuturesTradePage, isFalse);
    expect(visibility.isOnRwaFuturesTradePage, isFalse);
  });

  test(
      'hidden ordinary futures uses the actual RWA index and clears on dispose',
      () {
    select(2, showFutures: false);
    expect(visibility.isOnRwaFuturesTradePage, isTrue);
    expect(visibility.isOnFuturesTradePage, isFalse);
    select(1, showFutures: false);
    expect(visibility.isOnRwaFuturesTradePage, isFalse);
    select(-1, showFutures: false);
    expect(visibility.isOnFuturesTradePage, isFalse);
    expect(visibility.isOnRwaFuturesTradePage, isFalse);
  });
}
