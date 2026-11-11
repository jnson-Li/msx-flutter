import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_remote_data_source.dart';

import 'msx_console_fake_request.dart';

const _base = '/ex/invite';
const _first = MSXConsolePageRequest.first(20);

void main() {
  late FakeConsoleRequest request;
  late MSXConsoleQueryRemoteDataSource source;

  setUp(() {
    request = FakeConsoleRequest();
    source = MSXConsoleQueryRemoteDataSource(
      repository: fakeConsoleRepository(request),
    );
  });

  test('用户选项：与 Web 一致自己在最前并标记，只拉取一次并在本地按关键词过滤', () async {
    request.responses['$_base/partner/user/trade/user-tree'] = {
      'uid': 1,
      'name': 'me',
      'children': [
        {
          'uid': 11,
          'name': 'alice',
          'children': [
            {'uid': 111, 'name': 'bob'},
          ],
        },
        {'uid': 12, 'name': ''},
      ],
    };
    final all = await source.fetchUsers('');
    expect(all.map((u) => u.uid), ['1', '11', '111', '12']);
    expect(all.map((u) => u.isSelf), [true, false, false, false]);
    expect(all.map((u) => u.display), ['1(me)', '11(alice)', '111(bob)', '12']);
    expect((await source.fetchUsers('BOB')).single.uid, '111');
    expect((await source.fetchUsers('12')).single.uid, '12');
    expect(request.callsTo('$_base/partner/user/trade/user-tree').length, 1);
  });

  test('用户树加载失败时抛出，下次重新拉取', () async {
    request.failures['$_base/partner/user/trade/user-tree'] =
        StateError('network');
    await expectLater(source.fetchUsers(''), throwsStateError);
    request.failures.clear();
    request.responses['$_base/partner/user/trade/user-tree'] = {
      'uid': 1,
      'children': [
        {'uid': 2, 'name': 'a'},
      ],
    };
    expect((await source.fetchUsers('')).map((u) => u.uid), ['1', '2']);
  });

  test('合约持仓：未选用户不请求，按页码分页，数量保留原始张数', () async {
    final empty = await source.fetchPositions(null, _first);
    expect(empty.items, isEmpty);
    expect(request.calls, isEmpty);

    request.responses['$_base/partner/future-position/11'] = {
      'page': 1,
      'ps': 20,
      'total': 21,
      'items': [
        {
          'userId': 11,
          'symbol': 'btc_usdt',
          'positionSide': 1,
          'positionSize': '1000.5',
          'entryPrice': '67250.5',
          'markPrice': '67480.1',
          'floatingPL': '-12.36',
          'leverage': 20,
        },
      ],
    };
    final page = await source.fetchPositions('11', _first);
    expect(request.lastCall('$_base/partner/future-position/11').query,
        {'page': 1, 'size': 20});
    final row = page.items.single;
    expect(row.symbol, 'BTC_USDT');
    expect(row.isLong, isTrue);
    expect(row.contracts, '1000.5');
    expect(row.unrealizedPnl, '-12.36');
    expect(row.leverage, 20);
    expect(page.hasMore, isTrue);
    expect(page.nextCursor, isNull);
  });

  test('充提：关键词按 UID / 昵称区分，类型转为 opType，汇总取转入转出合计', () async {
    request.responses['$_base/partner/user/cash'] = {
      'internalTransferInSumU': '1200.5',
      'internalTransferOutSumU': 300,
      'page': {
        'hasNext': true,
        'items': [
          {
            'id': 7,
            'uid': '11',
            'nikeName': 'alice',
            'opType': 0,
            'currency': 'usdt',
            'num': '100.5',
            'time': 1761459600000,
          },
          {
            'id': 8,
            'uid': '11',
            'nikeName': 'alice',
            'opType': 5,
            'currency': 'usdt',
            'num': '20',
            'time': 1761459600000,
          },
        ],
      },
    };
    final range = MSXConsoleDateRange.custom(
      DateTime(2026, 10, 1),
      DateTime(2026, 10, 1),
    );
    // 与 Web 一致按 opType 原值提交，例如 5 转出
    final filter = MSXTransferFilter(
      keyword: 'alice',
      opType: 5,
      range: range,
    );

    final page = await source.fetchTransfers(filter, _first);
    expect(request.lastCall('$_base/partner/user/cash').query, {
      'nikeName': 'alice',
      'opType': 5,
      'startTime': DateTime(2026, 10, 1).millisecondsSinceEpoch,
      'endTime': DateTime(2026, 10, 2).millisecondsSinceEpoch - 1,
      'limit': 20,
      'direction': 'NEXT',
    });
    expect(page.items.map((r) => r.type),
        [MSXTransferType.deposit, MSXTransferType.withdraw]);
    expect(page.items.first.coin, 'USDT');
    expect(page.items.first.amount, '100.5');
    expect(page.nextCursor, '8');

    final summary = await source.fetchTransferSummary(
      const MSXTransferFilter(keyword: '11'),
    );
    expect(request.lastCall('$_base/partner/user/cash').query,
        {'uid': '11', 'limit': 1, 'direction': 'NEXT'});
    expect(summary.deposit, '1200.5');
    expect(summary.withdraw, '300');
  });

  test('资产：用户类型转为 role，上级展示为 UID(昵称)', () async {
    request.responses['$_base/partner/asset/page'] = {
      'hasNext': false,
      'items': [
        {
          'id': 1,
          'userId': '11',
          'nickname': 'alice',
          'totalAssetsU': '1250.36',
          'spotAccountU': '500.16',
          'contractAccountU': '750.2',
          'role': 'PARTNER',
          'fatherId': '1',
          'fatherNickname': 'me',
        },
        {'id': 2, 'userId': '12', 'role': 'DIRECTOR'},
      ],
    };
    final page = await source.fetchAssets(
      const MSXAssetFilter(
        parentUid: '1',
        userType: MSXQueryUserType.partner,
      ),
      _first,
    );
    expect(request.lastCall('$_base/partner/asset/page').query, {
      'fatherId': '1',
      'role': 'PARTNER',
      'limit': 20,
      'direction': 'NEXT',
    });
    expect(page.items.first.userType, MSXQueryUserType.partner);
    expect(page.items.first.parentPartner, '1(me)');
    expect(page.items.first.total, '1250.36');
    expect(page.items.last.userType, MSXQueryUserType.directClient);
    expect(page.items.last.parentPartner, '--');
  });

  test('订单：未指定 UID 不请求；合约方向按 positionSide 映射，现货按 orderSide', () async {
    final empty = await source.fetchOrders(
      MSXOrderMarket.contract,
      const MSXOrderFilter(),
      _first,
    );
    expect(empty.items, isEmpty);
    expect(request.calls, isEmpty);

    request.responses['$_base/partner/user/trade/future'] = {
      'hasNext': false,
      'items': [
        for (var side = 0; side < 4; side++)
          {
            'id': side,
            'orderId': '81000$side',
            'execId': '70000$side',
            'symbol': 'btc_usdt',
            'positionSide': side,
            'price': '67250.5',
            'quantity': '10',
            'tradeTime': 1761459600000,
          },
      ],
    };
    final contract = await source.fetchOrders(
      MSXOrderMarket.contract,
      const MSXOrderFilter(keyword: '11', symbol: 'BTC_USDT'),
      _first,
    );
    expect(request.lastCall('$_base/partner/user/trade/future').query, {
      'uid': '11',
      'symbol': 'BTC_USDT',
      'limit': 20,
      'direction': 'NEXT',
    });
    expect(contract.items.map((r) => r.side), [
      MSXOrderSide.openLong,
      MSXOrderSide.openShort,
      MSXOrderSide.closeLong,
      MSXOrderSide.closeShort,
    ]);
    expect(contract.items.first.tradeId, '700000');
    expect(contract.items.first.quantity, '10');
    expect(contract.items.first.uid, '11');

    request.responses['$_base/partner/user/trade/spot'] = {
      'hasNext': false,
      'items': [
        {'id': 1, 'orderSide': 1},
        {'id': 2, 'orderSide': 2},
      ],
    };
    final spot = await source.fetchOrders(
      MSXOrderMarket.spot,
      const MSXOrderFilter(keyword: '11'),
      _first,
    );
    expect(
        spot.items.map((r) => r.side), [MSXOrderSide.buy, MSXOrderSide.sell]);
  });

  test('交易对选项按市场取 FUTURES / SPOT 并转大写', () async {
    request.responses['$_base/partner/common/symbol-options'] = [
      'btc_usdt',
      '',
      'eth_usdt',
    ];
    expect(await source.fetchSymbols(MSXOrderMarket.spot),
        ['BTC_USDT', 'ETH_USDT']);
    expect(request.lastCall('$_base/partner/common/symbol-options').query,
        {'type': 'SPOT'});
  });

  test('资产导出：沿用当前筛选条件，与 Web 一致最多导出 100 条', () async {
    const xlsx = [0x50, 0x4b, 0x03, 0x04];
    request.responses['$_base/partner/asset/export'] = xlsx;

    final bytes = await source.exportAssets(const MSXAssetFilter(
      keyword: 'alice',
      parentUid: '1',
      userType: MSXQueryUserType.partner,
    ));

    expect(bytes, xlsx);
    final call = request.lastCall('$_base/partner/asset/export');
    expect(call.method, 'GET_BYTES');
    expect(call.query, {
      'nickname': 'alice',
      'fatherId': '1',
      'role': 'PARTNER',
      'limit': 100,
      'direction': 'NEXT',
    });
  });

  test('订单导出：合约 / 现货各用对应路径，必须指定 UID', () async {
    const xlsx = [0x50, 0x4b];
    request.responses['$_base/partner/user/trade/future-export'] = xlsx;
    request.responses['$_base/partner/user/trade/spot-export'] = xlsx;
    final filter = MSXOrderFilter(
      keyword: ' 11 ',
      symbol: 'BTC_USDT',
      range: MSXConsoleDateRange.custom(
          DateTime(2026, 10, 1), DateTime(2026, 10, 1)),
    );

    expect(await source.exportOrders(MSXOrderMarket.contract, filter), xlsx);
    expect(request.lastCall('$_base/partner/user/trade/future-export').query, {
      'uid': '11',
      'symbol': 'BTC_USDT',
      'startTime': DateTime(2026, 10, 1).millisecondsSinceEpoch,
      'endTime': DateTime(2026, 10, 2).millisecondsSinceEpoch - 1,
      'limit': 10,
      'direction': 'NEXT',
    });
    await source.exportOrders(MSXOrderMarket.spot, filter);
    expect(request.callsTo('$_base/partner/user/trade/spot-export').length, 1);

    expect(
      () => source.exportOrders(
          MSXOrderMarket.spot, const MSXOrderFilter(keyword: '  ')),
      throwsArgumentError,
    );
    expect(request.callsTo('$_base/partner/user/trade/spot-export').length, 1);
  });
}
