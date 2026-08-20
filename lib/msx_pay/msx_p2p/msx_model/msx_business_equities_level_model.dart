import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

/// 商家权益等级model
class MSXBusinessEquitiesLevelModel {
  /// 商家等级
  int? level;
  String? vipName;

  /// 保障金币种id
  int? bondCurrencyId;

  /// 保障金币种
  String? bondCurrency;

  /// 保障金数量
  String? bondQuantity;
  String? bondEmail;

  /// 每日可收购额度
  String? dailyBuyAmount;

  /// 每日可出售额度
  String? dailySellAmount;

  /// 等级
  MSXBusinessLevelType? get levelType {
    return MSXBusinessLevelType.fromLevel(level);
  }

  MSXBusinessEquitiesLevelModel(
      {this.level,
      this.vipName,
      this.bondCurrencyId,
      this.bondCurrency,
      this.bondQuantity,
      this.bondEmail,
      this.dailyBuyAmount,
      this.dailySellAmount});

  MSXBusinessEquitiesLevelModel.fromJson(Map<String, dynamic> json) {
    level = json['level'];
    vipName = json['vipName'];
    bondCurrencyId = json['bondCurrencyId'];
    bondCurrency = json['bondCurrency'];
    bondQuantity = json['bondQuantity'];
    bondEmail = json['bondEmail'];
    dailyBuyAmount = json['dailyBuyAmount'];
    dailySellAmount = json['dailySellAmount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['level'] = this.level;
    data['vipName'] = this.vipName;
    data['bondCurrencyId'] = this.bondCurrencyId;
    data['bondCurrency'] = this.bondCurrency;
    data['bondQuantity'] = this.bondQuantity;
    data['bondEmail'] = this.bondEmail;
    data['dailyBuyAmount'] = this.dailyBuyAmount;
    data['dailySellAmount'] = this.dailySellAmount;
    return data;
  }
}

/// 商家权益等级
enum MSXBusinessLevelType {
  /// 1：青铜
  bronze(1),

  /// 2：白银
  silver(2),

  /// 3：黄金
  gold(3),

  /// 4：钻石
  diamond(4),

  /// 5：荣耀
  glory(5);

  final int value;

  const MSXBusinessLevelType(this.value);

  static MSXBusinessLevelType? fromLevel(dynamic value) => MSXBusinessLevelType.values
      .firstOrNullWhere((element) => element.value == value);

  // 标题
  String title(BuildContext context) {
    switch (this) {
      case MSXBusinessLevelType.bronze:
        return context.l10n().c2c_bronze_merchant;
      case MSXBusinessLevelType.silver:
        return context.l10n().c2c_silver_merchant;
      case MSXBusinessLevelType.gold:
        return context.l10n().c2c_gold_merchant;
      case MSXBusinessLevelType.diamond:
        return context.l10n().c2c_diamond_merchant;
      case MSXBusinessLevelType.glory:
        return context.l10n().c2c_glory_merchant;
    }
  }

  /// 图标
  String icon() {
    switch (this) {
      case MSXBusinessLevelType.bronze:
        return MsximageAsset.assetSvgMsxP2pC2cBronzeIcon;
      case MSXBusinessLevelType.silver:
        return MsximageAsset.assetSvgMsxP2pC2cSilverIcon;
      case MSXBusinessLevelType.gold:
        return MsximageAsset.assetSvgMsxP2pC2cGoldIcon;
      case MSXBusinessLevelType.diamond:
        return MsximageAsset.assetSvgMsxP2pC2cDiamondIcon;
      case MSXBusinessLevelType.glory:
        return MsximageAsset.assetSvgMsxP2pC2cGloryIcon;
    }
  }
}
