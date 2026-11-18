import 'package:decimal/decimal.dart';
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

/// 金额展示符号：正号收入、负号支出、无符号（未知方向或非资金账户互转）。
enum MSXFundingAmountSign {
  none,
  plus,
  minus,
}

/// 资金流水状态枚举：对应接口 `INIT`、`SUCCESS`、`FAILURE`。
enum MSXNewFundingRecordStateKind {
  pending,
  success,
  failure,
  unknown,
}

/// 新版资金记录双行卡片的业务分类（决定左上主标题与右下副文案组装策略）。
enum MSXNewFundingRecordCategory {
  transfer,
  chainDeposit,
  chainWithdraw,
  internalTransferIn,
  internalTransferOut,
  internalTransfer,
  xcardRechargeCard,
  xcardWithdraw,
  xcardGlobalRemittance,
  xcardManualRecharge,
  xcardFirstRecharge,
  xcardCashback,
  xcardSupremeGift,
  xcardOther,
  ipoSubscribe,
  ipoRedeem,
  ipoRefund,
  ipoOther,
  activityReward,
  rebate,
  airdrop,
  other,
}

/// 旧版备注类型枚举，保留以兼容既有备注组装逻辑与测试。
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
    this.bizScene,
    this.startTime,
    this.endTime,
    this.page = 1,
    this.size = pageSize,
  });

  static const pageSize = 20;

  final MSXNewFundingRecordSideFilter side;
  final String? bizScene;
  final int? startTime;
  final int? endTime;

  /// 页码从 1 开始。
  final int page;
  final int size;

  /// 组装查询字典：未指定筛选条件时不携带对应键值，避免向后端传空串导致误判为空页。
  Map<String, dynamic> toParameters() {
    final parameters = <String, dynamic>{
      'page': page,
      'size': size,
    };
    final sideValue = side.queryValue;
    if (sideValue != null) {
      parameters['side'] = sideValue;
    }
    final sceneText = bizScene?.trim();
    if (sceneText != null && sceneText.isNotEmpty) {
      parameters['bizScene'] = sceneText;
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
    this.bizId,
    this.remark,
    this.bizScene,
    this.state,
  });

  final String? id;
  final String? bizId;
  final String? currency;
  final String? amount;
  final String? side;
  final String? type;
  final String? bizType;
  final String? toBizType;
  final int? timestamp;
  final String? remark;
  final String? bizScene;
  final String? state;
}

class MSXNewFundingRecordPage {
  const MSXNewFundingRecordPage({
    required this.hasNext,
    required this.items,
    this.totalCount,
  });

  final bool hasNext;
  final List<MSXNewFundingRecord> items;
  final int? totalCount;

  /// [json] 是接口 data。不是对象时返回 null，避免把失败响应当成空列表。
  /// 分页契约：`totalCount` 为总条数，`pageCount` 为当前页条数（非总页数）。
  static MSXNewFundingRecordPage? tryParse(
    Object? json, {
    int page = 1,
    int pageSize = MSXNewFundingRecordQuery.pageSize,
  }) {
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
    final totalCount = _intOrNull(json['totalCount']);
    return MSXNewFundingRecordPage(
      hasNext: _readHasNext(
        hasNextValue: json['hasNext'],
        totalCount: totalCount,
        page: page,
        pageSize: pageSize,
        itemCount: items.length,
      ),
      items: items,
      totalCount: totalCount,
    );
  }

  static MSXNewFundingRecord? _parseItem(Object? json) {
    if (json is! Map) {
      return null;
    }
    // 流水接口币种是 coin、时间是 createdTime。缺省时再读账单字段名。
    return MSXNewFundingRecord(
      id: _text(json['id']),
      bizId: _text(json['bizId']),
      currency: _text(json['coin'] ?? json['currency']),
      amount: _text(json['amount']),
      side: _text(json['side']),
      type: _text(json['type']),
      bizType: _text(json['bizType']),
      toBizType: _text(json['toBizType']),
      timestamp: _intOrNull(json['createdTime'] ?? json['timestamp']),
      remark: _text(json['remark']),
      bizScene: _text(json['bizScene']),
      state: _text(json['state']),
    );
  }

  /// 优先级：服务端显式 `hasNext` > `totalCount` 总数对比 > 本页是否满页。
  static bool _readHasNext({
    required Object? hasNextValue,
    required int? totalCount,
    required int page,
    required int pageSize,
    required int itemCount,
  }) {
    if (hasNextValue is bool) {
      return hasNextValue;
    }
    if (totalCount != null && totalCount >= 0) {
      return itemCount > 0 && page * pageSize < totalCount;
    }
    return itemCount >= pageSize;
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

  static int? _intOrNull(Object? value) {
    if (value is int) {
      return value;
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

  /// 流水记录收支符号：ADD 为正，SUB 为负，无法识别时不强加正负号。
  static MSXFundingAmountSign amountSignOfSide(String? side) {
    switch (sideKindOf(side)) {
      case MSXNewFundingRecordSideKind.income:
        return MSXFundingAmountSign.plus;
      case MSXNewFundingRecordSideKind.expense:
        return MSXFundingAmountSign.minus;
      case MSXNewFundingRecordSideKind.unknown:
        return MSXFundingAmountSign.none;
    }
  }

  /// 推导单条流水记录的展示正负号，确保各业务 Tab 非零金额均带 `+` 或 `-`：
  /// 1. 优先采用服务端 `side`（`ADD` -> `+`，`SUB` -> `-`）；
  /// 2. 历史脏数据缺失 `side` 时，依次按原始金额自带符号、双边划转的资金账户进出、账单指令 `type` 及业务分类兜底。
  static MSXFundingAmountSign amountSignOfRecord(MSXNewFundingRecord record) {
    final bySide = amountSignOfSide(record.side);
    if (bySide != MSXFundingAmountSign.none) {
      return bySide;
    }
    final rawAmount = record.amount?.trim() ?? '';
    if (rawAmount.startsWith('-')) {
      return MSXFundingAmountSign.minus;
    }
    if (rawAmount.startsWith('+')) {
      return MSXFundingAmountSign.plus;
    }
    final from = record.bizType?.trim().toUpperCase() ?? '';
    final to = record.toBizType?.trim().toUpperCase() ?? '';
    if (from.isNotEmpty && to.isNotEmpty) {
      if (to == 'FUND' && from != 'FUND') {
        return MSXFundingAmountSign.plus;
      }
      if (from == 'FUND' && to != 'FUND') {
        return MSXFundingAmountSign.minus;
      }
    }
    final billType = record.type?.trim().toUpperCase() ?? '';
    if (billType == 'TRANSFER_IN' ||
        billType == 'DEPOSIT' ||
        billType.endsWith('_ADD') ||
        billType.endsWith('_REFUND')) {
      return MSXFundingAmountSign.plus;
    }
    if (billType == 'TRANSFER_OUT' ||
        billType == 'WITHDRAW' ||
        billType.endsWith('_SUB')) {
      return MSXFundingAmountSign.minus;
    }
    switch (categoryOf(record)) {
      case MSXNewFundingRecordCategory.chainWithdraw:
      case MSXNewFundingRecordCategory.internalTransferOut:
      case MSXNewFundingRecordCategory.xcardRechargeCard:
      case MSXNewFundingRecordCategory.xcardGlobalRemittance:
      case MSXNewFundingRecordCategory.ipoSubscribe:
        return MSXFundingAmountSign.minus;
      default:
        return MSXFundingAmountSign.plus;
    }
  }

  /// 状态枚举解析：支持 INIT / SUCCESS / FAILURE。
  static MSXNewFundingRecordStateKind stateKindOf(String? state) {
    switch (state?.trim().toUpperCase()) {
      case 'INIT':
        return MSXNewFundingRecordStateKind.pending;
      case 'SUCCESS':
        return MSXNewFundingRecordStateKind.success;
      case 'FAILURE':
        return MSXNewFundingRecordStateKind.failure;
      default:
        return MSXNewFundingRecordStateKind.unknown;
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

  /// 按接口文档业务场景表与历史数据兼容规则识别单条流水的业务分类。
  /// 优先级：划转指令 > 空投账单类型 > bizScene 精确子业务与域 > 无 bizScene 的历史充提 > 其他。
  static MSXNewFundingRecordCategory categoryOf(MSXNewFundingRecord record) {
    final billType = record.type?.trim().toUpperCase();
    if (billType == 'TRANSFER_OUT' || billType == 'TRANSFER_IN') {
      return MSXNewFundingRecordCategory.transfer;
    }
    if (billType == 'AIR_DROP_ADD' || billType == 'AIR_DROP_SUB') {
      return MSXNewFundingRecordCategory.airdrop;
    }
    final scene = record.bizScene?.trim().toUpperCase();
    final sideKind = sideKindOf(record.side);

    if (scene == null || scene.isEmpty) {
      if (billType == 'DEPOSIT') {
        return MSXNewFundingRecordCategory.chainDeposit;
      }
      if (billType == 'WITHDRAW') {
        return MSXNewFundingRecordCategory.chainWithdraw;
      }
      return MSXNewFundingRecordCategory.other;
    }

    switch (scene) {
      case 'CHAIN_DEPOSIT':
        return MSXNewFundingRecordCategory.chainDeposit;
      case 'CHAIN_WITHDRAW':
        return MSXNewFundingRecordCategory.chainWithdraw;
      case 'INTERNAL_TRANSFER':
        if (sideKind == MSXNewFundingRecordSideKind.income ||
            (sideKind == MSXNewFundingRecordSideKind.unknown &&
                billType == 'DEPOSIT')) {
          return MSXNewFundingRecordCategory.internalTransferIn;
        }
        if (sideKind == MSXNewFundingRecordSideKind.expense ||
            (sideKind == MSXNewFundingRecordSideKind.unknown &&
                billType == 'WITHDRAW')) {
          return MSXNewFundingRecordCategory.internalTransferOut;
        }
        return MSXNewFundingRecordCategory.internalTransfer;
      case 'XCARD.RECHARGE_CARD':
        return MSXNewFundingRecordCategory.xcardRechargeCard;
      case 'XCARD.CARD_WITHDRAW':
        return MSXNewFundingRecordCategory.xcardWithdraw;
      case 'XCARD.GLOBAL_REMITTANCE':
      case 'GLOBAL_REMITTANCE':
        return MSXNewFundingRecordCategory.xcardGlobalRemittance;
      case 'XCARD.MANUAL_RECHARGE':
        return MSXNewFundingRecordCategory.xcardManualRecharge;
      case 'XCARD.FIRST_RECHARGE':
        return MSXNewFundingRecordCategory.xcardFirstRecharge;
      case 'XCARD.CASHBACK':
        return MSXNewFundingRecordCategory.xcardCashback;
      case 'XCARD.SUPREME_GIFT':
        return MSXNewFundingRecordCategory.xcardSupremeGift;
      case 'XCARD':
        if (billType == 'FUND_STD_SUB' ||
            (billType == null &&
                sideKind == MSXNewFundingRecordSideKind.expense)) {
          return MSXNewFundingRecordCategory.xcardRechargeCard;
        }
        if (billType == 'FUND_STD_ADD' ||
            (billType == null &&
                sideKind == MSXNewFundingRecordSideKind.income)) {
          return MSXNewFundingRecordCategory.xcardWithdraw;
        }
        return MSXNewFundingRecordCategory.xcardOther;
      case 'IPO.SUBSCRIBE':
        return MSXNewFundingRecordCategory.ipoSubscribe;
      case 'IPO.REDEEM':
        return MSXNewFundingRecordCategory.ipoRedeem;
      case 'IPO.REFUND':
        return MSXNewFundingRecordCategory.ipoRefund;
      case 'IPO':
        switch (billType) {
          case 'FUND_STD_SUB':
            return MSXNewFundingRecordCategory.ipoSubscribe;
          case 'FUND_STD_ADD':
            return MSXNewFundingRecordCategory.ipoRedeem;
          case 'FUND_STD_REFUND':
            return MSXNewFundingRecordCategory.ipoRefund;
          default:
            return MSXNewFundingRecordCategory.ipoOther;
        }
      case 'WELFARE':
      case 'WELFARE.BLIND_BOX':
      case 'ACTIVITY_REWAED':
      case 'ACTIVITY_REWARD':
        return MSXNewFundingRecordCategory.activityReward;
      case 'REBATE':
        return MSXNewFundingRecordCategory.rebate;
      default:
        if (scene.startsWith('XCARD.')) {
          return MSXNewFundingRecordCategory.xcardOther;
        }
        if (scene.startsWith('IPO.')) {
          return MSXNewFundingRecordCategory.ipoOther;
        }
        if (scene.startsWith('WELFARE.')) {
          return MSXNewFundingRecordCategory.activityReward;
        }
        if (scene.startsWith('REBATE.')) {
          return MSXNewFundingRecordCategory.rebate;
        }
        return MSXNewFundingRecordCategory.other;
    }
  }

  /// 后端 remark 可能已携带的业务前缀，提取副文案时剥离同义重复词，避免主副文案重复。
  static const _categoryDuplicateRemarks =
      <MSXNewFundingRecordCategory, List<String>>{
    MSXNewFundingRecordCategory.internalTransferIn: ['内部转账', '内部转账-转入'],
    MSXNewFundingRecordCategory.internalTransferOut: ['内部转账', '内部转账-转出'],
    MSXNewFundingRecordCategory.internalTransfer: ['内部转账'],
    MSXNewFundingRecordCategory.xcardRechargeCard: ['充卡', '充值到卡', 'Xcard-充卡'],
    MSXNewFundingRecordCategory.xcardWithdraw: ['卡提现', 'Xcard-卡提现'],
    MSXNewFundingRecordCategory.xcardGlobalRemittance: ['全球速汇', 'Xcard-全球速汇'],
    MSXNewFundingRecordCategory.xcardManualRecharge: [
      '手动充值',
      'Xcard-手动充值',
      '后台充值',
      'Xcard-后台充值',
    ],
    MSXNewFundingRecordCategory.xcardFirstRecharge: [
      '首充',
      'Xcard-首充',
      '充卡',
      '充值到卡',
      'Xcard-充卡',
    ],
    MSXNewFundingRecordCategory.xcardCashback: ['刷卡返现', 'Xcard-刷卡返现'],
    MSXNewFundingRecordCategory.xcardSupremeGift: ['至尊卡奖励', 'Xcard-至尊卡奖励'],
    MSXNewFundingRecordCategory.ipoSubscribe: ['IPO申购', 'IPO认购', '认购', '申购'],
    MSXNewFundingRecordCategory.ipoRedeem: ['IPO赎回', '赎回'],
    MSXNewFundingRecordCategory.ipoRefund: ['IPO退款', '退款'],
    MSXNewFundingRecordCategory.rebate: ['返佣', '邀请返佣'],
    MSXNewFundingRecordCategory.airdrop: ['空投'],
  };

  /// 生成新版双行卡片的右下角副文案：
  /// - 划转展示「转出账户 > 转入账户」；
  /// - 链上充提展示状态文案；
  /// - 活动奖励固定展示「盲盒」，不再从接口 remark 解析；
  /// - Xcard 后台充值固定展示「系统调账」，充卡/首充/卡提现拼接「尾号+remark」，全球速汇拼接「转账给+remark」，刷卡返现拼接「尾号+remark-消费返现」；
  /// - 返佣按「返佣-编号」展示（避免重复前缀）；
  /// - 其余业务优先展示有效 remark，为空时回退状态文案或 `--`。
  static String subtitleOf(
    MSXNewFundingRecord record, {
    required String titleText,
    required String rebatePrefix,
    required String Function(MSXNewFundingAccountKind kind) accountName,
    required String Function(MSXNewFundingSubBizKind kind) subBizName,
    required String Function(MSXNewFundingRecordStateKind kind) stateLabel,
    String xcardSystemAdjustmentText = '系统调账',
    String xcardTailPrefix = '尾号',
    String xcardTransferToPrefix = '转账给',
    String xcardCashbackSuffix = '消费返现',
  }) {
    final category = categoryOf(record);
    final stateKind = stateKindOf(record.state);
    final fallbackState = stateKind == MSXNewFundingRecordStateKind.unknown
        ? missing
        : stateLabel(stateKind);

    switch (category) {
      case MSXNewFundingRecordCategory.transfer:
        final from = accountKindOf(record.bizType);
        final to = accountKindOf(record.toBizType);
        if (from != null && to != null) {
          return '${accountName(from)} > ${accountName(to)}';
        }
        final rawRemark = record.remark?.trim() ?? '';
        return rawRemark.isNotEmpty ? rawRemark : fallbackState;
      case MSXNewFundingRecordCategory.chainDeposit:
      case MSXNewFundingRecordCategory.chainWithdraw:
        return fallbackState;
      case MSXNewFundingRecordCategory.activityReward:
        // 活动奖励右下角备注文案固定展示「盲盒」（11 语种本地化），不再从接口 remark 获取。
        return subBizName(MSXNewFundingSubBizKind.blindBox);
      case MSXNewFundingRecordCategory.xcardManualRecharge:
        // Xcard 后台充值右下角备注文案固定展示「系统调账」（11 语种本地化），不再从接口 remark 获取。
        return xcardSystemAdjustmentText;
      case MSXNewFundingRecordCategory.xcardRechargeCard:
      case MSXNewFundingRecordCategory.xcardFirstRecharge:
      case MSXNewFundingRecordCategory.xcardWithdraw:
        final cleaned = _cleanCategoryRemark(
          remark: record.remark,
          titleText: titleText,
          duplicates: _categoryDuplicateRemarks[category] ?? const [],
        );
        if (cleaned.isEmpty) {
          return fallbackState;
        }
        return _formatXcardTailRemark(
          remark: cleaned,
          tailPrefix: xcardTailPrefix,
        );
      case MSXNewFundingRecordCategory.xcardGlobalRemittance:
        final cleaned = _cleanCategoryRemark(
          remark: record.remark,
          titleText: titleText,
          duplicates: _categoryDuplicateRemarks[category] ?? const [],
        );
        if (cleaned.isEmpty) {
          return fallbackState;
        }
        return _formatXcardTransferToRemark(
          remark: cleaned,
          transferToPrefix: xcardTransferToPrefix,
        );
      case MSXNewFundingRecordCategory.xcardCashback:
        final cleaned = _cleanCategoryRemark(
          remark: record.remark,
          titleText: titleText,
          duplicates: _categoryDuplicateRemarks[category] ?? const [],
        );
        if (cleaned.isEmpty) {
          return fallbackState;
        }
        return _formatXcardCashbackRemark(
          remark: cleaned,
          tailPrefix: xcardTailPrefix,
          cashbackSuffix: xcardCashbackSuffix,
        );
      case MSXNewFundingRecordCategory.rebate:
        final cleaned = _cleanCategoryRemark(
          remark: record.remark,
          titleText: titleText,
          duplicates: _categoryDuplicateRemarks[category] ?? const [],
        );
        if (cleaned.isEmpty) {
          return fallbackState;
        }
        return prefixedRemark(
          prefix: rebatePrefix,
          remark: cleaned,
          backendPrefixes: const ['返佣'],
        );
      default:
        final cleaned = _cleanCategoryRemark(
          remark: record.remark,
          titleText: titleText,
          duplicates: _categoryDuplicateRemarks[category] ?? const [],
        );
        return cleaned.isNotEmpty ? cleaned : fallbackState;
    }
  }

  /// 拼接「尾号+remark」；若接口 remark 已带「尾号」或当前语言前缀，先剥离再拼接避免重复。
  static String _formatXcardTailRemark({
    required String remark,
    required String tailPrefix,
  }) {
    final core = _stripKnownLeadingPrefixes(
      remark,
      [tailPrefix, '尾号', '尾號'],
    );
    return core.isEmpty ? remark : '$tailPrefix$core';
  }

  /// 拼接「转账给+remark」；若接口 remark 已带「转账给」或当前语言前缀，先剥离再拼接避免重复。
  static String _formatXcardTransferToRemark({
    required String remark,
    required String transferToPrefix,
  }) {
    final core = _stripKnownLeadingPrefixes(
      remark,
      [transferToPrefix, '转账给', '轉帳給'],
    );
    return core.isEmpty ? remark : '$transferToPrefix$core';
  }

  /// 拼接「尾号+remark-消费返现」；同时去重可能已携带的前缀或后缀。
  static String _formatXcardCashbackRemark({
    required String remark,
    required String tailPrefix,
    required String cashbackSuffix,
  }) {
    var core = _stripKnownLeadingPrefixes(
      remark,
      [tailPrefix, '尾号', '尾號'],
    );
    for (final suffix in [cashbackSuffix, '消费返现', '消費返現']) {
      final trimmedSuffix = suffix.trim();
      if (trimmedSuffix.isEmpty) {
        continue;
      }
      final hyphenSuffix = '-$trimmedSuffix';
      if (core.toLowerCase().endsWith(hyphenSuffix.toLowerCase())) {
        core = core.substring(0, core.length - hyphenSuffix.length).trim();
        break;
      }
    }
    final normalizedCore = core.isEmpty ? remark : core;
    return '$tailPrefix$normalizedCore-$cashbackSuffix';
  }

  static String _stripKnownLeadingPrefixes(
    String text,
    List<String> prefixes,
  ) {
    final trimmed = text.trim();
    final lower = trimmed.toLowerCase();
    for (final rawPrefix in prefixes) {
      final prefix = rawPrefix.trim();
      if (prefix.isEmpty) {
        continue;
      }
      final lowerPrefix = prefix.toLowerCase();
      if (lower.startsWith(lowerPrefix)) {
        return trimmed.substring(prefix.length).trim();
      }
    }
    return trimmed;
  }

  static String _cleanCategoryRemark({
    required String? remark,
    required String titleText,
    required List<String> duplicates,
  }) {
    final text = remark?.trim() ?? '';
    if (text.isEmpty) {
      return '';
    }
    final lower = text.toLowerCase();
    if (lower == titleText.trim().toLowerCase()) {
      return '';
    }
    for (final dup in duplicates) {
      if (lower == dup.toLowerCase()) {
        return '';
      }
    }
    return text;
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
      // ACTIVITY_REWAED 是业务方确认的写法，同时兼容正确拼写与新文档 WELFARE。
      case 'ACTIVITY_REWAED':
      case 'ACTIVITY_REWARD':
      case 'WELFARE':
      case 'WELFARE.BLIND_BOX':
        return MSXNewFundingRecordRemarkKind.activityReward;
      case 'INTERNAL_TRANSFER':
        return MSXNewFundingRecordRemarkKind.internalTransfer;
      case 'CHAIN_DEPOSIT':
        return MSXNewFundingRecordRemarkKind.chainDeposit;
      case 'CHAIN_WITHDRAW':
        return MSXNewFundingRecordRemarkKind.chainWithdraw;
      case 'GLOBAL_REMITTANCE':
      case 'XCARD.GLOBAL_REMITTANCE':
        return MSXNewFundingRecordRemarkKind.globalRemittance;
      case 'REBATE':
        return MSXNewFundingRecordRemarkKind.rebate;
      case 'XCARD.CARD_WITHDRAW':
        return MSXNewFundingRecordRemarkKind.cardWithdraw;
      case 'XCARD.RECHARGE_CARD':
        return MSXNewFundingRecordRemarkKind.cardTopUp;
      case 'XCARD':
        switch (billType) {
          case 'FUND_STD_ADD':
            return MSXNewFundingRecordRemarkKind.cardWithdraw;
          case 'FUND_STD_SUB':
            return MSXNewFundingRecordRemarkKind.cardTopUp;
        }
        return MSXNewFundingRecordRemarkKind.other;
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

  /// 生成备注列文案（兼容旧版与既有测试）。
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

  /// 「前缀-remark」。remark 为空，或与前缀相同时只显示前缀；已携带同前缀时不重复拼接。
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
    final trimmedPrefix = prefix.trim();
    final lowerPrefix = trimmedPrefix.toLowerCase();
    if (lower == lowerPrefix ||
        backendPrefixes.any((item) => lower == item.toLowerCase())) {
      return prefix;
    }
    if (lower.startsWith('$lowerPrefix-')) {
      return '$trimmedPrefix-${text.substring(trimmedPrefix.length + 1).trim()}';
    }
    for (final backendPrefix in backendPrefixes) {
      final bpLower = backendPrefix.toLowerCase();
      if (lower.startsWith('$bpLower-')) {
        final rest = text.substring(backendPrefix.length + 1).trim();
        return rest.isEmpty ? prefix : '$trimmedPrefix-$rest';
      }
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

  /// 精确格式化带收支符号的金额文案（如 `+199.90000000 USDT`）。
  /// 全程基于原始十进制字符串与 `Decimal` 零值校验，严禁使用浮点转换，保留后端原始小数位精度。
  static String signedAmountText({
    required String? amount,
    required String? currency,
    required MSXFundingAmountSign sign,
  }) {
    final raw = amount?.trim() ?? '';
    if (raw.isEmpty) {
      return missing;
    }
    final unsigned = raw.replaceFirst(RegExp(r'^[+-]\s*'), '');
    if (unsigned.isEmpty) {
      return missing;
    }
    final parsed = Decimal.tryParse(unsigned);
    if (parsed == null) {
      return missing;
    }
    final prefix = parsed == Decimal.zero ? '' : _signPrefix(sign);
    final currencyText = currency?.trim() ?? '';
    if (currencyText.isEmpty) {
      return '$prefix$unsigned';
    }
    return '$prefix$unsigned ${currencyText.toUpperCase()}';
  }

  static String _signPrefix(MSXFundingAmountSign sign) {
    switch (sign) {
      case MSXFundingAmountSign.plus:
        return '+';
      case MSXFundingAmountSign.minus:
        return '-';
      case MSXFundingAmountSign.none:
        return '';
    }
  }

  static String timeText(int? timestamp) {
    if (timestamp == null || timestamp <= 0) {
      return missing;
    }
    return DateFormat('yyyy-MM-dd HH:mm:ss')
        .format(DateTime.fromMillisecondsSinceEpoch(timestamp));
  }
}
