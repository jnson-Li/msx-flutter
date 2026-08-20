import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';

/// IEO 统计指标
class MSXIeoStaticVo {
  /// 历史涨幅
  String? historyIncrease;

  /// 空投总数
  int? totalAirdropNum;

  /// 发行项目数
  int? totalIssueItemNum;

  /// 参与人数
  int? totalParticipantNum;

  MSXIeoStaticVo({
    this.historyIncrease,
    this.totalAirdropNum,
    this.totalIssueItemNum,
    this.totalParticipantNum,
  });

  MSXIeoStaticVo.fromJson(Map<String, dynamic> json) {
    historyIncrease = json['historyIncrease'];
    totalAirdropNum = json['totalAirdropNum'];
    totalIssueItemNum = json['totalIssueItemNum'];
    totalParticipantNum = json['totalParticipantNum'];
  }
}

/// IEO 投票 + Launch Pool
class MSXPoolProductVo {
  /// 期限，单位是天
  int? duration;

  /// 产品状态(WARMING等) [ CLOSED, MINING, NONE, ONGOING, PENDING, PRE_SUBSCRIBING, SUBSCRIBING, WARMING ]
  String? financeProductStatus;

  /// 目标票数
  int? goalVoteNum;

  /// 组id
  String? groupId;

  /// 项目icon
  String? icon;

  /// 收益/出售 币种
  String? interestCurrency;

  /// 收益/出售 币种ID
  int? interestCurrencyId;

  /// 项目简述
  String? overview;

  /// 项目名称
  String? productName;

  /// 产品类别 [ AIR_DROP, CCP, DEMAND_SAVING, DISCOUNT, HASH_RATE, IDO, LAUNCH_POOL, NONE, POS_STAKING, RATE_CYCLICAL, RATE_PERSISTENT, RUSH, SHARK_FIN, TIME_SAVING, VOTE ]
  String? productType;

  /// 质押列表
  List<MSXStaking>? stakingList;

  /// 总奖励（新币挖矿)
  num? totalReward;

  /// 运行结束时间，时间戳ms
  int? workEndTime;

  /// 开始运行时间，时间戳ms
  int? workStartTime;

  MSXPoolProductVo({
    this.duration,
    this.financeProductStatus,
    this.goalVoteNum,
    this.groupId,
    this.icon,
    this.interestCurrency,
    this.interestCurrencyId,
    this.overview,
    this.productName,
    this.productType,
    this.stakingList,
    this.totalReward,
    this.workEndTime,
    this.workStartTime,
  });

  MSXPoolProductVo.fromJson(Map<String, dynamic> json) {
    duration = json['duration'];
    financeProductStatus = json['financeProductStatus'];
    goalVoteNum = json['goalVoteNum'];
    groupId = json['groupId'];
    icon = json['icon'];
    interestCurrency = json['interestCurrency'];
    interestCurrencyId = json['interestCurrencyId'];
    overview = json['overview'];
    productName = json['productName'];
    productType = json['productType'];
    final stakingListJson = json['stakingList'];
    if (stakingListJson is List) {
      stakingList = stakingListJson.map((e) => MSXStaking.fromJson(e)).toList();
    }
    totalReward = json['totalReward'];
    workEndTime = json['workEndTime'];
    workStartTime = json['workStartTime'];
  }

  MSXJCFinanceProductItem toJCFinanceProductItem() {
    return MSXJCFinanceProductItem(
      groupTag: groupId,
      productCollections: [
        MSXJCProductCollectionsItem(
            category: 'STAKING',
            financialProducts: stakingList
                ?.map((e) => e.toJCFinancialProductsItem())
                .toList()),
      ],
    );
  }
}

/// 产品集
class MSXStaking {
  /// 理财账户
  int? accountId;

  /// 代币分配
  List<MSXAllocation>? allocations;

  /// 参考年化
  List<MSXJCApyListItem>? apyList;

  /// 自动申购
  bool? autoEnable;

  /// 发布状态（true:发布，false:隐藏)
  bool? available;

  /// 横幅
  List<MSXInternationalizedName>? banners;

  /// 基础收益
  num? baseApy;

  /// 产品大类 [ ADVANCED, COMBO, FINANCE, HASH_RATE, IEO, SAVING, SHARK_FIN, SIMPLE_EARN, STAKING ]
  String? category;

  /// 申购条件开关
  bool? conditionSwitch;

  /// 购条件
  List<MSXCondition>? conditions;

  /// 创建时间
  int? createdTime;

  /// 创建人
  String? creator;

  /// 当前价格
  num? currPrice;

  /// 申购 币种
  String? currency;

  /// 申购 币种ID
  int? currencyId;

  /// 申购币种精度，位数
  int? currencyPrecision;

  /// 当前票数
  int? currentVoteNum;

  /// 定制化标签（国际化）
  List<List<MSXInternationalizedName>>? customTags;

  /// 周期
  int? cycle;

  /// 日实际产量
  num? dailyActualOutput;

  /// 日最大产量
  num? dailyMaxOutput;

  /// 日最小产量
  num? dailyMinOutput;

  /// 项目介绍
  List<MSXInternationalizedName>? descriptions;

  /// 项目详情
  List<MSXInternationalizedName>? details;

  /// 期限，单位是天
  int? duration;

  num? ecost;

  /// 允许随时赎回
  bool? enableRedemption;

  /// 云算力：是否质押（false否，true是）
  bool? enableStaking;

  /// 拓展
  MSXJCExternal? stakingExternal;

  /// 补充收益
  List<MSXTripleEx>? externalApy;

  /// 对外售卖数量
  num? externalQuantity;

  /// facebook 地址
  String? facebook;

  /// 产品状态（WARMING等） [ CLOSED, MINING, NONE, ONGOING, PENDING, PRE_SUBSCRIBING, SUBSCRIBING, WARMING ]
  String? financeProductStatus;

  /// 目标票数
  int? goalVoteNum;

  /// 组id
  String? groupId;

  /// 每份算力
  num? hashRatePerShare;

  /// 算力单位
  String? hashRateUnit;

  /// 项目亮点
  List<MSXInternationalizedName>? highlights;

  /// icon
  List<MSXInternationalizedName>? icons;
  int? id;

  /// 个人上限
  num? individualCap;

  /// 收益/出售 币种
  String? interestCurrency;

  /// 收益/出售 币种ID
  int? interestCurrencyId;

  /// 收益复投
  bool? interestReinvest;

  /// 收益模式
  int? interestType;

  /// 发行总量
  num? issueVolume;

  bool? kickOutFlag;

  /// 新手专享
  int? kycType;

  /// 最后一个解锁日期,时间戳ms
  int? lastUnlockTime;

  /// 是否锁仓
  bool? lockSwitch;

  /// 管理费率
  num? managementFee;

  /// 下一个产品ID
  int? nextId;

  /// 新手专享
  bool? noviceExclusive;

  /// 官网地址
  String? officialSite;

  /// 方向 [ CALL, PUT ]
  String? optionSide;

  /// 参与人数
  int? participantNum;

  /// 上一个产品ID
  int? preId;

  /// 进度
  num? process;

  /// 云算力项目名称（国际化）
  List<MSXInternationalizedName>? productNames;

  /// 产品单价/discount单价/vote每票价格
  num? productPrice;

  /// 产品类别 [ AIR_DROP, CCP, DEMAND_SAVING, DISCOUNT, HASH_RATE, IDO, LAUNCH_POOL, NONE, POS_STAKING, RATE_CYCLICAL, RATE_PERSISTENT, RUSH, SHARK_FIN, TIME_SAVING, VOTE ]
  String? productType;

  /// 收益类型 [ GRADING, NORMAL ]
  String? profitType;

  /// 项目时间
  List<MSXProjectTime>? projectTimes;

  /// 数量精度
  int? quantityPrecision;

  /// 续否
  bool? reNew;

  /// 是否被推荐
  bool? recommended;

  /// 规则地址
  String? regulationSite;

  /// 奖励占比
  num? rewardPercent;

  /// 清算价格
  num? settlePrice;

  /// 是否展示数量
  bool? showProcess;

  /// 单笔最大数量
  num? singleMax;

  // minimum: 0
  // exclusiveMinimum: false
  // 单笔最小数量/金额（ieo）
  num? singleMin;

  /// 质押 币种
  String? stakingCurrency;

  /// 质押 币种ID
  int? stakingCurrencyId;

  /// 云算力质押比例
  num? stakingPercent;

  /// 申购结束时间，时间戳ms
  int? subscribeEndTime;

  /// 申购起始时间,时间戳ms
  int? subscribeStartTime;

  /// 已经申购的
  num? subscribed;

  /// 系统标签（ noviceExclusive
  String? systemTag;

  /// 标的
  String? target;

  /// 租户id
  int? tenantId;

  /// 代币币种
  String? token;

  /// 产品总额/产品总量（云算力份数)/实际出售数量（ieo）
  num? totalQuota;

  /// 总奖励（新币挖矿)
  num? totalReward;

  /// twitter 地址
  String? twitter;

  /// 解锁周期
  List<MSXUnlock>? unlocks;

  /// 更新时间
  int? updatedTime;

  /// 更新人
  String? updater;

  /// 理财账户
  int? userId;

  /// 理财账户
  int? userShardingGroup;

  /// 权重
  int? weight;

  /// 白皮书地址
  String? whitePaperSite;

  /// 运行结束时间，时间戳ms
  int? workEndTime;

  /// 开始运行时间，时间戳ms
  int? workStartTime;

  MSXStaking({
    this.accountId,
    this.allocations,
    this.apyList,
    this.autoEnable,
    this.available,
    this.banners,
    this.baseApy,
    this.category,
    this.conditionSwitch,
    this.conditions,
    this.createdTime,
    this.creator,
    this.currPrice,
    this.currency,
    this.currencyId,
    this.currencyPrecision,
    this.currentVoteNum,
    this.customTags,
    this.cycle,
    this.dailyActualOutput,
    this.dailyMaxOutput,
    this.dailyMinOutput,
    this.descriptions,
    this.details,
    this.duration,
    this.ecost,
    this.enableRedemption,
    this.enableStaking,
    this.stakingExternal,
    this.externalApy,
    this.externalQuantity,
    this.facebook,
    this.financeProductStatus,
    this.goalVoteNum,
    this.groupId,
    this.hashRatePerShare,
    this.hashRateUnit,
    this.highlights,
    this.icons,
    this.id,
    this.individualCap,
    this.interestCurrency,
    this.interestCurrencyId,
    this.interestReinvest,
    this.interestType,
    this.issueVolume,
    this.kickOutFlag,
    this.kycType,
    this.lastUnlockTime,
    this.lockSwitch,
    this.managementFee,
    this.nextId,
    this.noviceExclusive,
    this.officialSite,
    this.optionSide,
    this.participantNum,
    this.preId,
    this.process,
    this.productNames,
    this.productPrice,
    this.productType,
    this.profitType,
    this.projectTimes,
    this.quantityPrecision,
    this.reNew,
    this.recommended,
    this.regulationSite,
    this.rewardPercent,
    this.settlePrice,
    this.showProcess,
    this.singleMax,
    this.singleMin,
    this.stakingCurrency,
    this.stakingCurrencyId,
    this.stakingPercent,
    this.subscribeEndTime,
    this.subscribeStartTime,
    this.subscribed,
    this.systemTag,
    this.target,
    this.tenantId,
    this.token,
    this.totalQuota,
    this.totalReward,
    this.twitter,
    this.unlocks,
    this.updatedTime,
    this.updater,
    this.userId,
    this.userShardingGroup,
    this.weight,
    this.whitePaperSite,
    this.workEndTime,
    this.workStartTime,
  });

  MSXStaking.fromJson(Map<String, dynamic> json) {
    accountId = json['accountId'];
    allocations = json['allocations'] == null
        ? []
        : List<MSXAllocation>.from(
            json['allocations']!.map((x) => MSXAllocation.fromJson(x)));
    apyList = json['apyList'] == null
        ? []
        : List<MSXJCApyListItem>.from(
            json['apyList']!.map((x) => MSXJCApyListItem.fromJson(x)));
    autoEnable = json['autoEnable'];
    available = json['available'];
    banners = json['banners'] == null
        ? []
        : List<MSXInternationalizedName>.from(
            json['banners']!.map((x) => MSXInternationalizedName.fromJson(x)));
    baseApy = json['baseApy'];
    category = json['category'];
    conditionSwitch = json['conditionSwitch'];
    conditions = json['conditions'] == null
        ? []
        : List<MSXCondition>.from(
            json['conditions']!.map((x) => MSXCondition.fromJson(x)));
    createdTime = json['createdTime'];
    creator = json['creator'];
    currPrice = json['currPrice'];
    currency = json['currency'];
    currencyId = json['currencyId'];
    currencyPrecision = json['currencyPrecision'];
    currentVoteNum = json['currentVoteNum'];
    customTags = json['customTags'] == null
        ? []
        : List<List<MSXInternationalizedName>>.from(json['customTags']!.map((x) =>
            x == null
                ? []
                : List<MSXInternationalizedName>.from(
                    x!.map((x) => MSXInternationalizedName.fromJson(x)))));
    cycle = json['cycle'];
    dailyActualOutput = json['dailyActualOutput'];
    dailyMaxOutput = json['dailyMaxOutput'];
    dailyMinOutput = json['dailyMinOutput'];
    descriptions = json['descriptions'] == null
        ? []
        : List<MSXInternationalizedName>.from(json['descriptions']!
            .map((x) => MSXInternationalizedName.fromJson(x)));
    details = json['details'] == null
        ? []
        : List<MSXInternationalizedName>.from(
            json['details']!.map((x) => MSXInternationalizedName.fromJson(x)));
    duration = json['duration'];
    ecost = json['ecost'];
    enableRedemption = json['enableRedemption'];
    enableStaking = json['enableStaking'];
    stakingExternal =
        json['external'] == null ? null : MSXJCExternal.fromJson(json['external']);
    externalApy = json['externalApy'] == null
        ? []
        : List<MSXTripleEx>.from(
            json['externalApy']!.map((x) => MSXTripleEx.fromJson(x)));
    externalQuantity = json['externalQuantity'];
    facebook = json['facebook'];
    financeProductStatus = json['financeProductStatus'];
    goalVoteNum = json['goalVoteNum'];
    groupId = json['groupId'];
    hashRatePerShare = json['hashRatePerShare'];
    hashRateUnit = json['hashRateUnit'];
    highlights = json['highlights'] == null
        ? []
        : List<MSXInternationalizedName>.from(
            json['highlights']!.map((x) => MSXInternationalizedName.fromJson(x)));
    icons = json['icons'] == null
        ? []
        : List<MSXInternationalizedName>.from(
            json['icons']!.map((x) => MSXInternationalizedName.fromJson(x)));
    id = json['id'];
    individualCap = json['individualCap'];
    interestCurrency = json['interestCurrency'];
    interestCurrencyId = json['interestCurrencyId'];
    interestReinvest = json['interestReinvest'];
    interestType = json['interestType'];
    issueVolume = json['issueVolume'];
    kickOutFlag = json['kickOutFlag'];
    kycType = json['kycType'];
    lastUnlockTime = json['lastUnlockTime'];
    lockSwitch = json['lockSwitch'];
    managementFee = json['managementFee'];
    nextId = json['nextId'];
    noviceExclusive = json['noviceExclusive'];
    officialSite = json['officialSite'];
    optionSide = json['optionSide'];
    participantNum = json['participantNum'];
    preId = json['preId'];
    process = json['process'];
    productNames = json['productNames'] == null
        ? []
        : List<MSXInternationalizedName>.from(json['productNames']!
            .map((x) => MSXInternationalizedName.fromJson(x)));
    productPrice = json['productPrice'];
    productType = json['productType'];
    profitType = json['profitType'];
    projectTimes = json['projectTimes'] == null
        ? []
        : List<MSXProjectTime>.from(
            json['projectTimes']!.map((x) => MSXProjectTime.fromJson(x)));
    quantityPrecision = json['quantityPrecision'];
    reNew = json['reNew'];
    recommended = json['recommended'];
    regulationSite = json['regulationSite'];
    rewardPercent = json['rewardPercent'];
    settlePrice = json['settlePrice'];
    showProcess = json['showProcess'];
    singleMax = json['singleMax'];
    singleMin = json['singleMin'];
    stakingCurrency = json['stakingCurrency'];
    stakingCurrencyId = json['stakingCurrencyId'];
    stakingPercent = json['stakingPercent'];
    subscribeEndTime = json['subscribeEndTime'];
    subscribeStartTime = json['subscribeStartTime'];
    subscribed = json['subscribed'];
    systemTag = json['systemTag'];
    target = json['target'];
    tenantId = json['tenantId'];
    token = json['token'];
    totalQuota = json['totalQuota'];
    totalReward = json['totalReward'];
    twitter = json['twitter'];
    unlocks = json['unlocks'] == null
        ? []
        : List<MSXUnlock>.from(json['unlocks']!.map((x) => MSXUnlock.fromJson(x)));
    updatedTime = json['updatedTime'];
    updater = json['updater'];
    userId = json['userId'];
    userShardingGroup = json['userShardingGroup'];
    weight = json['weight'];
    whitePaperSite = json['whitePaperSite'];
    workEndTime = json['workEndTime'];
    workStartTime = json['workStartTime'];
  }

  MSXJCFinancialProductsItem toJCFinancialProductsItem() {
    return MSXJCFinancialProductsItem(
      accountId: accountId?.toString(),
      apyList: apyList,
      autoEnable: autoEnable,
      available: available,
      banners: banners?.map((e) => e.toJCCustomTagsItem()).toList(),
      cycle: cycle,
      category: category,
      createdTime: createdTime,
      creator: creator,
      currency: currency,
      currencyId: currencyId,
      currencyPrecision: currencyPrecision,
      customTags: customTags
          ?.map((e) => e.map((e) => e.toJCCustomTagsItem()).toList())
          .toList(),
      dailyActualOutput: dailyActualOutput?.toString(),
      dailyMaxOutput: dailyMaxOutput?.toString(),
      dailyMinOutput: dailyMinOutput?.toString(),
      duration: duration,
      ecost: ecost?.toString(),
      enableRedemption: enableRedemption,
      enableStaking: enableStaking,
      external: stakingExternal,
      financeProductStatus: financeProductStatus,
      groupId: groupId,
      hashRatePerShare: hashRatePerShare?.toString(),
      hashRateUnit: hashRateUnit,
      id: id,
      individualCap: individualCap?.toString(),
      interestCurrency: interestCurrency,
      interestCurrencyId: interestCurrencyId,
      interestReinvest: interestReinvest,
      managementFee: managementFee?.toString(),
      noviceExclusive: noviceExclusive,
      officialSite: officialSite,
      productNames: productNames?.map((e) => e.toJCCustomTagsItem()).toList(),
      productPrice: productPrice?.toString(),
      productType: productType,
      profitType: profitType,
      recommended: recommended,
      regulationSite: regulationSite,
      rewardPercent: rewardPercent?.toString(),
      singleMax: singleMax?.toString(),
      singleMin: singleMin?.toString(),
      stakingCurrency: stakingCurrency,
      stakingCurrencyId: stakingCurrencyId,
      stakingPercent: stakingPercent?.toString(),
      subscribeEndTime: subscribeEndTime,
      subscribeStartTime: subscribeStartTime,
      subscribed: subscribed?.toString(),
      systemTag: systemTag,
      tenantId: tenantId?.toString(),
      totalQuota: totalQuota?.toString(),
      totalReward: totalReward?.toString(),
      updatedTime: updatedTime?.toString(),
      updater: updater,
      userId: userId?.toString(),
      userShardingGroup: userShardingGroup,
      weight: weight,
      whitePaperSite: whitePaperSite,
      workEndTime: workEndTime,
      workStartTime: workStartTime,
    );
  }
}

/// 代币分配
class MSXAllocation {
  // 百分比
  num? usePercent;

  // 用途
  List<MSXInternationalizedName>? uses;

  MSXAllocation({
    this.usePercent,
    this.uses,
  });

  MSXAllocation.fromJson(Map<String, dynamic> json) {
    usePercent = json['usePercent'];
    final usesList = json['uses'];
    if (usesList is List) {
      uses = usesList.map((e) => MSXInternationalizedName.fromJson(e)).toList();
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'usePercent': usePercent,
      'uses': uses?.map((e) => e.toJson()).toList(),
    };
  }
}

/// 条件
class MSXCondition {
  MSXCondition({
    this.assetLimits,
    this.key,
    this.name,
    this.value,
  });

  /// 资产限制
  final List<MSXAssetLimit>? assetLimits;

  /// 标的
  final int? key;

  /// key描述/币种名称
  final String? name;

  /// 值
  final String? value;

  factory MSXCondition.fromJson(Map<String, dynamic> json) {
    return MSXCondition(
      assetLimits: json['assetLimits'] == null
          ? []
          : List<MSXAssetLimit>.from(
              json['assetLimits']!.map((x) => MSXAssetLimit.fromJson(x))),
      key: json['key'],
      name: json['name'],
      value: json['value'],
    );
  }
}

/// 资产限制
class MSXAssetLimit {
  MSXAssetLimit({
    this.and,
    this.currencyAmounts,
    this.isSatisfy,
    this.subscribeQuantity,
  });

  /// 条件连接是否为and
  final bool? and;

  /// 条件
  final List<MSXTripleEx>? currencyAmounts;

  /// 是否满足
  final bool? isSatisfy;

  /// 可申购数量
  final num? subscribeQuantity;

  factory MSXAssetLimit.fromJson(Map<String, dynamic> json) {
    return MSXAssetLimit(
      and: json['and'],
      currencyAmounts: json['currencyAmounts'] == null
          ? []
          : List<MSXTripleEx>.from(
              json['currencyAmounts']!.map((x) => MSXTripleEx.fromJson(x))),
      isSatisfy: json['isSatisfy'],
      subscribeQuantity: json['subscribeQuantity'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'and': and,
      'currencyAmounts': currencyAmounts?.map((e) => e.toJson()).toList(),
      'isSatisfy': isSatisfy,
      'subscribeQuantity': subscribeQuantity,
    };
  }
}

/// 拓展字段
class MSXTripleEx {
  MSXTripleEx({
    this.key,
    this.name,
    this.value,
  });

  final String? key;
  final String? name;
  final String? value;

  factory MSXTripleEx.fromJson(Map<String, dynamic> json) {
    return MSXTripleEx(
      key: json['key'].toString(),
      name: json['name'],
      value: json['value'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'name': name,
      'value': value,
    };
  }
}

/// 项目时间
class MSXProjectTime {
  MSXProjectTime({
    this.hour,
    this.min,
    this.second,
    this.timeType,
    this.week,
  });

  final int? hour;
  final int? min;
  final int? second;

  /// [ PUSH_TIME, SUBSCRIBE_END_TIME, SUBSCRIBE_START_TIME, WORK_START_TIME ]
  final String? timeType;
  final int? week;

  factory MSXProjectTime.fromJson(Map<String, dynamic> json) {
    return MSXProjectTime(
      hour: json['hour'],
      min: json['min'],
      second: json['second'],
      timeType: json['timeType'],
      week: json['week'],
    );
  }
}

// 国家化名称
class MSXInternationalizedName {
  // 语言
  String? language;

  // 名称
  String? name;

  MSXInternationalizedName({
    this.language,
    this.name,
  });

  MSXInternationalizedName.fromJson(Map<String, dynamic> json) {
    language = json['language'];
    name = json['name'];
  }

  Map<String, dynamic> toJson() {
    return {
      'language': language,
      'name': name,
    };
  }

  MSXJCCustomTagsItem toJCCustomTagsItem() {
    return MSXJCCustomTagsItem(
      language: language,
      name: name,
    );
  }
}
