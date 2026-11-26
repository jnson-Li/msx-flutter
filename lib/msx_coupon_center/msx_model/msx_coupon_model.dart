/// 【RN 卡券中心】数据模型（对应 RN 项目 src/views/card-center 的卡券数据类型）。
/// 与原生「我的卡券」页（本目录 MSXCouponCenterMainPage 系列）为两套独立实现，请勿混淆。
library;

// ──────────────────────────────────────────────
// 枚举：卡券类型（接口字段名 cardType，Dart 侧命名为 couponType）
// ──────────────────────────────────────────────
enum MSXCouponType {
  all(0),
  spotFee(1),
  contractFee(2),
  contractTrial(3);

  final int value;
  const MSXCouponType(this.value);

  static MSXCouponType fromInt(dynamic v) {
    final n = v is int ? v : int.tryParse(v?.toString() ?? '') ?? 0;
    return MSXCouponType.values
        .firstWhere((e) => e.value == n, orElse: () => MSXCouponType.all);
  }
}

// ──────────────────────────────────────────────
// 枚举：卡券状态（status 字段）
// ──────────────────────────────────────────────
enum MSXCouponStatus {
  all(0),
  pending(1),
  toActivate(2),
  usable(3),
  expired(4),
  distributeFailed(6);

  final int value;
  const MSXCouponStatus(this.value);

  static MSXCouponStatus fromInt(dynamic v) {
    final n = v is int ? v : int.tryParse(v?.toString() ?? '') ?? 0;
    return MSXCouponStatus.values
        .firstWhere((e) => e.value == n, orElse: () => MSXCouponStatus.expired);
  }
}

// ──────────────────────────────────────────────
// 枚举：来源类型（sourceType 字段）
// ──────────────────────────────────────────────
enum MSXCouponSourceType {
  activity(3),
  airdrop(4);

  final int value;
  const MSXCouponSourceType(this.value);
}

// ──────────────────────────────────────────────
// 多语言内容条目
// ──────────────────────────────────────────────
class MSXCouponLocalizedEntry {
  final String langKey;
  final String content;

  const MSXCouponLocalizedEntry({required this.langKey, required this.content});

  factory MSXCouponLocalizedEntry.fromJson(Map<String, dynamic> json) {
    return MSXCouponLocalizedEntry(
      langKey: json['langKey']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
    );
  }
}

// ──────────────────────────────────────────────
// 卡券列表单条数据
// ──────────────────────────────────────────────
class MSXCouponModel {
  /// 记录页唯一 ID（部分接口使用 recordId，部分接口使用 id）。
  final String? recordId;

  /// 兼容历史记录接口返回的 id 字段。
  final String? id;

  /// 奖励唯一 ID
  final String? rewardId;

  /// 卡券类型（int）
  final MSXCouponType couponType;

  /// 卡券状态
  final MSXCouponStatus status;

  /// 面值
  final num? faceValue;

  /// 货币单位（USDT 等）
  final String? rewardUnit;

  /// 来源类型（int）
  final int? sourceType;

  /// 来源名称（兜底文案）
  final String? sourceName;

  /// 过期时间戳（ms 或 s）
  final num? expireAt;

  /// 激活时间戳
  final num? activatedAt;

  /// 获得时间戳（记录页用）
  final num? acquiredAt;

  /// 试用资金类型（1=U本位, 2=代理）
  final int? trialFundType;

  /// 亏损抵扣比例（小数）
  final num? lossDeductRatio;

  /// 多语言标题
  final List<MSXCouponLocalizedEntry> displayTitleLangs;

  /// 多语言详情
  final List<MSXCouponLocalizedEntry> displayDetailLangs;

  /// 详情文本（兜底）
  final String? displayDetail;

  /// 适用场景文本
  final String? applicableScenarios;

  const MSXCouponModel({
    this.recordId,
    this.id,
    this.rewardId,
    this.couponType = MSXCouponType.all,
    this.status = MSXCouponStatus.expired,
    this.faceValue,
    this.rewardUnit,
    this.sourceType,
    this.sourceName,
    this.expireAt,
    this.activatedAt,
    this.acquiredAt,
    this.trialFundType,
    this.lossDeductRatio,
    this.displayTitleLangs = const [],
    this.displayDetailLangs = const [],
    this.displayDetail,
    this.applicableScenarios,
  });

  factory MSXCouponModel.fromJson(Map<String, dynamic> json) {
    List<MSXCouponLocalizedEntry> _parseLocalized(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(MSXCouponLocalizedEntry.fromJson)
          .toList();
    }

    return MSXCouponModel(
      recordId: json['recordId']?.toString(),
      id: json['id']?.toString(),
      rewardId: json['rewardId']?.toString(),
      couponType: MSXCouponType.fromInt(json['cardType']),
      status: MSXCouponStatus.fromInt(json['status']),
      faceValue: _toNum(json['faceValue']),
      rewardUnit: json['rewardUnit']?.toString(),
      sourceType: json['sourceType'] is int
          ? json['sourceType'] as int
          : int.tryParse(json['sourceType']?.toString() ?? ''),
      sourceName: json['sourceName']?.toString(),
      expireAt: _toNum(json['expireAt']),
      activatedAt: _toNum(json['activatedAt']),
      acquiredAt: _toNum(json['acquiredAt']),
      trialFundType: json['trialFundType'] is int
          ? json['trialFundType'] as int
          : int.tryParse(json['trialFundType']?.toString() ?? ''),
      lossDeductRatio: _toNum(json['lossDeductRatio']),
      displayTitleLangs: _parseLocalized(json['displayTitleLangs']),
      displayDetailLangs: _parseLocalized(json['displayDetailLangs']),
      displayDetail: json['displayDetail']?.toString(),
      applicableScenarios: json['applicableScenarios']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'recordId': recordId,
        'id': id,
        'rewardId': rewardId,
        'cardType': couponType.value,
        'status': status.value,
        'faceValue': faceValue,
        'rewardUnit': rewardUnit,
        'sourceType': sourceType,
        'sourceName': sourceName,
        'expireAt': expireAt,
        'activatedAt': activatedAt,
        'acquiredAt': acquiredAt,
        'trialFundType': trialFundType,
        'lossDeductRatio': lossDeductRatio,
        'applicableScenarios': applicableScenarios,
      };

  static num? _toNum(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '');
  }
}

// ──────────────────────────────────────────────
// 卡券列表分页结果
// ──────────────────────────────────────────────
class MSXCouponPageResult {
  final List<MSXCouponModel> list;
  final bool hasMore;
  final int total;

  const MSXCouponPageResult({
    this.list = const [],
    this.hasMore = false,
    this.total = 0,
  });

  factory MSXCouponPageResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final rawList = data is Map ? data['list'] : (data is List ? data : null);
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(MSXCouponModel.fromJson)
            .toList()
        : <MSXCouponModel>[];

    final total =
        data is Map ? int.tryParse(data['total']?.toString() ?? '') ?? 0 : 0;
    final pageSize = data is Map
        ? int.tryParse(data['pageSize']?.toString() ?? '') ?? 10
        : 10;
    final serverHasMore =
        data is Map && data['hasMore'] is bool ? data['hasMore'] as bool : null;
    return MSXCouponPageResult(
      list: items,
      hasMore: serverHasMore ?? items.length >= pageSize,
      total: total,
    );
  }
}
