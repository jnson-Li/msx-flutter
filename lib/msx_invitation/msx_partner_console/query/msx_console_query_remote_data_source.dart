import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_invitation/msx_partner_console_repository.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_json.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';

/// 数据查询接口实现，参数与字段与 Web 合伙人后台一致。
///
/// 合约数量（持仓量、成交量）保留后端原始「张」数，不在数据层换算。
class MSXConsoleQueryRemoteDataSource implements MSXConsoleQueryDataSource {
  MSXConsoleQueryRemoteDataSource({MSXPartnerConsoleRepository? repository})
      : _repository = repository ?? MSXPartnerConsoleRepository();

  final MSXPartnerConsoleRepository _repository;

  /// 下级用户树在数据源生命周期内只拉取一次，关键词在本地过滤
  Future<List<MSXQueryUser>>? _users;

  static final RegExp _digits = RegExp(r'^\d+$');

  /// 出金类操作：1 提现、3 卖出、5 转出、6 JuPay 卖出；其余为入金类
  static const _outflowOpTypes = {1, 3, 5, 6};

  static Map<String, dynamic> _cursor(MSXConsolePageRequest request) => {
        'limit': request.pageSize,
        'direction': 'NEXT',
        'fromId': request.cursor,
      };

  static DateTime _time(dynamic raw) =>
      MSXConsoleJson.time(raw) ?? DateTime.fromMillisecondsSinceEpoch(0);

  static bool _match(String value, String keyword) =>
      keyword.isEmpty || value.toLowerCase().contains(keyword.toLowerCase());

  @override
  Future<List<MSXQueryUser>> fetchUsers(String keyword) async {
    final future = _users ??= _loadUsers();
    try {
      final users = await future;
      return users
          .where((u) => _match(u.uid, keyword) || _match(u.nickname, keyword))
          .toList();
    } catch (_) {
      // 失败后允许下次重新拉取，错误交给调用方处理
      _users = null;
      rethrow;
    }
  }

  /// 把用户树按 Web getFlatTreeData 的顺序拍平：根节点（当前合伙人自己）在最前，标记为 [MSXQueryUser.isSelf]。
  Future<List<MSXQueryUser>> _loadUsers() async {
    final root = MSXConsoleJson.map(await _repository.userTree());
    final rootUid = MSXConsoleJson.string(root['uid']);
    final result = <MSXQueryUser>[
      if (rootUid.isNotEmpty)
        MSXQueryUser(
          uid: rootUid,
          nickname: MSXConsoleJson.string(root['name']),
          isSelf: true,
        ),
    ];
    void visit(Map<String, dynamic> node) {
      for (final child in MSXConsoleJson.list(node['children'])) {
        final uid = MSXConsoleJson.string(child['uid']);
        if (uid.isNotEmpty) {
          result.add(MSXQueryUser(
            uid: uid,
            nickname: MSXConsoleJson.string(child['name']),
          ));
        }
        visit(child);
      }
    }

    visit(root);
    return result;
  }

  /// Web 端必须选择用户才查询持仓；未选择时返回空列表。持仓接口按页码分页。
  @override
  Future<MSXConsolePage<MSXPositionRow>> fetchPositions(
    String? uid,
    MSXConsolePageRequest request,
  ) async {
    if (uid == null || uid.isEmpty) {
      return const MSXConsolePage.empty();
    }
    final body = MSXConsoleJson.map(await _repository.futurePosition(
      uid,
      page: request.page,
      size: request.pageSize,
    ));
    final items = MSXConsoleJson.list(body['items']);
    final page = MSXConsoleJson.integer(body['page']) ?? request.page;
    final size = MSXConsoleJson.integer(body['ps']) ?? request.pageSize;
    final total = MSXConsoleJson.integer(body['total']) ?? 0;
    return MSXConsolePage(
      items: [
        for (final item in items)
          MSXPositionRow(
            uid: MSXConsoleJson.string(item['userId']),
            symbol: MSXConsoleJson.string(item['symbol']).toUpperCase(),
            isLong: MSXConsoleJson.integer(item['positionSide']) == 1,
            contracts: MSXConsoleJson.decimal(item['positionSize']),
            entryPrice: MSXConsoleJson.decimal(item['entryPrice']),
            markPrice: MSXConsoleJson.decimal(item['markPrice']),
            unrealizedPnl: MSXConsoleJson.decimal(item['floatingPL']),
            leverage: MSXConsoleJson.integer(item['leverage']) ?? 0,
            // positionType：1 全仓，其余为逐仓
            isCross: MSXConsoleJson.integer(item['positionType']) == 1,
            // 可平量 = 持仓量 - 平仓委托占用量，单位均为张
            closable:
                (Decimal.parse(MSXConsoleJson.decimal(item['positionSize'])) -
                        Decimal.parse(
                            MSXConsoleJson.decimal(item['closeOrderSize'])))
                    .toString(),
            value: MSXConsoleJson.decimal(item['value']),
            margin: MSXConsoleJson.decimal(item['isolatedMargin']),
            totalPosition: MSXConsoleJson.decimal(item['tradeTotalAmount']),
            liquidationPrice: MSXConsoleJson.decimal(item['liquidationPrice']),
            bankruptcyPrice: MSXConsoleJson.decimal(item['bankruptcyPrice']),
            realizedPnl: MSXConsoleJson.decimal(item['realizedProfit']),
            pnl: MSXConsoleJson.decimal(item['profitAndLoss']),
            updatedAt: MSXConsoleJson.time(item['updatedTime']),
          ),
      ],
      hasMore: items.isNotEmpty && page * size < total,
    );
  }

  /// 筛选条关键词：纯数字按 UID 查询，否则按昵称查询；筛选面板里单独填写的优先。
  Map<String, dynamic> _transferQuery(MSXTransferFilter filter) {
    final keyword = filter.keyword.trim();
    final keywordIsUid = _digits.hasMatch(keyword);
    final time = MSXConsoleTimeRange.localDays(filter.range);
    return {
      'uid':
          filter.uid.isNotEmpty ? filter.uid : (keywordIsUid ? keyword : null),
      // 接口字段名为 nikeName
      'nikeName': filter.nickname.isNotEmpty
          ? filter.nickname
          : (keywordIsUid ? null : keyword),
      'opType': filter.opType,
      'startTime': time.start,
      'endTime': time.end,
    };
  }

  /// 汇总与列表来自同一接口，这里只取汇总字段
  @override
  Future<MSXTransferSummary> fetchTransferSummary(
    MSXTransferFilter filter,
  ) async {
    final body = MSXConsoleJson.map(await _repository.userCash({
      ..._transferQuery(filter),
      'limit': 1,
      'direction': 'NEXT',
    }));
    return MSXTransferSummary(
      deposit: MSXConsoleJson.decimal(body['internalTransferInSumU']),
      withdraw: MSXConsoleJson.decimal(body['internalTransferOutSumU']),
    );
  }

  @override
  Future<MSXConsolePage<MSXTransferRow>> fetchTransfers(
    MSXTransferFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final body = MSXConsoleJson.map(await _repository.userCash({
      ..._transferQuery(filter),
      ..._cursor(request),
    }));
    return MSXConsoleJson.cursorPage(
      body['page'],
      (item) => MSXTransferRow(
        uid: MSXConsoleJson.string(item['uid']),
        nickname: MSXConsoleJson.string(item['nikeName']),
        type: _outflowOpTypes.contains(MSXConsoleJson.integer(item['opType']))
            ? MSXTransferType.withdraw
            : MSXTransferType.deposit,
        coin: MSXConsoleJson.string(item['currency']).toUpperCase(),
        amount: MSXConsoleJson.decimal(item['num']),
        time: _time(item['time']),
        opType: MSXConsoleJson.integer(item['opType']),
        userType: MSXConsoleJson.string(item['roleDesc']),
      ),
    );
  }

  @override
  Future<MSXConsolePage<MSXAssetRow>> fetchAssets(
    MSXAssetFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final json = await _repository.assetPage({
      ..._assetQuery(filter),
      ..._cursor(request),
    });
    return MSXConsoleJson.cursorPage(json, (item) {
      final role = MSXConsoleJson.string(item['role']);
      final fatherId = MSXConsoleJson.string(item['fatherId']);
      final fatherName = MSXConsoleJson.string(item['fatherNickname']);
      return MSXAssetRow(
        uid: MSXConsoleJson.string(item['userId']),
        nickname: MSXConsoleJson.string(item['nickname']),
        total: MSXConsoleJson.decimal(item['totalAssetsU']),
        spot: MSXConsoleJson.decimal(item['spotAccountU']),
        futures: MSXConsoleJson.decimal(item['contractAccountU']),
        userType: role == 'PARTNER' || role == 'CHANNEL'
            ? MSXQueryUserType.partner
            : MSXQueryUserType.directClient,
        // 与 Web 端一致展示为「上级 UID(昵称)」
        parentPartner: fatherId.isEmpty
            ? '--'
            : (fatherName.isEmpty ? fatherId : '$fatherId($fatherName)'),
        wealth: MSXConsoleJson.decimal(item['wealthManagementAccountU']),
        userTypeLabel: MSXConsoleJson.string(item['roleLevelDesc']),
      );
    });
  }

  /// 资产筛选参数：筛选条关键词纯数字按 UID、否则按昵称，筛选面板里单独填写的优先。
  Map<String, dynamic> _assetQuery(MSXAssetFilter filter) {
    final keyword = filter.keyword.trim();
    final keywordIsUid = _digits.hasMatch(keyword);
    return {
      'uid':
          filter.uid.isNotEmpty ? filter.uid : (keywordIsUid ? keyword : null),
      'nickname': filter.nickname.isNotEmpty
          ? filter.nickname
          : (keywordIsUid ? null : keyword),
      'fatherId': filter.parentUid,
      'role': filter.userType == null
          ? null
          : (filter.userType == MSXQueryUserType.partner
              ? 'PARTNER'
              : 'DIRECTOR'),
    };
  }

  /// 与 Web 一致：导出沿用当前筛选条件，接口按分页上限最多导出 100 条
  @override
  Future<Uint8List> exportAssets(MSXAssetFilter filter) =>
      _repository.exportAssets({
        ..._assetQuery(filter),
        'limit': 100,
        'direction': 'NEXT',
      });

  /// 交易对选项与 Web 端一致转为大写，作为筛选参数原样提交。
  @override
  Future<List<String>> fetchSymbols(MSXOrderMarket market) async {
    final json = await _repository.symbolOptions(_bizType(market));
    return [
      for (final item in json is List ? json : const [])
        if (MSXConsoleJson.string(item).isNotEmpty)
          MSXConsoleJson.string(item).toUpperCase(),
    ];
  }

  /// Web 端必须指定用户 UID 才查询成交记录；未指定时返回空列表。
  @override
  Future<MSXConsolePage<MSXOrderRow>> fetchOrders(
    MSXOrderMarket market,
    MSXOrderFilter filter,
    MSXConsolePageRequest request,
  ) async {
    final uid = filter.keyword.trim();
    if (uid.isEmpty) {
      return const MSXConsolePage.empty();
    }
    final query = {
      ..._orderQuery(filter),
      ..._cursor(request),
    };
    final contract = market == MSXOrderMarket.contract;
    final json = contract
        ? await _repository.futureTrades(query)
        : await _repository.spotTrades(query);
    return MSXConsoleJson.cursorPage(
      json,
      (item) => MSXOrderRow(
        orderId: MSXConsoleJson.string(item['orderId']),
        tradeId: MSXConsoleJson.string(item['execId']),
        symbol: MSXConsoleJson.string(item['symbol']).toUpperCase(),
        side: contract
            ? _contractSide(item['positionSide'])
            : (MSXConsoleJson.integer(item['orderSide']) == 1
                ? MSXOrderSide.buy
                : MSXOrderSide.sell),
        price: MSXConsoleJson.decimal(item['price']),
        quantity: MSXConsoleJson.decimal(item['quantity']),
        time: _time(item['tradeTime']),
        uid: uid,
        feeCoin: MSXConsoleJson.string(item['feeCoin']).toUpperCase(),
        fee: MSXConsoleJson.decimal(item['fee']),
        rebate: MSXConsoleJson.decimal(item['commissionAmountU']),
        isRisk: MSXConsoleJson.flag(item['isRisk']),
      ),
    );
  }

  /// 成交查询参数：UID、交易对和按当地日期计算的时间范围
  Map<String, dynamic> _orderQuery(MSXOrderFilter filter) {
    final time = MSXConsoleTimeRange.localDays(filter.range);
    return {
      'uid': filter.keyword.trim(),
      'symbol': filter.symbol,
      'startTime': time.start,
      'endTime': time.end,
    };
  }

  /// 与 Web 一致：必须指定 UID，导出沿用当前筛选条件和首页 10 条的分页参数
  @override
  Future<Uint8List> exportOrders(MSXOrderMarket market, MSXOrderFilter filter) {
    if (filter.keyword.trim().isEmpty) {
      throw ArgumentError('partner console order export requires uid');
    }
    return _repository.exportTrades(
      {..._orderQuery(filter), 'limit': 10, 'direction': 'NEXT'},
      futures: market == MSXOrderMarket.contract,
    );
  }

  static String _bizType(MSXOrderMarket market) =>
      market == MSXOrderMarket.contract ? 'FUTURES' : 'SPOT';

  /// 合约 positionSide：0 买入开多、1 卖出开空、2 卖出平多、3 买入平空
  static MSXOrderSide _contractSide(dynamic raw) {
    switch (MSXConsoleJson.integer(raw)) {
      case 1:
        return MSXOrderSide.openShort;
      case 2:
        return MSXOrderSide.closeLong;
      case 3:
        return MSXOrderSide.closeShort;
      default:
        return MSXOrderSide.openLong;
    }
  }
}
