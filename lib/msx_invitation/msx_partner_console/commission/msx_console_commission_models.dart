import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';

/// 佣金所属市场：合约或现货，两个页面共用同一套结构。
enum MSXCommissionMarket { contract, spot }

/// 总佣金概览的来源类型。
enum MSXCommissionSource { directClient, selfRebate, partner }

extension MSXCommissionSourceX on MSXCommissionSource {
  String label(Lt l10n) {
    switch (this) {
      case MSXCommissionSource.directClient:
        return l10n.partner_console_tab_direct_client;
      case MSXCommissionSource.selfRebate:
        return l10n.partner_console_self_rebate_commission;
      case MSXCommissionSource.partner:
        return l10n.partner_console_role_partner;
    }
  }
}

/// 返佣类型，佣金详情和发放记录共用。
enum MSXRebateType {
  contractRebate,
  contractSelfRebate,
  spotRebate,
  spotSelfRebate
}

extension MSXRebateTypeX on MSXRebateType {
  String label(Lt l10n) {
    switch (this) {
      case MSXRebateType.contractRebate:
        return l10n.partner_console_type_contract_rebate;
      case MSXRebateType.contractSelfRebate:
        return l10n.partner_console_type_contract_self_rebate;
      case MSXRebateType.spotRebate:
        return l10n.partner_console_type_spot_rebate;
      case MSXRebateType.spotSelfRebate:
        return l10n.partner_console_type_spot_self_rebate;
    }
  }
}

/// 佣金发放状态。
enum MSXCommissionStatus { paid, pending }

/// 总佣金概览的一行，金额均为 USDT 原始十进制字符串。
class MSXCommissionOverviewRow {
  const MSXCommissionOverviewRow({
    required this.source,
    required this.teamTotal,
    required this.total,
    required this.volume,
  });

  final MSXCommissionSource source;
  final String teamTotal;
  final String total;
  final String volume;
}

/// 佣金详情的一条记录。
class MSXCommissionRecord {
  const MSXCommissionRecord({
    required this.uid,
    required this.time,
    required this.type,
    required this.myCommission,
    required this.volume,
    required this.fee,
    required this.status,
  });

  final String uid;
  final DateTime time;
  final MSXRebateType type;
  final String myCommission;
  final String volume;
  final String fee;
  final MSXCommissionStatus status;
}

/// 发放记录的一条。
class MSXPayoutRecord {
  const MSXPayoutRecord({
    required this.uid,
    required this.time,
    required this.type,
    required this.coin,
    required this.amount,
  });

  final String uid;
  final DateTime time;
  final MSXRebateType type;
  final String coin;
  final String amount;
}

/// 发放记录筛选：时间范围 + 返佣类型（为空表示全部）。
class MSXPayoutFilter {
  const MSXPayoutFilter({
    this.range = const MSXConsoleDateRange.all(),
    this.type,
  });

  final MSXConsoleDateRange range;
  final MSXRebateType? type;

  MSXPayoutFilter copyWith({
    MSXConsoleDateRange? range,
    MSXRebateType? Function()? type,
  }) {
    return MSXPayoutFilter(
      range: range ?? this.range,
      type: type == null ? this.type : type(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXPayoutFilter && other.range == range && other.type == type;

  @override
  int get hashCode => Object.hash(range, type);
}
