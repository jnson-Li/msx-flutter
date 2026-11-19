import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_recharge_fast_chain_picker.dart';

MSXWalletsChainInfoModel _chain(num id, num chainId) =>
    MSXWalletsChainInfoModel()
      ..id = id
      ..chainId = chainId;

void main() {
  final chains = [_chain(11, 1), _chain(12, 2), _chain(13, 3)];

  group('pickFastRechargeChain', () {
    test('未指定链时取列表第一条', () {
      expect(pickFastRechargeChain(chains, '')?.id, 11);
    });

    test('指定链存在时按 chainId 匹配，而不是按列表下标或关联 id', () {
      expect(pickFastRechargeChain(chains, '3')?.id, 13);
      // 11/12/13 是关联 id，不能被当成 chainId 匹配。
      expect(pickFastRechargeChain(chains, '11'), isNull);
    });

    test('指定链不存在时返回 null，不回落到第一条', () {
      expect(pickFastRechargeChain(chains, '99'), isNull);
    });

    test('链列表为空时返回 null，不抛 StateError', () {
      expect(pickFastRechargeChain(const [], ''), isNull);
      expect(pickFastRechargeChain(const [], '1'), isNull);
    });

    test('链的 chainId 缺失时不会被误匹配', () {
      final withoutChainId = [MSXWalletsChainInfoModel()..id = 1];

      expect(pickFastRechargeChain(withoutChainId, '1'), isNull);
      expect(pickFastRechargeChain(withoutChainId, '')?.id, 1);
    });
  });
}
