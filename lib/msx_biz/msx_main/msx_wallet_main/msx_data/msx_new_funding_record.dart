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

/// 备注类型，由 type + bizScene 决定。除划转、链上充值、提现和「其他」外，
/// 展示时都要拼接接口返回的 remark。
enum MSXNewFundingRecordRemarkKind {
  transfer,
  activityReward,
  internalTransfer,
  chainDeposit,
  chainWithdraw,
  globalRemittance,
  cardWithdraw,
  cardTopUp,
  ipoRedeem,
  ipoSubscribe,
  ipoRefund,
  rebate,
  other,
}

/// 活动奖励 remark 花括号段里已登记的子业务（后端 FundSubBizTypeEnum）。
enum MSXNewFundingSubBizKind {
  blindBox,
  checkIn,
  invite,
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
    this.page = 1,
  });

  static const pageSize = 10;

  final MSXNewFundingRecordSideFilter side;
  final int? startTime;
  final int? endTime;

  /// 页码从 1 开始。
  final int page;

  /// 分页只有 `page` 和 `size`。筛选时才补上对应字段。
  Map<String, dynamic> toParameters() {
    final parameters = <String, dynamic>{
      'page': page,
      'size': pageSize,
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
    this.remark,
    this.bizScene,
  });

  final String? id;
  final String? currency;
  final String? amount;
  final String? side;
  final String? type;
  final String? bizType;
  final String? toBizType;
  final int? timestamp;
  final String? remark;
  final String? bizScene;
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
      remark: _text(json['remark']),
      bizScene: _text(json['bizScene']),
    );
  }

  /// 服务端明确给了 hasNext 时以它为准；没给时用本页是否满页判断能否继续翻。
  static bool _readHasNext(Object? value, int itemCount) {
    if (value is bool) {
      return value;
    }
    return itemCount >= MSXNewFundingRecordQuery.pageSize;
  }

  /// 页码翻页时，新增流水会把上一页末尾挤到下一页开头，按 id 去掉已加载的记录。
  /// 同一页内重复的 id 只保留第一条；没有 id 的记录无法判断是否重复，原样保留。
  static List<MSXNewFundingRecord> excludeLoaded(
    List<MSXNewFundingRecord> loaded,
    List<MSXNewFundingRecord> incoming,
  ) {
    final seen = <String>{
      for (final record in loaded)
        if (record.id?.isNotEmpty ?? false) record.id!,
    };
    return incoming.where((record) {
      final id = record.id;
      if (id == null || id.isEmpty) {
        return true;
      }
      return seen.add(id);
    }).toList();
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

  /// 按后端备注规则的优先级判断：划转先于 bizScene；XCARD、旧值 IPO 还要看 type。
  /// 都不匹配（含 bizScene 为空的历史数据、已删除的数字类型）归为「其他」。
  static MSXNewFundingRecordRemarkKind remarkKindOf({
    required String? type,
    required String? bizScene,
  }) {
    final billType = type?.trim().toUpperCase();
    if (billType == 'TRANSFER_OUT' || billType == 'TRANSFER_IN') {
      return MSXNewFundingRecordRemarkKind.transfer;
    }
    switch (bizScene?.trim().toUpperCase()) {
      // ACTIVITY_REWAED 是业务方确认的写法，同时兼容正确拼写。
      case 'ACTIVITY_REWAED':
      case 'ACTIVITY_REWARD':
        return MSXNewFundingRecordRemarkKind.activityReward;
      case 'INTERNAL_TRANSFER':
        return MSXNewFundingRecordRemarkKind.internalTransfer;
      case 'CHAIN_DEPOSIT':
        return MSXNewFundingRecordRemarkKind.chainDeposit;
      case 'CHAIN_WITHDRAW':
        return MSXNewFundingRecordRemarkKind.chainWithdraw;
      case 'GLOBAL_REMITTANCE':
        return MSXNewFundingRecordRemarkKind.globalRemittance;
      case 'REBATE':
        return MSXNewFundingRecordRemarkKind.rebate;
      case 'XCARD':
        switch (billType) {
          case 'FUND_STD_ADD':
            return MSXNewFundingRecordRemarkKind.cardWithdraw;
          case 'FUND_STD_SUB':
            return MSXNewFundingRecordRemarkKind.cardTopUp;
        }
        return MSXNewFundingRecordRemarkKind.other;
      // IPO.SUBSCRIBE / IPO.REDEEM / IPO.REFUND 直接区分子业务；
      // 旧数据只有 IPO，仍按 type 区分。
      case 'IPO.SUBSCRIBE':
        return MSXNewFundingRecordRemarkKind.ipoSubscribe;
      case 'IPO.REDEEM':
        return MSXNewFundingRecordRemarkKind.ipoRedeem;
      case 'IPO.REFUND':
        return MSXNewFundingRecordRemarkKind.ipoRefund;
      case 'IPO':
        switch (billType) {
          case 'FUND_STD_ADD':
            return MSXNewFundingRecordRemarkKind.ipoRedeem;
          case 'FUND_STD_SUB':
            return MSXNewFundingRecordRemarkKind.ipoSubscribe;
          case 'FUND_STD_REFUND':
            return MSXNewFundingRecordRemarkKind.ipoRefund;
        }
        return MSXNewFundingRecordRemarkKind.other;
      default:
        return MSXNewFundingRecordRemarkKind.other;
    }
  }

  /// 业务方可能写进 remark 的中文业务名（含后端 FundRecordTypeEnum 前缀）。
  /// 非中文界面也要靠它识别重复，不用于展示。
  static const _backendPrefixes = <MSXNewFundingRecordRemarkKind, List<String>>{
    MSXNewFundingRecordRemarkKind.internalTransfer: ['内部转账'],
    MSXNewFundingRecordRemarkKind.globalRemittance: ['全球速汇'],
    MSXNewFundingRecordRemarkKind.cardWithdraw: ['卡提现'],
    MSXNewFundingRecordRemarkKind.cardTopUp: ['充卡'],
    MSXNewFundingRecordRemarkKind.ipoRedeem: ['IPO赎回'],
    MSXNewFundingRecordRemarkKind.ipoSubscribe: ['IPO申购'],
    MSXNewFundingRecordRemarkKind.ipoRefund: ['IPO退款', '退款'],
    MSXNewFundingRecordRemarkKind.rebate: ['返佣'],
  };

  static const _subBizValues = <String, MSXNewFundingSubBizKind>{
    'BlindBox': MSXNewFundingSubBizKind.blindBox,
    'CheckIn': MSXNewFundingSubBizKind.checkIn,
    'Invite': MSXNewFundingSubBizKind.invite,
  };

  static final _braceSegment = RegExp(r'\{([^{}]*)\}');

  /// 生成备注列文案。[label] 返回各备注类型的本地化前缀（transfer 为「划转」，
  /// other 为「其他」，activityReward 为 remark 为空时的兜底业务名）。
  static String remarkText(
    MSXNewFundingRecord record, {
    required String Function(MSXNewFundingRecordRemarkKind kind) label,
    required String Function(MSXNewFundingAccountKind kind) accountName,
    required String Function(MSXNewFundingSubBizKind kind) subBizName,
  }) {
    final kind = remarkKindOf(type: record.type, bizScene: record.bizScene);
    switch (kind) {
      case MSXNewFundingRecordRemarkKind.transfer:
        final from = accountKindOf(record.bizType);
        final to = accountKindOf(record.toBizType);
        return transferRemark(
          transferLabel: label(kind),
          fromLabel: from == null ? null : accountName(from),
          toLabel: to == null ? null : accountName(to),
        );
      case MSXNewFundingRecordRemarkKind.activityReward:
        final parsed = activityRewardRemark(record.remark, subBizName);
        return parsed.isEmpty ? label(kind) : parsed;
      case MSXNewFundingRecordRemarkKind.chainDeposit:
      case MSXNewFundingRecordRemarkKind.chainWithdraw:
      case MSXNewFundingRecordRemarkKind.other:
        return label(kind);
      case MSXNewFundingRecordRemarkKind.internalTransfer:
      case MSXNewFundingRecordRemarkKind.globalRemittance:
      case MSXNewFundingRecordRemarkKind.cardWithdraw:
      case MSXNewFundingRecordRemarkKind.cardTopUp:
      case MSXNewFundingRecordRemarkKind.ipoRedeem:
      case MSXNewFundingRecordRemarkKind.ipoSubscribe:
      case MSXNewFundingRecordRemarkKind.ipoRefund:
      case MSXNewFundingRecordRemarkKind.rebate:
        return prefixedRemark(
          prefix: label(kind),
          remark: record.remark,
          backendPrefixes: _backendPrefixes[kind] ?? const [],
        );
    }
  }

  /// 「前缀-remark」。remark 为空，或与前缀（本地化或后端中文）相同时只显示前缀。
  static String prefixedRemark({
    required String prefix,
    required String? remark,
    List<String> backendPrefixes = const [],
  }) {
    final text = remark?.trim() ?? '';
    if (text.isEmpty) {
      return prefix;
    }
    final lower = text.toLowerCase();
    if (lower == prefix.trim().toLowerCase() ||
        backendPrefixes.any((item) => lower == item.toLowerCase())) {
      return prefix;
    }
    return '$prefix-$text';
  }

  /// 活动奖励 remark 按花括号分段，用「-」连接，空段忽略。
  /// 不含「{」或一个段都没匹配上时原样返回；已登记的子业务换成本地化名称。
  static String activityRewardRemark(
    String? remark,
    String Function(MSXNewFundingSubBizKind kind) subBizName,
  ) {
    final text = remark?.trim() ?? '';
    if (text.isEmpty || !text.contains('{')) {
      return text;
    }
    final matches = _braceSegment.allMatches(text).toList();
    if (matches.isEmpty) {
      return text;
    }
    final segments = <String>[];
    for (final match in matches) {
      final segment = match.group(1)!.trim();
      if (segment.isEmpty) {
        continue;
      }
      final subBiz = _subBizValues[segment];
      segments.add(subBiz == null ? segment : subBizName(subBiz));
    }
    return segments.join('-');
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
