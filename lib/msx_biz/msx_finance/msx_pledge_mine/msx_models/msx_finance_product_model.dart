import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

// 其他收益币种
class MSXJCInterestCurrency {
  // 收益币种
  String? interestCurrency;

  // 收益币种id
  int? interestCurrencyId;

  // 日实际产量/收益
  num? value;

  MSXJCInterestCurrency({this.interestCurrency, this.interestCurrencyId, this.value});

  MSXJCInterestCurrency.fromJson(Map<String, dynamic> json) {
    interestCurrency = json['interestCurrency'];
    interestCurrencyId = json['interestCurrencyId'];
    value = double.parse(json['value'] ?? "0");
    // value = json['value'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['interestCurrency'] = interestCurrency;
    data['interestCurrencyId'] = interestCurrencyId;
    data['value'] = value;
    return data;
  }
}

class MSXJCExternal {
  // 算力 单位是Pib 1Pib  = 1024T
  num? cp;

  // 纪元
  int? epoch;

  // 这一周期的挖矿奖励 (当前纪元已挖SMH数量)
  num? rewards;

  // 已挖矿天
  int? started;

  MSXJCExternal({this.cp, this.epoch, this.rewards, this.started});

  MSXJCExternal.fromJson(Map<String, dynamic> json) {
    cp = json['cp'];
    epoch = json['epoch'];
    rewards = json['rewards'];
    started = json['started'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['cp'] = cp;
    data['epoch'] = epoch;
    data['rewards'] = rewards;
    data['started'] = started;
    return data;
  }
}

class MSXJCProductName {
  int? annualized;
  int? level;

  MSXJCProductName({this.annualized, this.level});

  MSXJCProductName.fromJson(Map<String, dynamic> json) {
    annualized = json['annualized'];
    level = json['level'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['annualized'] = annualized;
    data['level'] = level;
    return data;
  }
}

// 分级利息
class MSXJCCustomTagsItem {
  // 申购/质押 币种
  String? language;

  // 等级
  String? name;

  MSXJCCustomTagsItem({this.language, this.name});

  MSXJCCustomTagsItem.fromJson(Map<String, dynamic> json) {
    language = json['language'];
    name = json['name'] ?? "";
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['language'] = language;
    data['name'] = name;
    return data;
  }
}

// 分级利息
class MSXJCApyListItem {
  // 申购/质押 币种
  String? annualized;

  // 等级
  String? level;

  MSXJCApyListItem({this.annualized, this.level});

  MSXJCApyListItem.fromJson(Map<String, dynamic> json) {
    annualized = json['annualized'].toString();
    level = json['level'].toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['annualized'] = annualized;
    data['level'] = level;
    return data;
  }
}

// 理财产品
class MSXJCFinancialProductsItem {
  // 理财账户
  String? accountId;

  // 分级利息
  List<MSXJCApyListItem?>? apyList;

  // 自动申购
  bool? autoEnable;

  // 发布状态（true:发布，false:隐藏)
  bool? available;

  // 产品大类 HASH_RATE, SAVING, SIMPLE_EARN, STAKING
  String? category;

  // 创建时间
  num? createdTime;

  // 创建人
  String? creator;

  // 申购 币种
  String? currency;

  // 申购 币种ID
  int? currencyId;

  // 申购币种精度，位数
  int? currencyPrecision;

  // 定制化标签（国际化）
  List<List<MSXJCCustomTagsItem>>? customTags;

  // 日实际产量
  String? dailyActualOutput;

  // 日最大产量
  String? dailyMaxOutput;

  // 日最小产量
  String? dailyMinOutput;

  // 期限，单位是天
  int? duration;

  // 允许随时赎回
  bool? enableRedemption;

  // 云算力：是否质押（false否，true是）
  bool? enableStaking;

  // 产品状态（WARMING等）CLOSED, MINING, NONE, ONGOING, PENDING, PRE_SUBSCRIBING, SUBSCRIBING, WARMING
  String? financeProductStatus;

  // 组id
  String? groupId;

  // 每份算力
  String? hashRatePerShare;

  // 算力单位
  String? hashRateUnit;

  //
  int? id;

  // 个人上限
  String? individualCap;

  // 收益币种
  String? interestCurrency;

  // 收益币种ID
  int? interestCurrencyId;

  // 收益复投
  bool? interestReinvest;

  // 管理费率
  String? managementFee;

  // 新手专享
  bool? noviceExclusive;

  // 官网地址
  String? officialSite;

  // 云算力项目名称（国际化）
  List<MSXJCCustomTagsItem?>? productNames;

  // 产品单价
  String? productPrice;

  // 产品类别 DEMAND_SAVING, HASH_RATE, LAUNCH_POOL, NONE, POS_STAKING, RUSH, TIME_SAVING
  String? productType;

  // 收益类型 GRADING, NORMAL
  String? profitType;

  // 是否被推荐
  bool? recommended;

  // 规则地址
  String? regulationSite;

  // 奖励占比
  String? rewardPercent;

  // 单笔最大数量
  String? singleMax;

  // 单笔最小数量
  String? singleMin;

  // 质押 币种
  String? stakingCurrency;

  // 质押 币种ID
  int? stakingCurrencyId;

  // 云算力质押比例
  String? stakingPercent;

  // 申购结束时间，时间戳ms
  int? subscribeEndTime;

  // 申购起始时间,时间戳ms
  int? subscribeStartTime;

  // 已经申购的
  String? subscribed;

  // 系统标签（ noviceExclusive
  String? systemTag;

  // 租户id
  String? tenantId;

  // 产品总额/产品总量（云算力份数)
  String? totalQuota;

  // 总奖励（新币挖矿)
  String? totalReward;

  // 更新时间
  String? updatedTime;

  // 更新人
  String? updater;

  // 理财账户
  String? userId;

  // 理财账户
  int? userShardingGroup;

  // 权重
  int? weight;

  // 白皮书地址
  String? whitePaperSite;

  // 结束运行时间，时间戳ms
  int? workEndTime;

  // 开始运行时间，时间戳ms
  int? workStartTime;

  // 横幅
  String? banner;

  // 横幅
  List<MSXJCCustomTagsItem?>? banners;

  // 申购条件开关
  // bool? conditionSwitch;
  // 申购条件
  // conditions;
  // 周期
  int? cycle;

  //
  MSXJCExternal? external;

  // 每T日电费
  String? ecost;

  // 是否为多种收益币种
  bool? multiInterestIs;

  // 多币种
  List<MSXJCInterestCurrency?>? interestCurrencies;

  // 公开发行价
  String? issuePrice;

  MSXJCFinancialProductsItem({
    this.accountId,
    this.apyList,
    this.autoEnable,
    this.available,
    this.category,
    this.createdTime,
    this.creator,
    this.currency,
    this.currencyId,
    this.currencyPrecision,
    this.customTags,
    this.dailyActualOutput,
    this.dailyMaxOutput,
    this.dailyMinOutput,
    this.duration,
    this.enableRedemption,
    this.enableStaking,
    this.financeProductStatus,
    this.groupId,
    this.hashRatePerShare,
    this.hashRateUnit,
    this.id,
    this.individualCap,
    this.interestCurrency,
    this.interestCurrencyId,
    this.interestReinvest,
    this.managementFee,
    this.noviceExclusive,
    this.officialSite,
    this.productNames,
    this.productPrice,
    this.productType,
    this.profitType,
    this.recommended,
    this.regulationSite,
    this.rewardPercent,
    this.singleMax,
    this.singleMin,
    this.stakingCurrency,
    this.stakingCurrencyId,
    this.stakingPercent,
    this.subscribeEndTime,
    this.subscribeStartTime,
    this.subscribed,
    this.systemTag,
    this.tenantId,
    this.totalQuota,
    this.totalReward,
    this.updatedTime,
    this.updater,
    this.userId,
    this.userShardingGroup,
    this.weight,
    this.whitePaperSite,
    this.workEndTime,
    this.workStartTime,
    this.banner,
    this.banners,
    // this.conditionSwitch,
    this.cycle,
    this.external,
    this.ecost,
    this.multiInterestIs,
    this.interestCurrencies,
    this.issuePrice,
  });

  MSXJCFinancialProductsItem.fromJson(Map<String, dynamic> json) {
    accountId = json['accountId'].toString();
    if (json['apyList'] != null) {
      apyList = <MSXJCApyListItem>[];
      json['apyList'].forEach((v) {
        if (v is Map<String, dynamic>) {
          apyList!.add(MSXJCApyListItem.fromJson(v));
        }
      });
    }
    autoEnable = json['autoEnable'];
    available = json['available'];
    category = json['category'].toString();
    createdTime = json['createdTime'];
    creator = json['creator'].toString();
    currency = json['currency'].toString();
    currencyId = json['currencyId'];
    currencyPrecision = json['currencyPrecision'];
    if (json['customTags'] != null) {
      json['customTags'].forEach((valueList) {
        customTags = <List<MSXJCCustomTagsItem>>[];
        if (valueList is List) {
          List<MSXJCCustomTagsItem> list = [];
          for (var value in valueList) {
            list.add(MSXJCCustomTagsItem.fromJson(value));
          }
          if (list.isNotEmpty) {
            customTags!.add(list);
          }
        }
      });
    }
    dailyActualOutput = json['dailyActualOutput'].toString();
    dailyMaxOutput = json['dailyMaxOutput'].toString();
    dailyMinOutput = json['dailyMinOutput'].toString();
    duration = json['duration'];
    enableRedemption = json['enableRedemption'];
    enableStaking = json['enableStaking'];
    financeProductStatus = json['financeProductStatus'];
    groupId = json['groupId'].toString();
    hashRatePerShare = json['hashRatePerShare'].toString();
    hashRateUnit = json['hashRateUnit'].toString();
    id = json['id'];
    individualCap = json['individualCap'].toString();
    interestCurrency = json['interestCurrency'].toString();
    interestCurrencyId = json['interestCurrencyId'].toInt();
    interestReinvest = json['interestReinvest'];
    managementFee = json['managementFee'].toString();
    noviceExclusive = json['noviceExclusive'];
    officialSite = json['officialSite'] ?? "";
    if (json['productNames'] != null) {
      productNames = <MSXJCCustomTagsItem>[];
      json['productNames'].forEach((v) {
        if (v is Map<String, dynamic>) {
          productNames!.add(MSXJCCustomTagsItem.fromJson(v));
        }
      });
    }
    productPrice = json['productPrice'].toString();
    productType = json['productType'].toString();
    profitType = json['profitType'].toString();
    recommended = json['recommended'];
    regulationSite = json['regulationSite'] ?? "";
    rewardPercent = json['rewardPercent'].toString();
    singleMax = json['singleMax'].toString();
    singleMin = json['singleMin'].toString();
    stakingCurrency = json['stakingCurrency'].toString();
    stakingCurrencyId = json['stakingCurrencyId'];
    stakingPercent = json['stakingPercent'].toString();
    subscribeEndTime = json['subscribeEndTime'];
    subscribeStartTime = json['subscribeStartTime'];
    subscribed = json['subscribed'].toString();
    systemTag = json['systemTag'].toString();
    tenantId = json['tenantId'].toString();
    totalQuota = json['totalQuota'].toString();
    totalReward = json['totalReward'].toString();
    updatedTime = json['updatedTime'].toString();
    updater = json['updater'].toString();
    userId = json['userId'].toString();
    userShardingGroup = json['userShardingGroup'];
    weight = json['weight'];
    whitePaperSite = json['whitePaperSite'] ?? "";
    workEndTime = json['workEndTime'];
    workStartTime = json['workStartTime'];
    issuePrice = json['issuePrice'];
    banner = json['banner'];
    if (json['banners'] != null) {
      banners = <MSXJCCustomTagsItem>[];
      json['banners'].forEach((v) {
        if (v is Map<String, dynamic>) {
          banners!.add(MSXJCCustomTagsItem.fromJson(v));
        }
      });
    }
    // conditionSwitch = json['conditionSwitch'];
    cycle = json['cycle'];
    if (json['external'] != null) {
      external = MSXJCExternal.fromJson(json['external']);
    }
    if (json['ecost'] != null) {
      ecost = json['ecost'].toString();
    }
    multiInterestIs = json['multiInterestIs'];
    if (json['interestCurrencies'] != null) {
      interestCurrencies = <MSXJCInterestCurrency>[];
      json['interestCurrencies'].forEach((v) {
        if (v is Map<String, dynamic>) {
          interestCurrencies!.add(MSXJCInterestCurrency.fromJson(v));
        }
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['accountId'] = accountId;
    data['apyList'] = apyList?.map((v) => v?.toJson()).toList();
    data['autoEnable'] = autoEnable;
    data['available'] = available;
    data['category'] = category;
    data['createdTime'] = createdTime;
    data['creator'] = creator;
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['currencyPrecision'] = currencyPrecision;
    data['customTags'] = customTags?.map((v) {
      v.map((e) => e.toJson());
    }).toList();
    data['dailyActualOutput'] = dailyActualOutput;
    data['dailyMaxOutput'] = dailyMaxOutput;
    data['dailyMinOutput'] = dailyMinOutput;
    data['duration'] = duration;
    data['enableRedemption'] = enableRedemption;
    data['enableStaking'] = enableStaking;
    data['financeProductStatus'] = financeProductStatus;
    data['groupId'] = groupId;
    data['hashRatePerShare'] = hashRatePerShare;
    data['hashRateUnit'] = hashRateUnit;
    data['id'] = id;
    data['individualCap'] = individualCap;
    data['interestCurrency'] = interestCurrency;
    data['interestCurrencyId'] = interestCurrencyId;
    data['interestReinvest'] = interestReinvest;
    data['managementFee'] = managementFee;
    data['noviceExclusive'] = noviceExclusive;
    data['officialSite'] = officialSite;
    data['productNames'] = productNames?.map((v) => v?.toJson()).toList();
    data['productPrice'] = productPrice;
    data['productType'] = productType;
    data['profitType'] = profitType;
    data['recommended'] = recommended;
    data['regulationSite'] = regulationSite;
    data['rewardPercent'] = rewardPercent;
    data['singleMax'] = singleMax;
    data['singleMin'] = singleMin;
    data['stakingCurrency'] = stakingCurrency;
    data['stakingCurrencyId'] = stakingCurrencyId;
    data['stakingPercent'] = stakingPercent;
    data['subscribeEndTime'] = subscribeEndTime;
    data['subscribeStartTime'] = subscribeStartTime;
    data['subscribed'] = subscribed;
    data['systemTag'] = systemTag;
    data['tenantId'] = tenantId;
    data['totalQuota'] = totalQuota;
    data['totalReward'] = totalReward;
    data['updatedTime'] = updatedTime;
    data['updater'] = updater;
    data['userId'] = userId;
    data['userShardingGroup'] = userShardingGroup;
    data['weight'] = weight;
    data['whitePaperSite'] = whitePaperSite;
    data['workEndTime'] = workEndTime;
    data['workStartTime'] = workStartTime;
    data['banner'] = banner;
    data['banners'] = banners?.map((v) => v?.toJson()).toList();
    // data['conditionSwitch'] = conditionSwitch;
    data['cycle'] = cycle;
    data['external'] = external?.toJson();
    data['ecost'] = ecost;
    data['multiInterestIs'] = multiInterestIs;
    data['interestCurrencies'] = interestCurrencies?.map((v) => v?.toJson()).toList();
    data['issuePrice'] = issuePrice;
    return data;
  }
}

// 产品集
class MSXJCProductCollectionsItem {
  // 产品大类
  String? category;

  // 理财产品 产品列表
  List<MSXJCFinancialProductsItem>? financialProducts;

  MSXJCProductCollectionsItem({this.category, this.financialProducts});

  MSXJCProductCollectionsItem.fromJson(Map<String, dynamic> json) {
    category = json['category'];
    if (json['financialProducts'] != null) {
      financialProducts = <MSXJCFinancialProductsItem>[];
      json['financialProducts'].forEach((v) {
        financialProducts!.add(MSXJCFinancialProductsItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['category'] = category;
    data['financialProducts'] = financialProducts != null ? financialProducts!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}

// 理财产品
class MSXJCFinanceProductItem {
  // 组标签
  String? groupTag;

  // 产品集
  List<MSXJCProductCollectionsItem>? productCollections;

  MSXJCFinanceProductItem({this.groupTag, this.productCollections});

  String? getProductStatus() {
    return productCollections?.first.financialProducts?.first.financeProductStatus ?? '';
  }

  MSXJCFinanceProductItem.fromJson(Map<String, dynamic> json) {
    groupTag = json['groupTag'];
    if (json['productCollections'] != null) {
      productCollections = <MSXJCProductCollectionsItem>[];
      json['productCollections'].forEach((v) {
        productCollections!.add(MSXJCProductCollectionsItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['groupTag'] = groupTag;
    data['productCollections'] = productCollections != null ? productCollections!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}

class MSXJCFinanceProductResp {
  bool? hasNext;
  bool? hasPrev;
  int? totalPage;
  List<MSXJCFinanceProductItem>? items;

  MSXJCFinanceProductResp({
    this.hasNext,
    this.hasPrev,
    this.items,
    this.totalPage,
  });

  MSXJCFinanceProductResp.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    totalPage = json['totalPage'];
    if (json['items'] != null) {
      items = <MSXJCFinanceProductItem>[];
      json['items'].forEach((v) {
        items!.add(MSXJCFinanceProductItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['totalPage'] = totalPage;
    data['items'] = items != null ? items!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}

extension MSXJCFinanceProductItemEx on MSXJCFinanceProductItem {
  MSXJCFinancialProductsItem? get firstProductsItem {
    return productCollections?.first.financialProducts?.first;
  }

  String logoUrl(List<MSXCurrencyConfig?> coinConfig) {
    final logoUrl = coinConfig
        .firstWhereOrNull((element) => element?.currency?.toLowerCase() == firstProductsItem?.currency?.toLowerCase())
        ?.logo;
    return logoUrl ?? "";
  }

  //
  String get currencyUpperCase {
    return firstProductsItem?.currency?.toUpperCase() ?? "--";
  }

  // 获取产品集
  String get poSStakingCellValue {
    final financialProducts = productCollections?.first.financialProducts;
    final firstAnnualized = (financialProducts?.first.apyList?.first?.annualized?.decimal ?? 0.decimal);
    final lastAnnualized = (financialProducts?.last.apyList?.first?.annualized?.decimal ?? 0.decimal);
    final firstAnnualizedString = firstAnnualized.formatString(digits: 2);
    final lastAnnualizedString = lastAnnualized.formatString(digits: 2);
    String value = "$firstAnnualizedString%~$lastAnnualizedString%";
    if (firstAnnualized == lastAnnualized) {
      value = "$firstAnnualizedString%";
    }
    return value;
  }
}
