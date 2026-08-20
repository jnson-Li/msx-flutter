import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

enum MSXLaunchpadItemStatus {
  // 正在进行
  underway,
  // 即将开始
  upcoming,
  // 已结束
  closed;

  // 状态描述
  String title(BuildContext context) {
    switch (this) {
      case MSXLaunchpadItemStatus.underway:
      case MSXLaunchpadItemStatus.closed:
        return context.l10n().ieo_end_tips;
      case MSXLaunchpadItemStatus.upcoming:
        return context.l10n().ieo_start_tips;
    }
  }

  // 状态名
  String name(BuildContext context) {
    switch (this) {
      case MSXLaunchpadItemStatus.underway:
        return context.l10n().in_progress;
      case MSXLaunchpadItemStatus.upcoming:
        return context.l10n().tag_warming;
      case MSXLaunchpadItemStatus.closed:
        return context.l10n().tag_closed;
    }
  }
}

// 持仓统计状态
enum MSXLaunchpadInvestigateStatus {
  // 未开始
  upcoming,
  // 进行中
  ongoing,
  // 已结束
  ended;

  String title(BuildContext context) {
    switch (this) {
      case MSXLaunchpadInvestigateStatus.upcoming:
        return context.l10n().launchpad_statistics_not_started;
      case MSXLaunchpadInvestigateStatus.ongoing:
        return context.l10n().launchpad_under_statistics;
      case MSXLaunchpadInvestigateStatus.ended:
        return context.l10n().launchpad_statistics_have_ended;
    }
  }

  Color backgroundColor(BuildContext context) {
    switch (this) {
      case MSXLaunchpadInvestigateStatus.upcoming:
        return context.cvColors().textIconBrandRedA20;
      case MSXLaunchpadInvestigateStatus.ongoing:
        return context.cvColors().textIconBrandGreenA20;
      case MSXLaunchpadInvestigateStatus.ended:
        return context.cvColors().textIconCommonAuxiliary;
    }
  }

  Color textColor(BuildContext context) {
    switch (this) {
      case MSXLaunchpadInvestigateStatus.upcoming:
        return context.cvColors().textIconBrandRed;
      case MSXLaunchpadInvestigateStatus.ongoing:
        return context.cvColors().textIconBrandGreen;
      case MSXLaunchpadInvestigateStatus.ended:
        return context.cvColors().textFirst;
    }
  }
}

// 产品类型
enum MSXLaunchpadProductType {
  // 首发
  ieo('IDO'),
  // 抢购
  discount('DISCOUNT'),
  // 空投
  airDrop('AIR_DROP'),
  //超募
  overFund('EXCEED');

  final String value;

  const MSXLaunchpadProductType(this.value);

  static MSXLaunchpadProductType? fromString(dynamic value) =>
      MSXLaunchpadProductType.values
          .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXLaunchpadProductType.ieo:
      case MSXLaunchpadProductType.discount:
        return context.l10n().launchpad_rush;
      case MSXLaunchpadProductType.airDrop:
        return context.l10n().launchpad_airdrop;
      case MSXLaunchpadProductType.overFund:
        return context.l10n().launchpad_overfund;
    }
  }
}

// launchpad 资金类型变化
enum MSXLaunchpadFundType {
  /// 认购支付
  discountSub('DISCOUNT_SUB'),

  /// 认购获得
  discountAdd('DISCOUNT_ADD'),

  /// 空投获得
  airDropAdd('AIR_DROP_ADD'),

  /// 超募支付
  exceed('EXCEED_SUB'),

  /// 超募获得
  exceedAdd('EXCEED_ADD'),

  /// 超募退回
  exceedRefund('EXCEED_REFUND');

  final String value;

  const MSXLaunchpadFundType(this.value);

  static MSXLaunchpadFundType? fromString(dynamic value) =>
      MSXLaunchpadFundType.values
          .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXLaunchpadFundType.discountSub:
        // 认购支付
        return context.l10n().ieo_sub;
      case MSXLaunchpadFundType.discountAdd:
        // 认购获得
        return context.l10n().discount_add;
      case MSXLaunchpadFundType.airDropAdd:
        // 空投获得
        return context.l10n().air_drop_add;
      case MSXLaunchpadFundType.exceed:
        return context.l10n().exceed_sub;
      case MSXLaunchpadFundType.exceedAdd:
        return context.l10n().exceed_add;
      case MSXLaunchpadFundType.exceedRefund:
        return context.l10n().exceed_refund;
        break;
    }
  }
}
