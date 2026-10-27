import 'package:intl/intl.dart';

/// 资金流水类型筛选。全部不传 `side`，收入是 `ADD`，支出是 `SUB`。
enum MSXNewFundingRecordSideFilter {
  all,
  income,
  expense;

  String? get queryValue {
    switch (this) {
      case MSXNewFundingRecordSideFilter.all:
        return null;
      case MSXNewFundingRecordSideFilter.income:
        return 'ADD';
      case MSXNewFundingRecordSideFilter.expense:
        return 'SUB';
    }
  }
}

/// 单条记录的收支。无法识别时页面显示 `--`，不能当成收入或支出。
enum MSXNewFundingRecordSideKind {
  income,
  expense,
  unknown,
}

/// 备注只认三种业务类型，其余显示「其他」。不使用接口返回的 remark。
enum MSXNewFundingRecordRemarkKind {
  ipoRedeem,
  ipoSubscribe,
  transfer,
  other,
}

/// 划转备注里已确认的账本。RWA 合约使用 FUTURES_RWA_U。
enum MSXNewFundingAccountKind {
  spot,
  fund,
  rwaSpot,
  usdtFutures,
  rwaContract,
}

/// 时间筛选。未选择时不传起止时间，按钮保持「不限时间」。
enum MSXNewFundingDateFilterKind {
  unlimited,
  last7,
  last30,
  last90,
  range,
}

class MSXNewFundingDateFilter {
  const MSXNewFundingDateFilter.unlimited()
      : kind = MSXNewFundingDateFilterKind.unlimited,
        start = null,
        end = null;

  const MSXNewFundingDateFilter({
    required this.kind,
    required this.start,
    required this.end,
  });

  final MSXNewFundingDateFilterKind kind;
  final DateTime? start;
  final DateTime? end;

  bool get isUnlimited => kind == MSXNewFundingDateFilterKind.unlimited;

  int? get startMillis => isUnlimited ? null : start?.millisecondsSinceEpoch;

  int? get endMillis => isUnlimited ? null : end?.millisecondsSinceEpoch;
}

/// `GET /ex/spot/balance/fund/records` 的查询参数。
class MSXNewFundingRecordQuery {
  const MSXNewFundingRecordQuery({
    this.side = MSXNewFundingRecordSideFilter.all,
    this.startTime,
    this.endTime,
    this.fromId,
  });

  static const pageLimit = 20;
  static const directionNext = 'NEXT';

  final MSXNewFundingRecordSideFilter side;
  final int? startTime;
  final int? endTime;
  final String? fromId;

  /// 首页只有 `limit` 和 `direction`。筛选和翻页才补上对应字段。
  Map<String, dynamic> toParameters() {
    final parameters = <String, dynamic>{
      'limit': pageLimit,
      'direction': directionNext,
    };
    final sideValue = side.queryValue;
    if (sideValue != null) {
      parameters['side'] = sideValue;
    }
    if (startTime != null) {
      parameters['startTime'] = startTime;
    }
    if (endTime != null) {
      parameters['endTime'] = endTime;
    }
    final cursor = fromId?.trim() ?? '';
    if (cursor.isNotEmpty) {
      parameters['fromId'] = cursor;
    }
    return parameters;
  }
}

class MSXNewFundingRecord {
  const MSXNewFundingRecord({
    required this.id,
    required this.currency,
    required this.amount,
    required this.side,
    required this.type,
    required this.bizType,
    required this.toBizType,
    required this.timestamp,
  });

  final String? id;
  final String? currency;
  final String? amount;
  final String? side;
  final String? type;
  final String? bizType;
  final String? toBizType;
  final int? timestamp;
}

class MSXNewFundingRecordPage {
  const MSXNewFundingRecordPage({
    required this.hasNext,
    required this.items,
  });

  final bool hasNext;
  final List<MSXNewFundingRecord> items;

  /// [json] 是接口 data。不是对象时返回 null，避免把失败响应当成空列表。
  static MSXNewFundingRecordPage? tryParse(Object? json) {
    if (json is! Map) {
      return null;
    }
    final items = <MSXNewFundingRecord>[];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        final record = _parseItem(raw);
        if (record != null) {
          items.add(record);
        }
      }
    }
    return MSXNewFundingRecordPage(
      hasNext: _readHasNext(json['hasNext'], items.length),
      items: items,
    );
  }

  static MSXNewFundingRecord? _parseItem(Object? json) {
    if (json is! Map) {
      return null;
    }
    // 流水接口币种是 coin、时间是 createdTime。缺省时再读账单字段名。
    return MSXNewFundingRecord(
      id: _text(json['id']),
      currency: _text(json['coin'] ?? json['currency']),
      amount: _text(json['amount']),
      side: _text(json['side']),
      type: _text(json['type']),
      bizType: _text(json['bizType']),
      toBizType: _text(json['toBizType']),
      timestamp: _millis(json['createdTime'] ?? json['timestamp']),
    );
  }

  /// 服务端明确给了 hasNext 时以它为准；没给时用本页是否满页判断能否继续翻。
  static bool _readHasNext(Object? value, int itemCount) {
    if (value is bool) {
      return value;
    }
    return itemCount >= MSXNewFundingRecordQuery.pageLimit;
  }

  static String? _text(Object? value) {
    if (value == null) {
      return null;
    }
    final text = value.toString().trim();
    if (text.isEmpty) {
      return null;
    }
    return text;
  }

  static int? _millis(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '');
  }
}

class MSXNewFundingRecordDisplay {
  static const missing = '--';

  static MSXNewFundingRecordSideKind sideKindOf(String? side) {
    switch (side?.trim().toUpperCase()) {
      case 'ADD':
        return MSXNewFundingRecordSideKind.income;
      case 'SUB':
        return MSXNewFundingRecordSideKind.expense;
      default:
        return MSXNewFundingRecordSideKind.unknown;
    }
  }

  /// 只映射已经确认的账本。认不出时返回 null，备注不再编账户名。
  static MSXNewFundingAccountKind? accountKindOf(String? bizType) {
    switch (bizType?.trim().toUpperCase()) {
      case 'SPOT':
        return MSXNewFundingAccountKind.spot;
      case 'FUND':
        return MSXNewFundingAccountKind.fund;
      case 'RWA_SPOT':
        return MSXNewFundingAccountKind.rwaSpot;
      case 'FUTURES_U':
        return MSXNewFundingAccountKind.usdtFutures;
      case 'FUTURES_RWA_U':
        return MSXNewFundingAccountKind.rwaContract;
      default:
        return null;
    }
  }

  /// 两端账户都认识时写成「划转（转出>转入）」，否则只保留划转。
  static String transferRemark({
    required String transferLabel,
    required String? fromLabel,
    required String? toLabel,
  }) {
    if (fromLabel == null ||
        fromLabel.isEmpty ||
        toLabel == null ||
        toLabel.isEmpty) {
      return transferLabel;
    }
    return '$transferLabel（$fromLabel>$toLabel）';
  }

  static MSXNewFundingRecordRemarkKind remarkKindOf(String? type) {
    switch (type?.trim()) {
      case 'FUND_IPO_ADD':
        return MSXNewFundingRecordRemarkKind.ipoRedeem;
      case 'FUND_IPO_SUB':
        return MSXNewFundingRecordRemarkKind.ipoSubscribe;
      case 'TRANSFER_OUT':
        return MSXNewFundingRecordRemarkKind.transfer;
      default:
        return MSXNewFundingRecordRemarkKind.other;
    }
  }

  static String currencyTitle(String? currency) {
    final text = currency?.trim() ?? '';
    if (text.isEmpty) {
      return missing;
    }
    return text.toUpperCase();
  }

  static String amountText(String? amount, String? currency) {
    final amountText = amount?.trim() ?? '';
    if (amountText.isEmpty) {
      return missing;
    }
    final currencyText = currency?.trim() ?? '';
    if (currencyText.isEmpty) {
      return amountText;
    }
    return '$amountText ${currencyText.toUpperCase()}';
  }

  static String timeText(int? timestamp) {
    if (timestamp == null || timestamp <= 0) {
      return missing;
    }
    return DateFormat('yyyy-MM-dd HH:mm:ss')
        .format(DateTime.fromMillisecondsSinceEpoch(timestamp));
  }
}
