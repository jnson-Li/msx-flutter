import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';

/// 资金记录页顶部的 10 个业务 Tab，顺序严格对齐 V2 设计稿（公司行动在空投之后）。
enum MSXFundingHistoryTab {
  overview,
  deposit,
  withdraw,
  transfer,
  xcard,
  preIpo,
  activityReward,
  rebate,
  airdrop,
  corporateAction;

  /// 共用 `/ex/spot/balance/fund/records` 接口时对应的 `bizScene` 参数；总览传 null。
  String? get fundRecordsBizScene {
    switch (this) {
      case MSXFundingHistoryTab.overview:
        return null;
      case MSXFundingHistoryTab.xcard:
        return 'XCARD';
      case MSXFundingHistoryTab.preIpo:
        return 'IPO';
      case MSXFundingHistoryTab.activityReward:
        return 'WELFARE';
      case MSXFundingHistoryTab.rebate:
        return 'REBATE';
      case MSXFundingHistoryTab.deposit:
      case MSXFundingHistoryTab.withdraw:
      case MSXFundingHistoryTab.transfer:
      case MSXFundingHistoryTab.airdrop:
      case MSXFundingHistoryTab.corporateAction:
        return null;
    }
  }

  /// 是否走 `/ex/spot/balance/fund/records` 接口。
  bool get usesFundRecordsEndpoint {
    switch (this) {
      case MSXFundingHistoryTab.overview:
      case MSXFundingHistoryTab.xcard:
      case MSXFundingHistoryTab.preIpo:
      case MSXFundingHistoryTab.activityReward:
      case MSXFundingHistoryTab.rebate:
        return true;
      case MSXFundingHistoryTab.deposit:
      case MSXFundingHistoryTab.withdraw:
      case MSXFundingHistoryTab.transfer:
      case MSXFundingHistoryTab.airdrop:
      case MSXFundingHistoryTab.corporateAction:
        return false;
    }
  }

  /// 页面顶部当前可见的 9 个业务 Tab：隐藏「空投」Tab，「公司行动」放在最后。
  static const List<MSXFundingHistoryTab> visibleTabs = [
    MSXFundingHistoryTab.overview,
    MSXFundingHistoryTab.deposit,
    MSXFundingHistoryTab.withdraw,
    MSXFundingHistoryTab.transfer,
    MSXFundingHistoryTab.xcard,
    MSXFundingHistoryTab.preIpo,
    MSXFundingHistoryTab.activityReward,
    MSXFundingHistoryTab.rebate,
    MSXFundingHistoryTab.corporateAction,
  ];

  /// 若当前 Tab 处于隐藏状态（如 `airdrop`），安全回退至「总览」Tab。
  MSXFundingHistoryTab get visibleOrDefault =>
      visibleTabs.contains(this) ? this : MSXFundingHistoryTab.overview;

  /// 路由查询参数 `tab` 使用的稳定标识。
  String get queryName => name;

  /// 解析路由查询参数 `tab`：校验缺失、大小写、已隐藏 Tab 及非法值，无法识别时安全回退至「总览」。
  static MSXFundingHistoryTab fromQuery(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) {
      return MSXFundingHistoryTab.overview;
    }
    for (final tab in visibleTabs) {
      if (tab.name.toLowerCase() == normalized) {
        return tab;
      }
    }
    switch (normalized) {
      case 'pre_ipo':
      case 'ipo':
        return MSXFundingHistoryTab.preIpo;
      case 'activity_reward':
        return MSXFundingHistoryTab.activityReward;
      case 'corporate_action':
        return MSXFundingHistoryTab.corporateAction;
      default:
        return MSXFundingHistoryTab.overview;
    }
  }
}

/// 资金记录页统一列表项抽象模型：保留各异构数据源的原始强类型记录，由视图层按当前语言渲染。
abstract class MSXFundingHistoryItem {
  const MSXFundingHistoryItem();

  String? get itemId;
}

class MSXFundingHistoryFundItem extends MSXFundingHistoryItem {
  const MSXFundingHistoryFundItem(this.record);

  final MSXNewFundingRecord record;

  @override
  String? get itemId => record.id;
}

class MSXFundingHistoryDepositItem extends MSXFundingHistoryItem {
  const MSXFundingHistoryDepositItem(this.record);

  final MSXFundingDepositRecord record;

  @override
  String? get itemId => record.id;
}

class MSXFundingHistoryWithdrawItem extends MSXFundingHistoryItem {
  const MSXFundingHistoryWithdrawItem(this.record);

  final MSXFundingWithdrawRecord record;

  @override
  String? get itemId => record.id;
}

class MSXFundingHistoryTransferItem extends MSXFundingHistoryItem {
  const MSXFundingHistoryTransferItem(this.record);

  final MSXFundingTransferRecord record;

  @override
  String? get itemId => record.id;
}

/// 通用列表去重：按 `itemId` 剔除已加载记录或同页重复项，无 `id` 的项原样保留。
List<T> excludeLoadedFundingItems<T extends MSXFundingHistoryItem>(
  List<T> loaded,
  List<T> incoming,
) {
  final seen = <String>{
    for (final item in loaded)
      if (item.itemId?.isNotEmpty ?? false) item.itemId!,
  };
  return incoming.where((item) {
    final id = item.itemId;
    if (id == null || id.isEmpty) {
      return true;
    }
    return seen.add(id);
  }).toList();
}

/// `GET /ex/spot/wallet/deposit/history` 与 `GET /ex/spot/wallet/withdraw/history` 共用的页码查询参数。
/// 默认仅查询资金账户充提订单（`bizType=15`）；时间筛选仅在选择区间后传入毫秒时间戳。
class MSXFundingWalletOrderQuery {
  const MSXFundingWalletOrderQuery({
    this.bizType = fundBizType,
    this.startTime,
    this.endTime,
    this.page = 1,
    this.size = pageSize,
  });

  /// 充提历史接口中资金账户对应的 `bizType` 编码。
  static const fundBizType = 15;
  static const pageSize = 20;

  final int? bizType;
  final int? startTime;
  final int? endTime;
  final int page;
  final int size;

  Map<String, dynamic> toParameters() {
    final parameters = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (bizType != null) {
      parameters['bizType'] = bizType;
    }
    if (startTime != null) {
      parameters['startTime'] = startTime;
    }
    if (endTime != null) {
      parameters['endTime'] = endTime;
    }
    return parameters;
  }
}

/// 充值订单记录（`GET /ex/spot/wallet/deposit/history`）。
class MSXFundingDepositRecord {
  const MSXFundingDepositRecord({
    required this.id,
    required this.type,
    required this.currency,
    required this.amount,
    required this.status,
    required this.createdTimes,
    this.address,
    this.memo,
  });

  final String? id;

  /// `0` 链上充值，`1` 内部转账。
  final int? type;
  final String? currency;
  final String? amount;
  final int? status;
  final int? createdTimes;
  final String? address;
  final String? memo;

  bool get isInternalTransfer => type == 1;
}

class MSXFundingDepositPage {
  const MSXFundingDepositPage({
    required this.hasNext,
    required this.items,
    this.totalCount,
  });

  final bool hasNext;
  final List<MSXFundingDepositRecord> items;
  final int? totalCount;

  /// 解析充值订单分页响应：`totalCount` 为总条数，`pageCount` 为当前页条数而非总页数。
  static MSXFundingDepositPage? tryParse(
    Object? json, {
    int page = 1,
    int pageSize = MSXFundingWalletOrderQuery.pageSize,
  }) {
    if (json is! Map) {
      return null;
    }
    final items = <MSXFundingDepositRecord>[];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map) {
          items.add(
            MSXFundingDepositRecord(
              id: _readText(raw['id']),
              type: _readInt(raw['type']),
              currency: _readText(raw['currency']),
              amount: _readText(raw['amount']),
              status: _readInt(raw['status']),
              createdTimes: _readInt(raw['createdTimes']),
              address: _readText(raw['address']),
              memo: _readText(raw['memo']),
            ),
          );
        }
      }
    }
    final totalCount = _readInt(json['totalCount']);
    final hasNext = json['hasNext'] is bool
        ? json['hasNext'] as bool
        : (totalCount != null && totalCount >= 0
            ? items.isNotEmpty && page * pageSize < totalCount
            : items.length >= pageSize);
    return MSXFundingDepositPage(
      hasNext: hasNext,
      items: items,
      totalCount: totalCount,
    );
  }
}

/// 提现订单记录（`GET /ex/spot/wallet/withdraw/history`）。
class MSXFundingWithdrawRecord {
  const MSXFundingWithdrawRecord({
    required this.id,
    required this.type,
    required this.currency,
    required this.amount,
    required this.status,
    required this.createdTimes,
    this.address,
    this.memo,
  });

  final String? id;

  /// `0` 链上提现，`1` 内部转账。
  final int? type;
  final String? currency;
  final String? amount;
  final int? status;
  final int? createdTimes;
  final String? address;
  final String? memo;

  bool get isInternalTransfer => type == 1;
}

class MSXFundingWithdrawPage {
  const MSXFundingWithdrawPage({
    required this.hasNext,
    required this.items,
    this.totalCount,
  });

  final bool hasNext;
  final List<MSXFundingWithdrawRecord> items;
  final int? totalCount;

  /// 解析提现订单分页响应：按 `totalCount` 与已请求页边界计算是否仍有下一页。
  static MSXFundingWithdrawPage? tryParse(
    Object? json, {
    int page = 1,
    int pageSize = MSXFundingWalletOrderQuery.pageSize,
  }) {
    if (json is! Map) {
      return null;
    }
    final items = <MSXFundingWithdrawRecord>[];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map) {
          items.add(
            MSXFundingWithdrawRecord(
              id: _readText(raw['id']),
              type: _readInt(raw['type']),
              currency: _readText(raw['currency']),
              amount: _readText(raw['amount']),
              status: _readInt(raw['status']),
              createdTimes: _readInt(raw['createdTimes']),
              address: _readText(raw['address']),
              memo: _readText(raw['memo']),
            ),
          );
        }
      }
    }
    final totalCount = _readInt(json['totalCount']);
    final hasNext = json['hasNext'] is bool
        ? json['hasNext'] as bool
        : (totalCount != null && totalCount >= 0
            ? items.isNotEmpty && page * pageSize < totalCount
            : items.length >= pageSize);
    return MSXFundingWithdrawPage(
      hasNext: hasNext,
      items: items,
      totalCount: totalCount,
    );
  }
}

/// `GET /ex/spot/balance/fund/transfer-record` 游标分页查询参数。
/// 契约要求：默认仅查询资金账户（`baseBizType=FUND`），`startTime` 和 `endTime` 必须同时传入才生效。
class MSXFundingTransferQuery {
  const MSXFundingTransferQuery({
    this.baseBizType = fundBaseBizType,
    this.fromId,
    this.startTime,
    this.endTime,
    this.limit = pageLimit,
  });

  static const fundBaseBizType = 'FUND';
  static const pageLimit = 20;

  final String? baseBizType;
  final String? fromId;
  final int? startTime;
  final int? endTime;
  final int limit;

  Map<String, dynamic> toParameters() {
    final parameters = <String, dynamic>{
      'direction': 'NEXT',
      'limit': limit,
    };
    final baseAccount = baseBizType?.trim();
    if (baseAccount != null && baseAccount.isNotEmpty) {
      parameters['baseBizType'] = baseAccount;
    }
    final cursor = fromId?.trim();
    if (cursor != null && cursor.isNotEmpty) {
      parameters['fromId'] = cursor;
    }
    if (startTime != null && endTime != null) {
      parameters['startTime'] = startTime;
      parameters['endTime'] = endTime;
    }
    return parameters;
  }
}

/// 划转记录（`GET /ex/spot/balance/fund/transfer-record`）。
class MSXFundingTransferRecord {
  const MSXFundingTransferRecord({
    required this.id,
    required this.currency,
    required this.amount,
    required this.bizType,
    required this.toBizType,
    required this.state,
    required this.createdTime,
    this.bizId,
  });

  final String? id;
  final String? bizId;
  final String? currency;
  final String? amount;
  final String? bizType;
  final String? toBizType;
  final int? state;
  final int? createdTime;

  /// 以资金账户（`FUND`）为视角判定收支符号：
  /// 转入资金账户为 `+`，从资金账户转出及异常转出单兜底为 `-`，确保有效非零金额始终带正负号。
  MSXFundingAmountSign get amountSign {
    final from = bizType?.trim().toUpperCase();
    final to = toBizType?.trim().toUpperCase();
    if (to == 'FUND' && from != 'FUND') {
      return MSXFundingAmountSign.plus;
    }
    return MSXFundingAmountSign.minus;
  }
}

class MSXFundingTransferPage {
  const MSXFundingTransferPage({
    required this.hasNext,
    required this.items,
  });

  final bool hasNext;
  final List<MSXFundingTransferRecord> items;

  static MSXFundingTransferPage? tryParse(
    Object? json, {
    int limit = MSXFundingTransferQuery.pageLimit,
  }) {
    if (json is! Map) {
      return null;
    }
    final items = <MSXFundingTransferRecord>[];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map) {
          items.add(
            MSXFundingTransferRecord(
              id: _readText(raw['id']),
              bizId: _readText(raw['bizId']),
              currency: _readText(raw['currency']),
              amount: _readText(raw['amount']),
              bizType: _readText(raw['bizType']),
              toBizType: _readText(raw['toBizType']),
              state: _readInt(raw['state']),
              createdTime: _readInt(raw['createdTime']),
            ),
          );
        }
      }
    }
    final hasNext = json['hasNext'] is bool
        ? (json['hasNext'] as bool) && items.isNotEmpty
        : items.length >= limit;
    return MSXFundingTransferPage(
      hasNext: hasNext,
      items: items,
    );
  }
}

String? _readText(Object? value) {
  if (value == null) {
    return null;
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

int? _readInt(Object? value) {
  if (value is int) {
    return value;
  }
  return int.tryParse(value?.toString() ?? '');
}
