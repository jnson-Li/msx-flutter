import 'package:decimal/decimal.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';

/// 直客类型，对应接口 role。
enum MSXDirectClientRole { director, channel, selfCommission, other }

/// 现货 / 合约的成交与佣金拆分，直属直客和合伙人直客共用。金额为 USDT 原始十进制字符串。
class MSXMarketBreakdown {
  const MSXMarketBreakdown({
    this.spotVolume = '0',
    this.futuresVolume = '0',
    this.spotCommission = '0',
    this.futuresCommission = '0',
  });

  final String spotVolume;
  final String futuresVolume;
  final String spotCommission;
  final String futuresCommission;
}

/// 直属直客的一行。金额为 USDT 原始十进制字符串，比例为小数原始字符串（0.45 表示 45%）。
class MSXDirectClientRow {
  const MSXDirectClientRow({
    required this.uid,
    required this.myCommission,
    required this.inviteeSelfRebate,
    required this.volume,
    required this.fee,
    required this.registeredAt,
    this.role = MSXDirectClientRole.director,
    this.inviteCode = '',
    this.depositAmount = '0',
    this.withdrawAmount = '0',
    this.firstFuturesTradeAt,
    this.firstSpotTradeAt,
    this.futuresRate = '',
    this.spotRate = '',
    this.invitedFuturesRate = '',
    this.invitedSpotRate = '',
    this.breakdown = const MSXMarketBreakdown(),
    this.remark = '',
  });

  final String uid;
  final String myCommission;
  final String inviteeSelfRebate;
  final String volume;
  final String fee;
  final DateTime registeredAt;
  final MSXDirectClientRole role;

  /// 来源邀请码
  final String inviteCode;
  final String depositAmount;
  final String withdrawAmount;
  final DateTime? firstFuturesTradeAt;
  final DateTime? firstSpotTradeAt;

  /// 我（代理）的合约 / 现货返佣比例
  final String futuresRate;
  final String spotRate;

  /// 直客的合约 / 现货返佣比例
  final String invitedFuturesRate;
  final String invitedSpotRate;
  final MSXMarketBreakdown breakdown;
  final String remark;

  /// 只有直客可以升级为合伙人，与 Web 一致
  bool get canUpgrade => role == MSXDirectClientRole.director;
}

/// 下级合伙人的一行。
class MSXPartnerRow {
  const MSXPartnerRow({
    required this.uid,
    required this.name,
    required this.level,
    required this.myCommission,
    required this.clientCount,
    required this.joinedAt,
    this.teamSpotVolume = '0',
    this.teamFuturesVolume = '0',
    this.fatherName = '',
    this.country = '',
    this.kycLevel,
    this.invitedFuturesRate = '',
    this.invitedSpotRate = '',
    this.depositCount = '0',
    this.depositAmount = '0',
    this.withdrawAmount = '0',
    this.directSpotVolume = '0',
    this.directFuturesVolume = '0',
    this.subPartnerCount = '0',
    this.subPartnerClientCount = '0',
    this.remark = '',
  });

  final String uid;
  final String name;

  /// 代理级别，从 1 开始
  final int level;
  final String myCommission;
  final String clientCount;
  final DateTime joinedAt;
  final String teamSpotVolume;
  final String teamFuturesVolume;

  /// 上级合伙人名称
  final String fatherName;
  final String country;

  /// KYC 等级：0 未认证、1 初级、2 高级、3 企业；缺失为空
  final int? kycLevel;

  /// 该合伙人的合约 / 现货返佣比例（小数原始字符串）
  final String invitedFuturesRate;
  final String invitedSpotRate;
  final String depositCount;
  final String depositAmount;
  final String withdrawAmount;
  final String directSpotVolume;
  final String directFuturesVolume;

  /// 查看详情用：下级合伙人数、下级合伙人直客数
  final String subPartnerCount;
  final String subPartnerClientCount;
  final String remark;

  /// 只能修改自己直属（一级）合伙人的比例，与 Web 一致
  bool get canEdit => level == 1;
}

/// 「所属合伙人」下拉选项。
class MSXPartnerOption {
  const MSXPartnerOption({required this.uid, required this.name});

  final String uid;
  final String name;
}

/// 合伙人名下直客的一行。
class MSXPartnerClientRow {
  const MSXPartnerClientRow({
    required this.uid,
    required this.myCommission,
    required this.partnerName,
    required this.partnerUid,
    required this.volume,
    required this.registeredAt,
    this.depositAmount = '0',
    this.fee = '0',
    this.firstFuturesTradeAt,
    this.firstSpotTradeAt,
    this.breakdown = const MSXMarketBreakdown(),
  });

  final String uid;
  final String myCommission;
  final String partnerName;
  final String partnerUid;
  final String volume;
  final DateTime registeredAt;
  final String depositAmount;
  final String fee;
  final DateTime? firstFuturesTradeAt;
  final DateTime? firstSpotTradeAt;
  final MSXMarketBreakdown breakdown;
}

/// 邀请码或短链接的推广表现。
class MSXPromotionPerformanceRow {
  const MSXPromotionPerformanceRow({
    required this.title,
    required this.estimatedCommission,
    required this.myCommission,
    required this.registerCount,
    required this.traderCount,
    this.subtitle = '',
    this.clickCount = '0',
    this.inviteeCommission = '0',
    this.time,
    this.remark = '',
  });

  /// 邀请码，或短链接名称
  final String title;

  /// 短链接地址；邀请码为空
  final String subtitle;
  final String estimatedCommission;
  final String myCommission;
  final String registerCount;

  /// 入金人数（Web 端 depositUserNum）
  final String traderCount;
  final String clickCount;

  /// 受邀人佣金
  final String inviteeCommission;

  /// 邀请码为创建时间，短链接为更新时间
  final DateTime? time;

  /// 短链接备注
  final String remark;
}

/// 下级用户资产汇总（USDT）。
class MSXUserBalance {
  const MSXUserBalance({
    required this.total,
    required this.spot,
    required this.futures,
  });

  final String total;
  final String spot;

  /// U 本位与币本位合约合计
  final String futures;
}

/// 分配给下级的返佣比例上限（小数原始字符串，0.45 表示 45%）。
///
/// [spot] / [futures] 为当前用户可分配的上限；[platformSpot] / [platformFutures]
/// 为平台全局上限，超过时提示暂不支持，与 Web 一致。
class MSXCommissionLimit {
  const MSXCommissionLimit({
    required this.spot,
    required this.futures,
    required this.platformSpot,
    required this.platformFutures,
  });

  final String spot;
  final String futures;
  final String platformSpot;
  final String platformFutures;
}

/// 返佣比例输入的校验结果。
enum MSXRateError { required, invalid, belowMin, aboveMax, unsupported }

/// 返佣比例输入规则，与 Web 升级 / 修改合伙人一致：输入为百分数，
/// 不能小于下限（升级为 0，修改为当前比例）、不能大于可分配上限，超过平台上限提示暂不支持。
class MSXPartnerRateRules {
  MSXPartnerRateRules._();

  static final RegExp _pattern = RegExp(r'^\d+(\.\d{1,2})?$');
  static final Decimal _hundred = Decimal.fromInt(100);

  /// 小数比例转为百分数，例如 0.455 → 45.5；非法输入按 0 处理。
  static Decimal percentOf(String rate) =>
      (Decimal.tryParse(rate.trim()) ?? Decimal.zero) * _hundred;

  /// 百分数转为接口的小数比例，例如 30 → 0.3。
  static Decimal rateOf(String percent) =>
      (Decimal.parse(percent.trim()) / _hundred).toDecimal();

  static MSXRateError? validate(
    String input, {
    required String maxRate,
    String minRate = '0',
    required String platformRate,
  }) {
    final text = input.trim();
    if (text.isEmpty) {
      return MSXRateError.required;
    }
    if (!_pattern.hasMatch(text)) {
      return MSXRateError.invalid;
    }
    final percent = Decimal.parse(text);
    if (percent < percentOf(minRate)) {
      return MSXRateError.belowMin;
    }
    if (percent > percentOf(maxRate)) {
      return MSXRateError.aboveMax;
    }
    final platform = Decimal.tryParse(platformRate.trim());
    if (platform != null && percent > platform * _hundred) {
      return MSXRateError.unsupported;
    }
    return null;
  }
}

/// 升级为合伙人 / 修改合伙人的表单内容；比例为百分数字符串（30 表示 30%）。
class MSXPartnerRateDraft {
  const MSXPartnerRateDraft({
    required this.uid,
    required this.name,
    required this.spotPercent,
    required this.futuresPercent,
    this.remark = '',
  });

  final String uid;
  final String name;
  final String spotPercent;
  final String futuresPercent;
  final String remark;
}

/// 合伙人筛选：时间、合伙人名称、UID、代理级别（为空表示全部）。
///
/// 筛选条上的关键词会同时匹配名称和 UID，存放在 [keyword]。
class MSXPartnerFilter {
  const MSXPartnerFilter({
    this.range = const MSXConsoleDateRange.all(),
    this.keyword = '',
    this.name = '',
    this.uid = '',
    this.level,
  });

  final MSXConsoleDateRange range;
  final String keyword;
  final String name;
  final String uid;
  final int? level;

  MSXPartnerFilter copyWith({
    MSXConsoleDateRange? range,
    String? keyword,
    String? name,
    String? uid,
    int? Function()? level,
  }) {
    return MSXPartnerFilter(
      range: range ?? this.range,
      keyword: keyword ?? this.keyword,
      name: name ?? this.name,
      uid: uid ?? this.uid,
      level: level == null ? this.level : level(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXPartnerFilter &&
      other.range == range &&
      other.keyword == keyword &&
      other.name == name &&
      other.uid == uid &&
      other.level == level;

  @override
  int get hashCode => Object.hash(range, keyword, name, uid, level);
}

/// 合伙人直客筛选：时间、直客 UID 关键词、所属合伙人（为空表示全部）。
class MSXPartnerClientFilter {
  const MSXPartnerClientFilter({
    this.range = const MSXConsoleDateRange.all(),
    this.keyword = '',
    this.partnerUid,
  });

  final MSXConsoleDateRange range;
  final String keyword;
  final String? partnerUid;

  MSXPartnerClientFilter copyWith({
    MSXConsoleDateRange? range,
    String? keyword,
    String? Function()? partnerUid,
  }) {
    return MSXPartnerClientFilter(
      range: range ?? this.range,
      keyword: keyword ?? this.keyword,
      partnerUid: partnerUid == null ? this.partnerUid : partnerUid(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXPartnerClientFilter &&
      other.range == range &&
      other.keyword == keyword &&
      other.partnerUid == partnerUid;

  @override
  int get hashCode => Object.hash(range, keyword, partnerUid);
}

/// 可选的代理级别，与 Web agentLevel 一致为 1~17 级
final List<int> msxConsoleAgentLevels =
    List.unmodifiable(List.generate(17, (i) => i + 1));

/// 代理级别筛选项文案，与 Web console.partnerLevelN 一致，例如「一级合伙人」；超出范围时为 Lv.N
String msxConsoleAgentLevelLabel(Lt l10n, int level) {
  switch (level) {
    case 1:
      return l10n.partner_console_agent_level_1;
    case 2:
      return l10n.partner_console_agent_level_2;
    case 3:
      return l10n.partner_console_agent_level_3;
    case 4:
      return l10n.partner_console_agent_level_4;
    case 5:
      return l10n.partner_console_agent_level_5;
    case 6:
      return l10n.partner_console_agent_level_6;
    case 7:
      return l10n.partner_console_agent_level_7;
    case 8:
      return l10n.partner_console_agent_level_8;
    case 9:
      return l10n.partner_console_agent_level_9;
    case 10:
      return l10n.partner_console_agent_level_10;
    case 11:
      return l10n.partner_console_agent_level_11;
    case 12:
      return l10n.partner_console_agent_level_12;
    case 13:
      return l10n.partner_console_agent_level_13;
    case 14:
      return l10n.partner_console_agent_level_14;
    case 15:
      return l10n.partner_console_agent_level_15;
    case 16:
      return l10n.partner_console_agent_level_16;
    case 17:
      return l10n.partner_console_agent_level_17;
    default:
      return 'Lv.$level';
  }
}
