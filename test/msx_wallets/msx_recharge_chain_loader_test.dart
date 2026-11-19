import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_recharge_chain_loader.dart';

MSXWalletsCoinTipsModel _tips(String content) =>
    MSXWalletsCoinTipsModel(id: 1, content: content);

MSXWalletsCoinAddressModel _address(String address) =>
    MSXWalletsCoinAddressModel(address: address);

/// 让出事件循环，使进行中的 load 越过提示阶段并发出地址请求。
Future<void> _untilAddressRequested(
    List<String> addressCalls, String id) async {
  for (var i = 0; i < 20 && !addressCalls.contains(id); i++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(addressCalls, contains(id), reason: '旧请求应已进入取地址阶段');
}

void main() {
  late List<String> tipCalls;
  late List<String> addressCalls;

  setUp(() {
    tipCalls = [];
    addressCalls = [];
  });

  MSXRechargeChainLoader loader({
    Future<MSXWalletsCoinTipsModel> Function(String, String)? tips,
    Future<MSXWalletsCoinAddressModel> Function(String)? address,
  }) {
    return MSXRechargeChainLoader(
      fetchTips: (coinId, chainId) {
        tipCalls.add('$coinId/$chainId');
        return (tips ?? (_, __) async => _tips('tips'))(coinId, chainId);
      },
      fetchAddress: (relationId) {
        addressCalls.add(relationId);
        return (address ?? (id) async => _address('addr-$id'))(relationId);
      },
    );
  }

  test('成功路径：返回新请求的提示和地址', () async {
    final result = await loader().load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );

    expect(result.isSuccess, isTrue);
    expect(result.tips?.content, 'tips');
    expect(result.address?.address, 'addr-11');
    expect(tipCalls, ['3/1']);
    expect(addressCalls, ['11']);
  });

  test('同一币种同一条链第二次不再请求提示，仍刷新地址', () async {
    final subject = loader();
    Future<MSXRechargeChainResult> select() => subject.load(
          currency: 'usdt',
          coinId: '3',
          chainId: '1',
          relationId: '11',
        );

    await select();
    final second = await select();

    expect(second.isSuccess, isTrue);
    expect(second.tips, isNull);
    expect(second.address?.address, 'addr-11');
    expect(tipCalls, ['3/1']);
    expect(addressCalls, ['11', '11']);
  });

  test('提示请求失败：返回错误、不请求地址，且再次选同一条链会重试', () async {
    var failTips = true;
    final subject = loader(tips: (_, __) async {
      if (failTips) {
        throw StateError('network');
      }
      return _tips('retry-ok');
    });
    Future<MSXRechargeChainResult> select() => subject.load(
          currency: 'usdt',
          coinId: '3',
          chainId: '1',
          relationId: '11',
        );

    final failed = await select();

    expect(failed.isSuccess, isFalse);
    expect(failed.isStale, isFalse);
    expect(failed.error, isA<StateError>());
    expect(addressCalls, isEmpty);

    failTips = false;
    final retried = await select();

    expect(retried.isSuccess, isTrue);
    expect(retried.tips?.content, 'retry-ok');
    expect(tipCalls, ['3/1', '3/1']);
  });

  test('地址请求失败：返回错误，不丢失已成功的提示记录', () async {
    var failAddress = true;
    final subject = loader(address: (id) async {
      if (failAddress) {
        throw StateError('address');
      }
      return _address('addr-$id');
    });
    Future<MSXRechargeChainResult> select() => subject.load(
          currency: 'usdt',
          coinId: '3',
          chainId: '1',
          relationId: '11',
        );

    final failed = await select();
    expect(failed.error, isA<StateError>());

    failAddress = false;
    final retried = await select();
    expect(retried.isSuccess, isTrue);
    // 提示此前已成功请求，重试只补地址。
    expect(tipCalls, ['3/1']);
  });

  test('快速切链：旧链地址晚返回时被判为过期，不覆盖新链', () async {
    final slow = Completer<MSXWalletsCoinAddressModel>();
    final subject = loader(address: (id) {
      if (id == '11') {
        return slow.future;
      }
      return Future.value(_address('addr-$id'));
    });

    final first = subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );
    await _untilAddressRequested(addressCalls, '11');
    // 旧链地址仍在途时选中新链。
    final second = await subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '2',
      relationId: '12',
    );
    slow.complete(_address('addr-11'));
    final firstResult = await first;

    expect(second.isSuccess, isTrue);
    expect(second.address?.address, 'addr-12');
    expect(firstResult.isStale, isTrue);
    expect(firstResult.isSuccess, isFalse);
    expect(firstResult.address, isNull);
  });

  test('旧链提示晚返回时同样过期，且不记录提示 key', () async {
    final slowTips = Completer<MSXWalletsCoinTipsModel>();
    final subject = loader(tips: (coinId, chainId) {
      if (chainId == '1') {
        return slowTips.future;
      }
      return Future.value(_tips('chain-$chainId'));
    });

    final first = subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );
    await subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '2',
      relationId: '12',
    );
    slowTips.complete(_tips('chain-1'));
    final firstResult = await first;

    expect(firstResult.isStale, isTrue);
    expect(addressCalls, ['12']);

    // 旧链提示没有被记录，之后选回旧链仍会请求提示。
    tipCalls.clear();
    await subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );
    expect(tipCalls, ['3/1']);
  });

  test('旧请求失败也被判为过期，不把错误报给新请求', () async {
    final slow = Completer<MSXWalletsCoinAddressModel>();
    final subject = loader(address: (id) {
      if (id == '11') {
        return slow.future;
      }
      return Future.value(_address('addr-$id'));
    });

    final first = subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );
    await _untilAddressRequested(addressCalls, '11');
    await subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '2',
      relationId: '12',
    );
    slow.completeError(StateError('late'));
    final firstResult = await first;

    expect(firstResult.isStale, isTrue);
    expect(firstResult.error, isNull);
  });

  test('reset 后进行中的请求过期，已记录的提示需要重新请求', () async {
    final slow = Completer<MSXWalletsCoinAddressModel>();
    final subject = loader(address: (id) => slow.future);

    final pending = subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );
    await _untilAddressRequested(addressCalls, '11');
    subject.reset();
    slow.complete(_address('addr-11'));

    expect((await pending).isStale, isTrue);

    tipCalls.clear();
    final again = loader();
    await again.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );
    expect(tipCalls, ['3/1']);
  });

  test('不同币种使用同一链 id 时提示分别请求', () async {
    final subject = loader();

    await subject.load(
      currency: 'usdt',
      coinId: '3',
      chainId: '1',
      relationId: '11',
    );
    await subject.load(
      currency: 'tsm',
      coinId: '246',
      chainId: '1',
      relationId: '21',
    );

    expect(tipCalls, ['3/1', '246/1']);
  });
}
