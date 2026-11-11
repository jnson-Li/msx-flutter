import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';

/// 数据看板顶部的全局统计周期。
enum MSXDashboardPeriod {
  yesterday,
  last7Days,
  last30Days,
  last3Months,
  custom
}

extension MSXDashboardPeriodX on MSXDashboardPeriod {
  String label(Lt l10n) {
    switch (this) {
      case MSXDashboardPeriod.yesterday:
        return l10n.partner_console_period_yesterday;
      case MSXDashboardPeriod.last7Days:
        return l10n.partner_console_period_7_days;
      case MSXDashboardPeriod.last30Days:
        return l10n.partner_console_period_30_days;
      case MSXDashboardPeriod.last3Months:
        return l10n.partner_console_period_3_months;
      case MSXDashboardPeriod.custom:
        return l10n.customize;
    }
  }

  /// 快捷周期对应的日期范围（包含今天）；昨日只包含昨天一天。自定义周期由用户选择，不在这里计算。
  MSXConsoleDateRange rangeAt(DateTime now) {
    final today = MSXConsoleDateRange.dateOnly(now);
    DateTime before(int days) =>
        DateTime(today.year, today.month, today.day - days);
    switch (this) {
      case MSXDashboardPeriod.yesterday:
        return MSXConsoleDateRange.custom(before(1), before(1));
      case MSXDashboardPeriod.last7Days:
        return MSXConsoleDateRange.custom(before(6), today);
      case MSXDashboardPeriod.last30Days:
      case MSXDashboardPeriod.custom:
        return MSXConsoleDateRange.custom(before(29), today);
      case MSXDashboardPeriod.last3Months:
        return MSXConsoleDateRange.custom(
          DateTime(today.year, today.month - 3, today.day + 1),
          today,
        );
    }
  }
}

/// 当前返佣比例：概览接口的 partnerFutureSelfCommissionRate、partnerFutureInviteeCommissionRate、
/// partnerSpotSelfCommissionRate、partnerSpotInviteeCommissionRate，分别是合约、现货下
/// 「我的」与「好友」的返佣比例，与 Web 数据看板一致。均保留接口原始字符串，缺失时为空；
/// 展示时由返佣卡片转换为百分比。
class MSXDashboardRebate {
  const MSXDashboardRebate({
    required this.contractSelf,
    required this.contractFriend,
    required this.spotSelf,
    required this.spotFriend,
  });

  final String contractSelf;
  final String contractFriend;
  final String spotSelf;
  final String spotFriend;
}

/// 数据总览 8 项指标，全部为原始十进制字符串。
class MSXDashboardOverview {
  const MSXDashboardOverview({
    required this.commission,
    required this.selfCommission,
    required this.fee,
    required this.directUsers,
    required this.directVolume,
    required this.indirectVolume,
    required this.directClients,
    required this.subPartners,
  });

  final String commission;
  final String selfCommission;
  final String fee;
  final String directUsers;
  final String directVolume;
  final String indirectVolume;
  final String directClients;
  final String subPartners;
}

/// 邀请好友：默认邀请码和邀请链接。
class MSXDashboardInvite {
  const MSXDashboardInvite({required this.code, required this.link});

  final String code;
  final String link;
}

/// 被邀请人身份。
enum MSXDashboardInviteeRole { directClient, partner }

/// 最近注册的一条记录。
class MSXDashboardRegistration {
  const MSXDashboardRegistration({
    required this.uid,
    required this.role,
    required this.registeredAt,
    required this.contractTraded,
    required this.spotTraded,
  });

  final String uid;
  final MSXDashboardInviteeRole role;
  final DateTime registeredAt;
  final bool contractTraded;
  final bool spotTraded;
}

/// 看板随全局周期变化的汇总数据。
class MSXDashboardSummary {
  const MSXDashboardSummary({
    required this.rebate,
    required this.overview,
    required this.invite,
    required this.registrations,
  });

  final MSXDashboardRebate rebate;
  final MSXDashboardOverview overview;
  final MSXDashboardInvite invite;

  /// 最近 30 天注册，最多展示 3 条
  final List<MSXDashboardRegistration> registrations;
}

/// 数据统计区的四张趋势图。新增用户为两条曲线，其余三张为总计 / 合伙人 / 直客三条曲线。
enum MSXDashboardTrendKind { newUsers, volume, fee, commission }

/// 一张趋势图的原始数据：[totals] 与 [values] 按曲线顺序一一对应，全部为十进制字符串。
class MSXDashboardTrend {
  const MSXDashboardTrend({
    required this.dates,
    required this.totals,
    required this.values,
  });

  final List<DateTime> dates;
  final List<String> totals;
  final List<List<String>> values;
}
