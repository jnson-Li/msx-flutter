import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 记录请求并按路径返回预设响应，隔离网络和登录插件。
class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final responses = <String, Object?>{};

  RequestOptions get last => requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = responses[options.uri.path];
    final payload = body is Map && body.containsKey('mc')
        ? body
        : {'code': 0, 'data': body};
    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _RecordingAdapter adapter;
  late MSXWalletsReposity repository;

  setUp(() {
    adapter = _RecordingAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    repository = MSXWalletsReposity(
      request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
    );
  });

  group('链与提示', () {
    test('getCoinChain 请求 public/currency/{id} 并解析链列表', () async {
      adapter.responses['/ex/spot/balance/public/currency/3'] = [
        {'id': 11, 'chainId': 1, 'chain': 'TRC20', 'depositMinAmount': '0.1'},
        {'id': 12, 'chainId': 2, 'chain': 'ERC20'},
      ];

      final chains = await repository.getCoinChain('3');

      expect(adapter.last.method, 'GET');
      expect(adapter.last.uri.host, 'fixture.invalid');
      expect(chains.map((chain) => chain.chain), ['TRC20', 'ERC20']);
      expect(chains.first.depositMinAmount, '0.1');
    });

    test('getCoinChain 响应不是列表时返回空列表', () async {
      adapter.responses['/ex/spot/balance/public/currency/3'] = {'a': 1};

      expect(await repository.getCoinChain('3'), isEmpty);
    });

    test('getCoinTips 传入模块、币种和链', () async {
      adapter.responses['/ex/app/public/coin-tips-config'] = {
        'id': 5,
        'content': 'tips',
        'enableNoTipsOption': true,
      };

      final tips = await repository.getCoinTips('1', '3', '9');

      expect(adapter.last.uri.queryParameters, {
        'moduleId': '1',
        'coinId': '3',
        'chainId': '9',
      });
      expect(tips.id, 5);
      expect(tips.content, 'tips');
      expect(tips.enableNoTipsOption, isTrue);
    });
  });

  group('地址与充值账户', () {
    test('getAddress 传入链关联 id 和是否生成新地址', () async {
      adapter.responses['/ex/spot/wallet/deposit/address'] = {
        'address': 'fixture-address',
        'memo': '000123',
      };

      final address = await repository.getAddress('11', true);

      expect(adapter.last.uri.queryParameters, {
        'id': '11',
        'isNewAddress': 'true',
      });
      expect(address.address, 'fixture-address');
      // memo 前导零必须原样保留。
      expect(address.memo, '000123');
    });

    test('putRechargeAccount 以 PUT 提交 transferToAccount', () async {
      adapter.responses['/ex/spot/wallet/deposit/config'] = {
        'transferToAccount': 'FUTURES',
      };

      await repository.putRechargeAccount('FUTURES');

      expect(adapter.last.method, 'PUT');
      expect(adapter.last.data, {'transferToAccount': 'FUTURES'});
    });

    test('getRechargeAccount 与 depositConfig 读取同一配置路径', () async {
      adapter.responses['/ex/spot/wallet/deposit/config/'] = {
        'transferToAccount': 'SPOT',
      };
      adapter.responses['/ex/spot/wallet/deposit/config'] = {
        'transferToAccount': 'SPOT',
        'maxDepositAddrNum': 5,
      };

      final account = await repository.getRechargeAccount();
      final config = await repository.depositConfig();

      expect(account['transferToAccount'], 'SPOT');
      expect(config.transferToAccount, 'SPOT');
      expect(config.maxDepositAddrNum, 5);
    });
  });

  group('合约币种与账户', () {
    test('getCFuturesCoinList 把元素转成字符串，非列表时返回空列表', () async {
      adapter.responses['/ex/future-c/user/public/compat/coins'] = [
        'usdt',
        'btc',
      ];
      expect(await repository.getCFuturesCoinList(), ['usdt', 'btc']);

      adapter.responses['/ex/future-c/user/public/compat/coins'] = {'a': 1};
      expect(await repository.getCFuturesCoinList(), isEmpty);
    });

    test('getFuturesAccountOpen 解析开户状态', () async {
      adapter.responses['/ex/future-c/user/account/info'] = {
        'accountId': 8,
        'open': true,
      };

      final account = await repository.getFuturesAccountOpen();

      expect(account?.accountId, 8);
      expect(account?.open, isTrue);
    });
  });

  group('多地址', () {
    test('moreAddreessPage 传入分页和链 ID，并解析 items', () async {
      adapter.responses['/ex/spot/wallet/deposit/addresses'] = {
        'items': [
          {'id': 'a1', 'address': 'addr-1', 'isDefault': true},
        ],
      };

      final list = await repository.moreAddreessPage(20, 9);

      expect(adapter.last.uri.queryParameters, {
        'page': '1',
        'size': '20',
        'chainId': '9',
      });
      expect(list.single.id, 'a1');
      expect(list.single.isDefault, isTrue);
    });

    test('moreAddreessPage 缺少 items 时返回空列表', () async {
      adapter.responses['/ex/spot/wallet/deposit/addresses'] = {'total': 0};

      expect(await repository.moreAddreessPage(20, 9), isEmpty);
    });

    test('editAddreessRemark 以 PUT 提交 id 和备注', () async {
      adapter.responses['/ex/spot/wallet/deposit/remark'] = true;

      await repository.editAddreessRemark('a1', '备注');

      expect(adapter.last.method, 'PUT');
      expect(adapter.last.data, {'id': 'a1', 'remark': '备注'});
    });

    test('defaultAddress 以 PUT 把地址 id 放在路径里', () async {
      adapter.responses['/ex/spot/wallet/deposit/defaultAddress/a1'] = true;

      await repository.defaultAddress('a1');

      expect(adapter.last.method, 'PUT');
      expect(
          adapter.last.uri.path, '/ex/spot/wallet/deposit/defaultAddress/a1');
    });
  });

  group('充值加速申请', () {
    test('applyRechargeFast 提交币种、链关联、TxID 和地址', () async {
      adapter.responses['/ex/spot/wallet/deposit-speed/apply'] = true;

      await repository.applyRechargeFast('3', '11', 'tx-1', 'addr-1');

      expect(adapter.last.method, 'POST');
      expect(adapter.last.data, {
        'currencyId': '3',
        'relationId': '11',
        'txId': 'tx-1',
        'address': 'addr-1',
      });
    });

    test('applyRechargeFast 业务错误向外抛出，由页面按错误码处理', () async {
      adapter.responses['/ex/spot/wallet/deposit-speed/apply'] = {
        'mc': 'DEPOSIT_009',
        'rc': 1,
        'ma': <Object>[],
      };

      await expectLater(
        repository.applyRechargeFast('3', '11', 'tx-1', 'addr-1'),
        throwsA(
          isA<MSXJCBizError>().having((e) => e.mc, 'mc', 'DEPOSIT_009'),
        ),
      );
    });
  });

  test('checkFIOStatus 传入链关联 id，registerFIO 传入域名', () async {
    adapter.responses['/ex/spot/wallet/deposit/fio-status'] = 'domain';
    adapter.responses['/ex/spot/wallet/deposit/fio-register'] = {
      'address': 'fio-address',
    };

    expect(await repository.checkFIOStatus('11'), 'domain');
    expect(adapter.last.uri.queryParameters, {'id': '11'});

    final registered = await repository.registerFIO('11', 'fixture@fio');
    expect(adapter.last.uri.queryParameters, {
      'id': '11',
      'fioDomain': 'fixture@fio',
    });
    expect(registered.address, 'fio-address');
  });
}
