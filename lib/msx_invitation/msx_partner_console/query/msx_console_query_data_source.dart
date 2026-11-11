import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';

/// 数据查询数据源：线上使用接口实现，单测使用示例数据。
abstract class MSXConsoleQueryDataSource {
  /// 可查询的下级用户；[keyword] 匹配 UID 或昵称
  Future<List<MSXQueryUser>> fetchUsers(String keyword);

  Future<MSXConsolePage<MSXPositionRow>> fetchPositions(
    String? uid,
    MSXConsolePageRequest request,
  );

  Future<MSXTransferSummary> fetchTransferSummary(MSXTransferFilter filter);

  Future<MSXConsolePage<MSXTransferRow>> fetchTransfers(
    MSXTransferFilter filter,
    MSXConsolePageRequest request,
  );

  Future<MSXConsolePage<MSXAssetRow>> fetchAssets(
    MSXAssetFilter filter,
    MSXConsolePageRequest request,
  );

  /// 导出当前筛选条件下的资产列表，返回 xlsx 文件内容
  Future<Uint8List> exportAssets(MSXAssetFilter filter);

  Future<List<String>> fetchSymbols(MSXOrderMarket market);

  /// 导出指定用户的合约 / 现货成交，返回 xlsx 文件内容；[filter] 必须带 UID
  Future<Uint8List> exportOrders(MSXOrderMarket market, MSXOrderFilter filter);

  Future<MSXConsolePage<MSXOrderRow>> fetchOrders(
    MSXOrderMarket market,
    MSXOrderFilter filter,
    MSXConsolePageRequest request,
  );
}

/// 示例数据，取自设计稿「数据查询」各页，支持筛选和分页。
class MSXConsoleQueryMockDataSource implements MSXConsoleQueryDataSource {
  MSXConsoleQueryMockDataSource({
    this.scenario = MSXConsoleMockScenario.normal,
    DateTime? now,
  }) : _now = now ?? DateTime(2026, 10, 26, 14, 30);

  final MSXConsoleMockScenario scenario;
  final DateTime _now;

  /// 当前合伙人自己，只出现在用户选项里，不参与生成示例数据行
  static const _self =
      MSXQueryUser(uid: '328424962186', nickname: '', isSelf: true);

  static const _users = [
    MSXQueryUser(uid: '329648558131', nickname: 'zackwu'),
    MSXQueryUser(uid: '329648558148', nickname: 'alice'),
    MSXQueryUser(uid: '329648558165', nickname: 'bob'),
  ];

  static bool _match(String value, String keyword) =>
      keyword.isEmpty || value.toLowerCase().contains(keyword.toLowerCase());

  Future<MSXConsolePage<T>> _page<T>(
    List<T> Function() matched,
    MSXConsolePageRequest request,
  ) {
    return MSXConsoleMock.respond(
      () => MSXConsoleMock.paginate(
        matched(),
        page: request.page,
        pageSize: request.pageSize,
        scenario: scenario,
      ),
      scenario: scenario,
    );
  }

  @override
  Future<List<MSXQueryUser>> fetchUsers(String keyword) {
    return MSXConsoleMock.respond(
      () => [_self, ..._users]
          .where((u) => _match(u.uid, keyword) || _match(u.nickname, keyword))
          .toList(),
      scenario: scenario,
    );
  }

  @override
  Future<MSXConsolePage<MSXPositionRow>> fetchPositions(
    String? uid,
    MSXConsolePageRequest request,
  ) {
    return _page(() {
      final all = [
        for (var i = 0; i < _users.length * 2; i++)
          MSXPositionRow(
            uid: _users[i % _users.length].uid,
            symbol: i.isEven ? 'BTCUSDT' : 'AAPLUSDT',
            isLong: i % 3 != 0,
            contracts: '${(i + 1) * 1000}',
            entryPrice: i.isEven ? '67250.5' : '350.12',
            markPrice: i.isEven ? '67480.1' : '352.4',
            unrealizedPnl: i % 3 == 0 ? '-12.36' : '25.8',
            leverage: i.isEven ? 20 : 10,
            isCross: i.isEven,
            closable: '${(i + 1) * 800}',
            value: i.isEven ? '67480.1' : '352.4',
            margin: i.isEven ? '3374.005' : '35.24',
            totalPosition: '${(i + 1) * 1200}',
            liquidationPrice: i.isEven ? '64100.2' : '320.5',
            bankruptcyPrice: i.isEven ? '63900.8' : '318.9',
            realizedPnl: i.isEven ? '8.5' : '-2.1',
            pnl: i.isEven ? '34.3' : '23.7',
            updatedAt: _now.subtract(Duration(hours: i)),
          ),
      ];
      return all.where((r) => uid == null || r.uid == uid).toList();
    }, request);
  }

  List<MSXTransferRow> _transfers(MSXTransferFilter filter) {
    final all = [
      for (var i = 0; i < 24; i++)
        MSXTransferRow(
          uid: _users[i % _users.length].uid,
          nickname: _users[i % _users.length].nickname,
          type: i.isEven ? MSXTransferType.deposit : MSXTransferType.withdraw,
          coin: 'USDT',
          amount: '${(i + 1) * 100}.5',
          time: _now.subtract(Duration(days: i)),
          opType: i.isEven ? 0 : 1,
          userType: '直客',
        ),
    ];
    return all
        .where((r) =>
            _match(r.uid, filter.keyword) || _match(r.nickname, filter.keyword))
        .where((r) => _match(r.uid, filter.uid))
        .where((r) => _match(r.nickname, filter.nickname))
        .where((r) => filter.opType == null || r.opType == filter.opType)
        .where((r) => consoleRangeContains(filter.range, r.time))
        .toList();
  }

  @override
  Future<MSXTransferSummary> fetchTransferSummary(MSXTransferFilter filter) {
    return MSXConsoleMock.respond(
      () {
        if (scenario == MSXConsoleMockScenario.empty) {
          return const MSXTransferSummary(deposit: '0', withdraw: '0');
        }
        var deposit = Decimal.zero;
        var withdraw = Decimal.zero;
        for (final row in _transfers(filter)) {
          final amount = Decimal.parse(row.amount);
          if (row.type == MSXTransferType.deposit) {
            deposit += amount;
          } else {
            withdraw += amount;
          }
        }
        return MSXTransferSummary(
          deposit: deposit.toString(),
          withdraw: withdraw.toString(),
        );
      },
      scenario: scenario,
    );
  }

  @override
  Future<MSXConsolePage<MSXTransferRow>> fetchTransfers(
    MSXTransferFilter filter,
    MSXConsolePageRequest request,
  ) =>
      _page(() => _transfers(filter), request);

  @override
  Future<MSXConsolePage<MSXAssetRow>> fetchAssets(
    MSXAssetFilter filter,
    MSXConsolePageRequest request,
  ) {
    return _page(() {
      final all = [
        for (var i = 0; i < _users.length; i++)
          MSXAssetRow(
            uid: _users[i].uid,
            nickname: _users[i].nickname,
            total: '${(i + 1) * 1250}.36',
            spot: '${(i + 1) * 500}.16',
            futures: '${(i + 1) * 750}.2',
            userType: i == 2
                ? MSXQueryUserType.partner
                : MSXQueryUserType.directClient,
            parentPartner: i == 0 ? '示例合伙人 · 10000001' : '--',
            wealth: '${(i + 1) * 10}.5',
          ),
      ];
      return all
          .where((r) =>
              _match(r.uid, filter.keyword) ||
              _match(r.nickname, filter.keyword))
          .where((r) => _match(r.uid, filter.uid))
          .where((r) => _match(r.nickname, filter.nickname))
          .where((r) =>
              filter.parentUid == null ||
              r.parentPartner.contains(filter.parentUid!))
          .where(
              (r) => filter.userType == null || r.userType == filter.userType)
          .toList();
    }, request);
  }

  @override
  Future<Uint8List> exportAssets(MSXAssetFilter filter) =>
      MSXConsoleMock.respond(() => MSXConsoleMock.xlsxBytes,
          scenario: scenario);

  @override
  Future<Uint8List> exportOrders(
          MSXOrderMarket market, MSXOrderFilter filter) =>
      MSXConsoleMock.respond(() => MSXConsoleMock.xlsxBytes,
          scenario: scenario);

  @override
  Future<List<String>> fetchSymbols(MSXOrderMarket market) {
    return MSXConsoleMock.respond(
      () => market == MSXOrderMarket.contract
          ? const ['BTCUSDT', 'ETHUSDT', 'AAPLUSDT', 'TSLAUSDT']
          : const ['BTC/USDT', 'ETH/USDT', 'MSX/USDT'],
      scenario: scenario,
    );
  }

  @override
  Future<MSXConsolePage<MSXOrderRow>> fetchOrders(
    MSXOrderMarket market,
    MSXOrderFilter filter,
    MSXConsolePageRequest request,
  ) {
    return _page(() {
      final sides = MSXOrderSideX.of(market);
      final symbols = market == MSXOrderMarket.contract
          ? const ['BTCUSDT', 'AAPLUSDT']
          : const ['BTC/USDT', 'ETH/USDT'];
      final all = [
        for (var i = 0; i < 30; i++)
          MSXOrderRow(
            orderId:
                '${market == MSXOrderMarket.contract ? 8 : 9}${1000000 + i}',
            tradeId: '${7000000 + i}',
            symbol: symbols[i % symbols.length],
            side: sides[i % sides.length],
            price: i.isEven ? '67250.5' : '350.12',
            quantity:
                market == MSXOrderMarket.contract ? '${(i + 1) * 10}' : '0.0$i',
            time: _now.subtract(Duration(hours: i * 5)),
            uid: _users[i % _users.length].uid,
            feeCoin: 'USDT',
            fee: '0.$i',
            rebate: market == MSXOrderMarket.contract ? '0.0$i' : '0',
            isRisk: market == MSXOrderMarket.contract && i % 7 == 6,
          ),
      ];
      return all
          .where((r) => _match(r.uid, filter.keyword))
          .where((r) => filter.side == null || r.side == filter.side)
          .where((r) => filter.symbol == null || r.symbol == filter.symbol)
          .where((r) => consoleRangeContains(filter.range, r.time))
          .toList();
    }, request);
  }
}
