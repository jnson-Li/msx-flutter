import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_config_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

void main() {
  // 独立 Repository 配合内存持久化，验证空响应和半份非法目录均不能破坏旧快照。
  for (final isU in [true, false]) {
    test('普通合约配置保留有效内存和本地快照 isU=$isU', () async {
      dynamic result = [
        {'symbol': 'OLD-USDT', 'contractSize': '0.001'}
      ];
      var failPersist = false;
      final persisted = <bool, List<MSXFuturesSymbolModel>>{};
      var writes = 0;
      final repo = MSXFuturesMarketConfigRepository.forTesting(
          loader: (_) async => result,
          persist: (rows, market) {
            if (failPersist) throw StateError('storage failure');
            persisted[market] = List.of(rows);
            writes++;
          });
      final old = (await repo.refreshFromApi(isUFutures: isU)).single;
      for (final invalid in [
        [],
        null,
        {'symbols': []},
        [
          {'symbol': 'NEW-USDT'},
          {'symbol': null}
        ],
        [
          {'symbol': 'NEW-USDT'},
          'invalid'
        ]
      ]) {
        result = invalid;
        await expectLater(
            repo.refreshFromApi(isUFutures: isU), throwsA(anything));
        expect(repo.getFuturesMarketConfig(symbol: 'OLD-USDT', isUFutures: isU),
            same(old));
        expect(repo.getAllMarketConfig(isUFutures: isU), [old]);
        expect(persisted[isU], [old]);
        expect(writes, 1);
      }
      result = [
        {'symbol': 'NEW-USDT', 'contractSize': '0.001'}
      ];
      failPersist = true;
      await expectLater(repo.refreshFromApi(isUFutures: isU), throwsStateError);
      expect(repo.getAllMarketConfig(isUFutures: isU), [old]);
      expect(persisted[isU], [old]);
      failPersist = false;
      final fresh = await repo.refreshFromApi(isUFutures: isU);
      expect(fresh.single.symbol, 'NEW-USDT');
      expect(repo.getAllMarketConfig(isUFutures: isU), fresh);
      expect(persisted[isU], fresh);
      expect(writes, 2);
    });
  }
}
