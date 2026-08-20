import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXJCNewCoinMineType {
  // 预热中
  WARMING("WARMING"),
  // 预申购
  PRE_SUBSCRIBING("PRE_SUBSCRIBING"),
  // 申购中
  SUBSCRIBING("SUBSCRIBING"),
  // 待运行
  PENDING("PENDING"),
  // 运行中
  ONGOING("ONGOING"),
  // 挖矿中
  MINING("MINING"),
  // 已结束
  CLOSED("CLOSED"),
  // 无状态
  NONE("NONE");

  const MSXJCNewCoinMineType(this.value);

  final String value;

  static MSXJCNewCoinMineType? fromValue(dynamic value) => MSXJCNewCoinMineType.values
      .firstOrNullWhere((element) => element.value == value);

  String get svgName {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    switch (this) {
      case MSXJCNewCoinMineType.WARMING:
        // 预热中
        return isDark
            ? MsximageAsset.assetSvgMsxFinancePreheatingDark
            : MsximageAsset.assetSvgMsxFinancePreheating;
      case MSXJCNewCoinMineType.PRE_SUBSCRIBING:
        // 预申购
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceSubscribingDark
            : MsximageAsset.assetSvgMsxFinanceSubscribing;
      case MSXJCNewCoinMineType.SUBSCRIBING:
        // 申购中
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceSubscribingDark
            : MsximageAsset.assetSvgMsxFinanceSubscribing;
      case MSXJCNewCoinMineType.PENDING:
        // 待运行
        return isDark
            ? MsximageAsset.assetSvgMsxFinancePendingDark
            : MsximageAsset.assetSvgMsxFinancePending;
      case MSXJCNewCoinMineType.ONGOING:
        // 运行中
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceMiningDark
            : MsximageAsset.assetSvgMsxFinanceMining;
      case MSXJCNewCoinMineType.MINING:
        // 挖矿中
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceMiningDark
            : MsximageAsset.assetSvgMsxFinanceMining;
      case MSXJCNewCoinMineType.CLOSED:
        // 已结束
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceCloseDark
            : MsximageAsset.assetSvgMsxFinanceClose;
      case MSXJCNewCoinMineType.NONE:
        return "";
    }
  }

  String get leadingSvgName {
    switch (this) {
      case MSXJCNewCoinMineType.WARMING:
        // 预热中
        return MsximageAsset.assetSvgMsxLaunchpadPreheatingStatus;
      case MSXJCNewCoinMineType.PRE_SUBSCRIBING:
        // 预申购
        return MsximageAsset.assetSvgMsxLaunchpadSubscribingStatus;
      case MSXJCNewCoinMineType.SUBSCRIBING:
        // 申购中
        return MsximageAsset.assetSvgMsxLaunchpadSubscribingStatus;
      case MSXJCNewCoinMineType.PENDING:
        // 待运行
        return MsximageAsset.assetSvgMsxLaunchpadPendingStatus;
      case MSXJCNewCoinMineType.ONGOING:
        // 运行中
        return MsximageAsset.assetSvgMsxLaunchpadMiningStatus;
      case MSXJCNewCoinMineType.MINING:
        // 挖矿中
        return MsximageAsset.assetSvgMsxLaunchpadMiningStatus;
      case MSXJCNewCoinMineType.CLOSED:
        // 已结束
        return MsximageAsset.assetSvgMsxLaunchpadCloseStatus;
      case MSXJCNewCoinMineType.NONE:
        return '';
    }
  }

  String title(BuildContext context) {
    switch (this) {
      case MSXJCNewCoinMineType.WARMING:
        return context.l10n().warming_up;
      case MSXJCNewCoinMineType.PRE_SUBSCRIBING:
        return context.l10n().pre_subscribing;
      case MSXJCNewCoinMineType.SUBSCRIBING:
        return context.l10n().subscribing;
      case MSXJCNewCoinMineType.PENDING:
        return context.l10n().pending;
      case MSXJCNewCoinMineType.ONGOING:
        return context.l10n().mining;
      // return context.l10n().ongoing;
      case MSXJCNewCoinMineType.MINING:
        return context.l10n().mining;
      case MSXJCNewCoinMineType.CLOSED:
        return context.l10n().ended;
      case MSXJCNewCoinMineType.NONE:
        return "";
    }
  }

  List getColor(BuildContext context) {
    switch (this) {
      case MSXJCNewCoinMineType.WARMING:
        return [context.cvColors().orange, context.cvColors().orangeA10];
      case MSXJCNewCoinMineType.PRE_SUBSCRIBING:
        return [context.cvColors().orange, context.cvColors().orangeA10];
      case MSXJCNewCoinMineType.SUBSCRIBING:
        return [context.cvColors().green, context.cvColors().greenA10];
      case MSXJCNewCoinMineType.PENDING:
        return [context.cvColors().main, context.cvColors().mainA10];
      case MSXJCNewCoinMineType.ONGOING:
        return [context.cvColors().green, context.cvColors().greenA10];
    // return context.l10n().ongoing;
      case MSXJCNewCoinMineType.MINING:
        return [context.cvColors().green, context.cvColors().greenA10];
      case MSXJCNewCoinMineType.CLOSED:
        return [context.cvColors().textThird, context.cvColors().bgSecond];
      case MSXJCNewCoinMineType.NONE:
        return [context.cvColors().textThird, context.cvColors().bgSecond];
    }
  }

}

enum MSXJCFinanceCategoryType {
  HASH_RATE("HASH_RATE"), // 云算力
  SAVING("SAVING"), // 理财宝
  SIMPLE_EARN("SIMPLE_EARN"), // 简单赚币
  STAKING("STAKING"), // 质押挖矿
  COMBO("COMBO"); // 结构化产品

  const MSXJCFinanceCategoryType(this.value);

  final String value;

  static MSXJCFinanceCategoryType? fromValue(dynamic value) =>
      MSXJCFinanceCategoryType.values
          .firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXJCFinanceCategoryType.HASH_RATE:
        return context.l10n().finance_hash_rate;
      case MSXJCFinanceCategoryType.SAVING:
        return context.l10n().finance_saving;
      case MSXJCFinanceCategoryType.SIMPLE_EARN:
        return context.l10n().finance_simple_earn;
      case MSXJCFinanceCategoryType.STAKING:
        return context.l10n().jc_pledge_mine;
      case MSXJCFinanceCategoryType.COMBO:
        return value;
    }
  }
}

enum MSXJCFinanceProductType {
  NONE("NONE"), // None
  DEMAND_SAVING("DEMAND_SAVING"), // 活期
  HASH_RATE("HASH_RATE"), // 云算力    x
  LAUNCH_POOL("LAUNCH_POOL"), // 新币挖矿
  POS_STAKING("POS_STAKING"), // POS质押
  RUSH("RUSH"), // 抢购         x
  TIME_SAVING("TIME_SAVING"), // 定期     x
  RATE_PERSISTENT("RATE_PERSISTENT"), // 云算力 持续性    x
  RATE_CYCLICAL("RATE_CYCLICAL"), // 云算力 周期性    x
  SHARK_FIN("SHARK_FIN"); // 鲨鱼鳍    x

  const MSXJCFinanceProductType(this.value);

  final String value;

  static MSXJCFinanceProductType? fromValue(dynamic value) =>
      MSXJCFinanceProductType.values
          .firstOrNullWhere((element) => element.value == value);

  String title(BuildContext context) {
    switch (this) {
      case MSXJCFinanceProductType.DEMAND_SAVING:
        return context.l10n().finance_huo_qi;
      case MSXJCFinanceProductType.HASH_RATE:
        return context.l10n().finance_hash_rate;
      case MSXJCFinanceProductType.LAUNCH_POOL:
        return context.l10n().finance_launch_pool;
      case MSXJCFinanceProductType.NONE:
        return "";
      case MSXJCFinanceProductType.POS_STAKING:
        return context.l10n().finance_pos;
      case MSXJCFinanceProductType.RUSH:
        return context.l10n().finance_rush;
      case MSXJCFinanceProductType.TIME_SAVING:
        return context.l10n().finance_ding_qi;
      case MSXJCFinanceProductType.RATE_PERSISTENT:
        return context.l10n().finance_hash_rate_kas;
      case MSXJCFinanceProductType.RATE_CYCLICAL:
        return context.l10n().finance_hash_rate;
      case MSXJCFinanceProductType.SHARK_FIN:
        return context.l10n().finance_sharkfin;
    }
  }

  String remarkText(BuildContext context) {
    // 云算力有三种类型产品，显示备注都是云算力
    if ([
      MSXJCFinanceProductType.HASH_RATE,
      MSXJCFinanceProductType.RATE_PERSISTENT,
      MSXJCFinanceProductType.RATE_CYCLICAL
    ].contains(this)) {
      return context.l10n().finance_hash_rate;
    }
    return title(context);
  }

  static String getShowName(
    BuildContext context, {
    required MSXJCFinanceCategoryType? category,
    required MSXJCFinanceProductType? productType,
    String? productName,
  }) {
    if (category == MSXJCFinanceCategoryType.HASH_RATE) {
      return category?.title(context) ?? category.toString();
      // if (productName.isNotNullOrEmpty) {
      //   return "${category?.title(context) ?? category.toString()}-$productName";
      // }
      // return "${category?.title(context) ?? category.toString()}-${productType?.title(context) ?? productType?.toString()}";
    }
    if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      return context.l10n().jc_new_coin_mine;
    }
    return "${category?.title(context) ?? category?.toString()}-${productType?.title(context) ?? productType?.toString()}";
  }

  // 是否是云算力
  bool get isHash {
    if (this == MSXJCFinanceProductType.HASH_RATE ||
        this == MSXJCFinanceProductType.RATE_PERSISTENT ||
        this == MSXJCFinanceProductType.RATE_CYCLICAL) {
      return true;
    }
    return false;
  }

}

enum MSXJCFinanceDurationType {
  ALL("ALL"), // 云算力
  FIX("FIX"), // 理财宝
  FLEXIBLE("FLEXIBLE"); // 质押挖矿

  const MSXJCFinanceDurationType(this.value);

  final String value;

  static MSXJCFinanceDurationType? fromValue(dynamic value) =>
      MSXJCFinanceDurationType.values
          .firstOrNullWhere((element) => element.value == value);
}

enum MSXJCSiteType {
  whitePaperSite, // 白皮书
  officialSite, // 官网
  regulationSite; // 规则

  String title(BuildContext context) {
    switch (this) {
      case MSXJCSiteType.whitePaperSite:
        return context.l10n().white_paper;
      case MSXJCSiteType.officialSite:
        return context.l10n().website;
      case MSXJCSiteType.regulationSite:
        return context.l10n().jc_rule;
    }
  }

  String get icon {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    switch (this) {
      case MSXJCSiteType.whitePaperSite:
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceWhitePaperDark
            : MsximageAsset.assetSvgMsxFinanceWhitePaper;
      case MSXJCSiteType.officialSite:
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceWebsiteDark
            : MsximageAsset.assetSvgMsxFinanceWebsite;
      case MSXJCSiteType.regulationSite:
        return isDark
            ? MsximageAsset.assetSvgMsxFinanceJcRuleDark
            : MsximageAsset.assetSvgMsxFinanceJcRule;
    }
  }

  String get launchpadIcon {
    switch (this) {
      case MSXJCSiteType.whitePaperSite:
        return MsximageAsset.assetSvgMsxJcWhitepaper;
      case MSXJCSiteType.officialSite:
        return MsximageAsset.assetSvgMsxJcWebsite;
      case MSXJCSiteType.regulationSite:
        return MsximageAsset.assetSvgMsxFinanceJcRule;
    }
  }
}

enum MSXJCRecentType {
  oneMonth(0),
  threeMonth(1),
  sixMonth(2),
  oneYear(3);

  const MSXJCRecentType(this.value);

  final int value;

  static MSXJCRecentType fromValue(dynamic value) =>
      MSXJCRecentType.values
          .firstOrNullWhere((element) => element.value == value) ??
      MSXJCRecentType.oneMonth;

  String title(BuildContext context) {
    switch (this) {
      case MSXJCRecentType.oneMonth:
        return context.l10n().one_month_recent;
      case MSXJCRecentType.threeMonth:
        return context.l10n().three_month_recent;
      case MSXJCRecentType.sixMonth:
        return context.l10n().six_month_recent;
      case MSXJCRecentType.oneYear:
        return context.l10n().one_year_recent;
    }
  }
}

/*
产品类型
DEMAND_SAVING(活期),
TIME_SAVING(定期),
RUSH(抢购),
LAUNCH_POOL(新币挖矿),
POS_STAKING(POS 质押),
HASH_RATE(云算力);
资金记录类型
FINANCE_SUBSCRIBE("理财申购"),
FINANCE_REDEEM("理财赎回"),
FINANCE_INTEREST("理财利息"),
订单类型
SUBSCRIBE(申购),
REDEEM (赎回),
SETTLE INTEREST (结息),
REINVEST INTEREST (复投),
STAKE(质押),
UN STAKE (解押)
订单状态
SUCCESS (成功),
PENDING (等待),
FAIL (失败)
持仓状态
START_PENDING(待运行),
RUNNING, // stands for MINING or ONGOING (运行中,挖矿中)
PARTIALLY_REDEEMING (部分赎回中),
REDEEMING(赎回中),
COMPLETE (完成);
*/
