import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_model/msx_shark_fin_model.dart';

export 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_extension.dart';

class MSXApyList {
  double level;
  double annualized;

  MSXApyList({
    required this.level,
    required this.annualized,
  });

  factory MSXApyList.fromMap(Map<String, dynamic> map) {
    return MSXApyList(
      level: double.tryParse('${map['level']}') ?? 0.0,
      annualized: double.tryParse('${map['annualized']}') ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'level': level,
      'annualized': annualized,
    };
  }
}

///MSXCondition，条件
class MSXCondition {
  int key;
  ///key描述/币种名称
  String name;
  String value;
  MSXCondition({
    required this.key,
    required this.name,
    required this.value,
  });

  factory MSXCondition.fromMap(Map<String, dynamic> map) {
    return MSXCondition(
      key: int.tryParse('${map['key']}') ?? 0,
      name: map['name'] ?? '',
      value: map['value'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'key': key,
      'name': name,
      'value': value,
    };
  }
}

class MSXFinanceProductGroup {
  String groupTag;
  List<MSXProductCollection> productCollections;

  MSXFinanceProductGroup({
    required this.groupTag,
    required this.productCollections,
  });

  factory MSXFinanceProductGroup.fromMap(Map<String, dynamic> map) {
    return MSXFinanceProductGroup(
      groupTag: map['groupTag'] ?? '',
      productCollections:
          List<MSXProductCollection>.from(map['productCollections']?.map((x) => MSXProductCollection.fromMap(x))),
    );
  }

  bool get isNoProduct {
    MSXFinancialProduct? product;
    for (var element in productCollections) {
      if (product != null) break;
      for (var e in element.financialProducts) {
        if (product != null) break;
        product = e;
      }
    }
    return product == null;
  }

  Map<String, dynamic> toMap() {
    return {
      'groupTag': groupTag,
      'productCollections': productCollections.map((x) => x.toMap()).toList(),
    };
  }
}

class MSXFinancialProduct {
  int id;
  int tenantId;
  String productType;
  int accountId;
  int userId;
  int userShardingGroup;
  int interestCurrencyId;
  String interestCurrency;
  bool interestReinvest;
  num interestType; //新增, 数字 0-每日派息， 1-复投，2 到期派息。
  int currencyId;
  String currency;
  String target;
  String optionSide;
  bool kickOutFlag;
  num baseApy;
  List<MSXSharkDetailApy>? externalApy;
  num currencyPrecision;
  num totalQuota;
  num individualCap;
  num singleMin;
  num singleMax;
  String profitType;
  List<MSXApyList>? apyList;
  String systemTag;
  bool available;
  bool autoEnable;
  num duration;
  bool? noviceExclusive;
  num subscribeStartTime;
  num subscribeEndTime;
  num workStartTime;
  String financeProductStatus;
  num totalReward;
  num rewardPercent;
  String? officialSite;
  String? whitePaperSite;
  String? regulationSite;
  dynamic enableRedemption;
  String? groupId;
  // List<CustomTag>? productNames;
  num productPrice;
  bool? enableStaking;
  dynamic stakingPercent;
  num hashRatePerShare;
  String? hashRateUnit;
  num managementFee;
  num dailyMinOutput;
  num dailyMaxOutput;
  num dailyActualOutput;
  dynamic stakingCurrencyId;
  dynamic stakingCurrency;
  String category;
  bool recommended;
  num weight;
  // List<List<CustomTag>> customTags;
  String creator;
  num createdTime;
  String updater;
  num updatedTime;
  double subscribed;
  num workEndTime;
  List<MSXProductName>? productNames;

  ///申购条件
  List<MSXCondition>? conditions;
  ///申购条件开关
  bool conditionSwitch;
  /// KYC等级
  num kycType;
  // 当前价格
  num currPrice;
  // 结算价格
  num settlePrice;

  MSXFinancialProduct({
    required this.id,
    required this.tenantId,
    required this.productType,
    required this.accountId,
    required this.userId,
    required this.userShardingGroup,
    required this.interestCurrencyId,
    required this.interestCurrency,
    required this.interestReinvest,
    required this.interestType,
    required this.currencyId,
    required this.currency,
    required this.target,
    required this.optionSide,
    required this.kickOutFlag,
    required this.baseApy,
    this.externalApy,
    required this.currencyPrecision,
    required this.totalQuota,
    required this.individualCap,
    required this.singleMin,
    required this.singleMax,
    required this.profitType,
    this.apyList,
    required this.systemTag,
    required this.available,
    required this.autoEnable,
    required this.duration,
    this.noviceExclusive,
    required this.subscribeStartTime,
    required this.subscribeEndTime,
    required this.workStartTime,
    required this.financeProductStatus,
    required this.totalReward,
    required this.rewardPercent,
    this.officialSite,
    this.whitePaperSite,
    this.regulationSite,
    required this.enableRedemption,
    this.groupId,
    required this.productPrice,
    this.enableStaking,
    required this.stakingPercent,
    required this.hashRatePerShare,
    this.hashRateUnit,
    required this.managementFee,
    required this.dailyMinOutput,
    required this.dailyMaxOutput,
    required this.dailyActualOutput,
    required this.stakingCurrencyId,
    required this.stakingCurrency,
    required this.category,
    required this.recommended,
    required this.weight,
    required this.creator,
    required this.createdTime,
    required this.updater,
    required this.updatedTime,
    required this.subscribed,
    required this.workEndTime,
    required this.productNames,
    required this.conditions,
    required this.conditionSwitch,
    required this.kycType,
    required this.currPrice,
    required this.settlePrice,
  });

  factory MSXFinancialProduct.fromMap(Map<String, dynamic> map) {
    return MSXFinancialProduct(
      id: int.tryParse('${map['id']}') ?? 0,
      tenantId: int.tryParse('${map['tenantId']}') ?? 0,
      productType: map['productType'] ?? '',
      accountId: int.tryParse('${map['accountId']}') ?? 0,
      userId: int.tryParse('${map['userId']}') ?? 0,
      userShardingGroup: int.tryParse('${map['userShardingGroup']}') ?? 0,
      interestCurrencyId: int.tryParse('${map['interestCurrencyId']}') ?? 0,
      interestCurrency: map['interestCurrency'] ?? '',
      interestReinvest: map['interestReinvest'] ?? false,
      interestType: num.tryParse('${map['interestType']}') ?? 0,
      currencyId: int.tryParse('${map['currencyId']}') ?? 0,
      currency: map['currency'] ?? '',
      target: map['target'] ?? '',
      optionSide: map['optionSide'] ?? '',
      kickOutFlag: map['kickOutFlag'] ?? false,
      baseApy: num.tryParse('${map['baseApy']}') ?? 0,
      externalApy: map['externalApy'] != null ? List<MSXSharkDetailApy>.from(map['externalApy']?.map((x) => MSXSharkDetailApy.fromMap(x))) : null,
      currencyPrecision: num.tryParse('${map['currencyPrecision']}') ?? 0,
      totalQuota: num.tryParse('${map['totalQuota']}') ?? 0,
      individualCap: num.tryParse('${map['individualCap']}') ?? 0,
      singleMin: num.tryParse('${map['singleMin']}') ?? 0,
      singleMax: num.tryParse('${map['singleMax']}') ?? 0,
      profitType: map['profitType'] ?? '',
      apyList: map['apyList'] != null ? List<MSXApyList>.from(map['apyList']?.map((x) => MSXApyList.fromMap(x))) : null,
      systemTag: map['systemTag'] ?? '',
      available: map['available'] ?? false,
      autoEnable: map['autoEnable'] ?? false,
      duration: num.tryParse('${map['duration']}') ?? 0,
      noviceExclusive: map['noviceExclusive'],
      subscribeStartTime: num.tryParse('${map['subscribeStartTime']}') ?? 0,
      subscribeEndTime: num.tryParse('${map['subscribeEndTime']}') ?? 0,
      workStartTime: num.tryParse('${map['workStartTime']}') ?? 0,
      financeProductStatus: map['financeProductStatus'] ?? '',
      totalReward: num.tryParse('${map['totalReward']}') ?? 0,
      rewardPercent: num.tryParse('${map['rewardPercent']}') ?? 0,
      officialSite: map['officialSite'],
      whitePaperSite: map['whitePaperSite'],
      regulationSite: map['regulationSite'],
      enableRedemption: map['enableRedemption'],
      groupId: map['groupId'],
      productPrice: num.tryParse('${map['productPrice']}') ?? 0,
      enableStaking: map['enableStaking'],
      stakingPercent: map['stakingPercent'],
      hashRatePerShare: num.tryParse('${map['hashRatePerShare']}') ?? 0,
      hashRateUnit: map['hashRateUnit'],
      managementFee: num.tryParse('${map['managementFee']}') ?? 0,
      dailyMinOutput: num.tryParse('${map['dailyMinOutput']}') ?? 0,
      dailyMaxOutput: num.tryParse('${map['dailyMaxOutput']}') ?? 0,
      dailyActualOutput: num.tryParse('${map['dailyActualOutput']}') ?? 0,
      stakingCurrencyId: map['stakingCurrencyId'],
      stakingCurrency: map['stakingCurrency'],
      category: map['category'] ?? '',
      recommended: map['recommended'] ?? false,
      weight: num.tryParse('${map['weight']}') ?? 0,
      creator: map['creator'] ?? '',
      createdTime: num.tryParse('${map['createdTime']}') ?? 0,
      updater: map['updater'] ?? '',
      updatedTime: num.tryParse('${map['updatedTime']}') ?? 0,
      subscribed: double.tryParse('${map['subscribed']}') ?? 0.0,
      workEndTime: num.tryParse('${map['workEndTime']}') ?? 0,
      productNames: map['productNames'] != null ? List<MSXProductName>.from(map['productNames']?.map((x) => MSXProductName.fromMap(x))) : null,
      conditions: map['conditions'] != null ? List<MSXCondition>.from(map['conditions']?.map((x) => MSXCondition.fromMap(x))) : null,
      conditionSwitch: map['conditionSwitch'] ?? false,
      kycType: num.tryParse('${map['kycType']}') ?? 0,
      currPrice: num.tryParse('${map['currPrice']}') ?? 0,
      settlePrice: num.tryParse('${map['settlePrice']}') ?? 0,
    );
  }

  MSXFinancialProduct copyWith({
    int? id,
    int? tenantId,
    String? productType,
    int? accountId,
    int? userId,
    int? userShardingGroup,
    int? interestCurrencyId,
    String? interestCurrency,
    bool? interestReinvest,
    num? interestType,
    int? currencyId,
    String? currency,
    String? target,
    String? optionSide,
    bool? kickOutFlag,
    num? baseApy,
    List<MSXSharkDetailApy>? externalApy,
    num? currencyPrecision,
    num? totalQuota,
    num? individualCap,
    num? singleMin,
    num? singleMax,
    String? profitType,
    List<MSXApyList>? apyList,
    String? systemTag,
    bool? available,
    bool? autoEnable,
    num? duration,
    bool? noviceExclusive,
    num? subscribeStartTime,
    num? subscribeEndTime,
    num? workStartTime,
    String? financeProductStatus,
    num? totalReward,
    num? rewardPercent,
    String? officialSite,
    String? whitePaperSite,
    String? regulationSite,
    dynamic enableRedemption,
    String? groupId,
    num? productPrice,
    bool? enableStaking,
    dynamic stakingPercent,
    num? hashRatePerShare,
    String? hashRateUnit,
    num? managementFee,
    num? dailyMinOutput,
    num? dailyMaxOutput,
    num? dailyActualOutput,
    dynamic stakingCurrencyId,
    dynamic stakingCurrency,
    String? category,
    bool? recommended,
    num? weight,
    String? creator,
    num? createdTime,
    String? updater,
    num? updatedTime,
    double? subscribed,
    num? workEndTime,
    List<MSXProductName>? productNames,
    List<MSXCondition>? conditions,
    bool? conditionSwitch,
    num? kycType,
    num? currPrice,
    num? settlePrice,
  }) {
    return MSXFinancialProduct(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      productType: productType ?? this.productType,
      accountId: accountId ?? this.accountId,
      userId: userId ?? this.userId,
      userShardingGroup: userShardingGroup ?? this.userShardingGroup,
      interestCurrencyId: interestCurrencyId ?? this.interestCurrencyId,
      interestCurrency: interestCurrency ?? this.interestCurrency,
      interestReinvest: interestReinvest ?? this.interestReinvest,
      interestType: interestType ?? this.interestType,
      currencyId: currencyId ?? this.currencyId,
      currency: currency ?? this.currency,
      target: target ?? this.target,
      optionSide: optionSide ?? this.optionSide,
      kickOutFlag: kickOutFlag ?? this.kickOutFlag,
      baseApy: baseApy ?? this.baseApy,
      externalApy: externalApy ?? this.externalApy,
      currencyPrecision: currencyPrecision ?? this.currencyPrecision,
      totalQuota: totalQuota ?? this.totalQuota,
      individualCap: individualCap ?? this.individualCap,
      singleMin: singleMin ?? this.singleMin,
      singleMax: singleMax ?? this.singleMax,
      profitType: profitType ?? this.profitType,
      apyList: apyList ?? this.apyList,
      systemTag: systemTag ?? this.systemTag,
      available: available ?? this.available,
      autoEnable: autoEnable ?? this.autoEnable,
      duration: duration ?? this.duration,
      noviceExclusive: noviceExclusive ?? this.noviceExclusive,
      subscribeStartTime: subscribeStartTime ?? this.subscribeStartTime,
      subscribeEndTime: subscribeEndTime ?? this.subscribeEndTime,
      workStartTime: workStartTime ?? this.workStartTime,
      financeProductStatus: financeProductStatus ?? this.financeProductStatus,
      totalReward: totalReward ?? this.totalReward,
      rewardPercent: rewardPercent ?? this.rewardPercent,
      officialSite: officialSite ?? this.officialSite,
      whitePaperSite: whitePaperSite ?? this.whitePaperSite,
      regulationSite: regulationSite ?? this.regulationSite,
      enableRedemption: enableRedemption ?? this.enableRedemption,
      groupId: groupId ?? this.groupId,
      productPrice: productPrice ?? this.productPrice,
      enableStaking: enableStaking ?? this.enableStaking,
      stakingPercent: stakingPercent ?? this.stakingPercent,
      hashRatePerShare: hashRatePerShare ?? this.hashRatePerShare,
      hashRateUnit: hashRateUnit ?? this.hashRateUnit,
      managementFee: managementFee ?? this.managementFee,
      dailyMinOutput: dailyMinOutput ?? this.dailyMinOutput,
      dailyMaxOutput: dailyMaxOutput ?? this.dailyMaxOutput,
      dailyActualOutput: dailyActualOutput ?? this.dailyActualOutput,
      stakingCurrencyId: stakingCurrencyId ?? this.stakingCurrencyId,
      stakingCurrency: stakingCurrency ?? this.stakingCurrency,
      category: category ?? this.category,
      recommended: recommended ?? this.recommended,
      weight: weight ?? this.weight,
      creator: creator ?? this.creator,
      createdTime: createdTime ?? this.createdTime,
      updater: updater ?? this.updater,
      updatedTime: updatedTime ?? this.updatedTime,
      subscribed: subscribed ?? this.subscribed,
      workEndTime: workEndTime ?? this.workEndTime,
      productNames: productNames ?? this.productNames,
      conditions: conditions ?? this.conditions,
      conditionSwitch: conditionSwitch ?? this.conditionSwitch,
      kycType: kycType ?? this.kycType,
      currPrice: currPrice ?? this.currPrice,
      settlePrice: settlePrice ?? this.settlePrice,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tenantId': tenantId,
      'productType': productType,
      'accountId': accountId,
      'userId': userId,
      'userShardingGroup': userShardingGroup,
      'interestCurrencyId': interestCurrencyId,
      'interestCurrency': interestCurrency,
      'interestReinvest': interestReinvest,
      'interestType': interestType,
      'currencyId': currencyId,
      'currency': currency,
      'target': target,
      'optionSide': optionSide,
      'kickOutFlag': kickOutFlag,
      'baseApy': baseApy,
      'externalApy': externalApy?.map((x) => x.toMap()).toList(),
      'currencyPrecision': currencyPrecision,
      'totalQuota': totalQuota,
      'individualCap': individualCap,
      'singleMin': singleMin,
      'singleMax': singleMax,
      'profitType': profitType,
      'apyList': apyList?.map((x) => x.toMap()).toList(),
      'systemTag': systemTag,
      'available': available,
      'autoEnable': autoEnable,
      'duration': duration,
      'noviceExclusive': noviceExclusive,
      'subscribeStartTime': subscribeStartTime,
      'subscribeEndTime': subscribeEndTime,
      'workStartTime': workStartTime,
      'financeProductStatus': financeProductStatus,
      'totalReward': totalReward,
      'rewardPercent': rewardPercent,
      'officialSite': officialSite,
      'whitePaperSite': whitePaperSite,
      'regulationSite': regulationSite,
      'enableRedemption': enableRedemption,
      'groupId': groupId,
      'productPrice': productPrice,
      'enableStaking': enableStaking,
      'stakingPercent': stakingPercent,
      'hashRatePerShare': hashRatePerShare,
      'hashRateUnit': hashRateUnit,
      'managementFee': managementFee,
      'dailyMinOutput': dailyMinOutput,
      'dailyMaxOutput': dailyMaxOutput,
      'dailyActualOutput': dailyActualOutput,
      'stakingCurrencyId': stakingCurrencyId,
      'stakingCurrency': stakingCurrency,
      'category': category,
      'recommended': recommended,
      'weight': weight,
      'creator': creator,
      'createdTime': createdTime,
      'updater': updater,
      'updatedTime': updatedTime,
      'subscribed': subscribed,
      'workEndTime': workEndTime,
      'productNames': productNames?.map((x) => x.toMap()).toList(),
      'conditions': conditions?.map((x) => x.toMap()).toList(),
      'conditionSwitch': conditionSwitch,
      'kycType': kycType,
      'currPrice': currPrice,
      'settlePrice': settlePrice,
    };
  }

  @override
  String toString() {
    return 'MSXFinancialProduct(id: $id, tenantId: $tenantId, productType: $productType, accountId: $accountId, userId: $userId, userShardingGroup: $userShardingGroup, interestCurrencyId: $interestCurrencyId, interestCurrency: $interestCurrency, interestReinvest: $interestReinvest, currencyId: $currencyId, currency: $currency, currencyPrecision: $currencyPrecision, totalQuota: $totalQuota, individualCap: $individualCap, singleMin: $singleMin, singleMax: $singleMax, profitType: $profitType, apyList: $apyList, systemTag: $systemTag, available: $available, autoEnable: $autoEnable, duration: $duration, noviceExclusive: $noviceExclusive, subscribeStartTime: $subscribeStartTime, subscribeEndTime: $subscribeEndTime, workStartTime: $workStartTime, financeProductStatus: $financeProductStatus, totalReward: $totalReward, rewardPercent: $rewardPercent, officialSite: $officialSite, whitePaperSite: $whitePaperSite, regulationSite: $regulationSite, enableRedemption: $enableRedemption, groupId: $groupId, productPrice: $productPrice, enableStaking: $enableStaking, stakingPercent: $stakingPercent, hashRatePerShare: $hashRatePerShare, hashRateUnit: $hashRateUnit, managementFee: $managementFee, dailyMinOutput: $dailyMinOutput, dailyMaxOutput: $dailyMaxOutput, dailyActualOutput: $dailyActualOutput, stakingCurrencyId: $stakingCurrencyId, stakingCurrency: $stakingCurrency, category: $category, recommended: $recommended, weight: $weight, creator: $creator, createdTime: $createdTime, updater: $updater, updatedTime: $updatedTime, subscribed: $subscribed, workEndTime: $workEndTime, productNames: $productNames, conditions: $conditions, conditionSwitch: $conditionSwitch)';
  }
}

class MSXProductCollection {
  String category;
  List<MSXFinancialProduct> financialProducts;

  MSXProductCollection({
    required this.category,
    required this.financialProducts,
  });

  factory MSXProductCollection.fromMap(Map<String, dynamic> map) {
    return MSXProductCollection(
      category: map['category'] ?? '',
      financialProducts: List<MSXFinancialProduct>.from(map['financialProducts']?.map((x) => MSXFinancialProduct.fromMap(x))),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'financialProducts': financialProducts.map((x) => x.toMap()).toList(),
    };
  }
}

class MSXProductName {
  final String language;
  final String name;

  MSXProductName({
    required this.language,
    required this.name,
  });

  factory MSXProductName.fromMap(Map<String, dynamic> map) {
    return MSXProductName(
      language: map['language'] ?? '',
      name: map['name'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'language': language,
      'name': name,
    };
  }
}
