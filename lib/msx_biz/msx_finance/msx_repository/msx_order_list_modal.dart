/* 
// Example Usage
Map<String, dynamic> map = jsonDecode(<myJSONString>);
var myRootNode = Root.fromJson(map);
*/
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_enum.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXApy {
  num? annualized;
  num? level;

  static String apyListToStringShow(List<MSXApy> apys) {
    if (apys.isEmpty) {
      return "";
    } else if (apys.length == 1) {
      final value = apys[0].annualized?.toString().decimal.scaleString(digits: 2);
      return "$value%";
    } else {
      final list = apys.map((e) => e.annualized?.toDouble() ?? 0).toList();
      final min = list.min.toString().decimal.scaleString(digits: 2);
      final max = list.max.toString().decimal.scaleString(digits: 2);
      var str = "$min%";
      str = "$str~$max%";
      return str;
    }
  }

  static String apyListToStringShowDesc(
      List<MSXApy> apys, String currency, BuildContext context) {
    if (apys.isEmpty) {
      return "";
    }
    var str = "";
    num lastLevelV = 0;
    for (int i = 0; i < (apys.length); i++) {
      final apy = apys[i];
      var curLevelV = apy.level ?? 0;
      var level = ((apy.level ?? 0) < 0)
          ? ">$lastLevelV"
          : "$lastLevelV - $curLevelV";
      str += "${context.l10n().finance_level} ${i+1}: $level $currency --> ${apy.annualized?.toString().decimal.scaleString(digits: 2)}%";
      lastLevelV = curLevelV;
      str += "\n";
    }
    return str;
  }

  ///
  /// 新币挖矿 参考年化计算
  /// 新币挖矿
// 分币种池未有申购或全部赎回时，
//
// 池子参考收益率 =（池子总收益*收益币种价格*365）/池子已申购总量*申购币种价格*质押期限）
// (990*2000.27000000*365)/(100*26507.146914512828937285*3)
  static double apyListToStringLaunchPool(
    double interestCurrencyPrice,
    double redeemCurrencyPrice,
    double subscribed, // 池子已申购总量
    double poolReward, //池子总收益
    int duration, // 持仓时间 单位 天
  ) {
    final b = subscribed * redeemCurrencyPrice * duration;
    if (b <= 0) {
      return 0;
    }
    // 100*1*365/(37395*3*1)
    return ((poolReward * interestCurrencyPrice * 365) / b);
  }

  MSXApy({this.annualized, this.level});

  MSXApy.fromJson(Map<String, dynamic> json) {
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

class MSXOrderItem {
  String? amount;
  List<MSXApy?>? apy;
  num? arrivalTime;
  String? currency;
  num? duration;
  String? financeOrderStatus;
  String? financeOrderType;
  String? interestCurrency;
  String? productName;
  String? productPrice;
  String? profitType;
  num? stakingAmount;
  String? stakingCurrency;
  num? startTime;
  num? finalApy; //最终年化
  // 主挖矿币种
  String? mainCurrency;
  // 是否为多种收益币种
  bool? isMultiInterest;

  dynamic penalty; //罚息

  MSXOrderItem({
    this.amount,
    this.apy,
    this.arrivalTime,
    this.currency,
    this.duration,
    this.financeOrderStatus,
    this.financeOrderType,
    this.interestCurrency,
    this.productName,
    this.productPrice,
    this.profitType,
    this.stakingAmount,
    this.stakingCurrency,
    this.startTime,
    this.finalApy,
    this.mainCurrency,
    this.isMultiInterest,
    this.penalty,
  });

  MSXOrderItem.fromJson(Map<String, dynamic> json) {
    amount = json['amount'];
    if (json['apy'] != null) {
      apy = <MSXApy>[];
      json['apy'].forEach((v) {
        apy!.add(MSXApy.fromJson(v));
      });
    }
    arrivalTime = json['arrivalTime'];
    currency = json['currency'];
    duration = json['duration'];
    financeOrderStatus = json['financeOrderStatus'];
    financeOrderType = json['financeOrderType'];
    penalty = json['penalty'];
    interestCurrency = json['interestCurrency'];
    productName = json['productName'];
    productPrice = json['productPrice'];
    profitType = json['profitType'];
    stakingAmount = json['stakingAmount'];
    stakingCurrency = json['stakingCurrency'];
    startTime = json['startTime'];
    finalApy = json['finalApy'];
    mainCurrency = json['mainCurrency'];
    isMultiInterest = json['isMultiInterest'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['amount'] = amount;
    data['apy'] = apy?.map((v) => v?.toJson()).toList();
    data['arrivalTime'] = arrivalTime;
    data['currency'] = currency;
    data['duration'] = duration;
    data['financeOrderStatus'] = financeOrderStatus;
    data['financeOrderType'] = financeOrderType;
    data['penalty'] = penalty;
    data['interestCurrency'] = interestCurrency;
    data['productName'] = productName;
    data['productPrice'] = productPrice;
    data['profitType'] = profitType;
    data['stakingAmount'] = stakingAmount;
    data['stakingCurrency'] = stakingCurrency;
    data['startTime'] = startTime;
    data['finalApy'] = finalApy;
    data['mainCurrency'] = mainCurrency;
    data['isMultiInterest'] = isMultiInterest;
    return data;
  }
}

class MSXOrderListResp {
  bool? hasNext;
  bool? hasPrev;
  List<MSXOrderItem>? items;

  MSXOrderListResp({this.hasNext, this.hasPrev, this.items});

  MSXOrderListResp.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXOrderItem>[];
      json['items'].forEach((v) {
        items!.add(MSXOrderItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items != null ? items!.map((v) => v.toJson()).toList() : [];
    return data;
  }
}

class MSXFinancialPositionProductResp {

  String? category;
  String? productType;
  String? amount;
  List<MSXFinancialPositionItem>? positionList;

  MSXFinancialPositionProductResp({
    this.category,
    this.productType,
    this.amount,
    this.positionList
  });

  MSXFinancialPositionProductResp.fromJson(Map<String, dynamic> json) {
    category = json['category'];
    productType = json['productType'];
    amount = json['amount'];
    positionList = <MSXFinancialPositionItem>[];
    if (json['positionList'] != null) {
      json['positionList'].forEach((v) {
        positionList!.add(MSXFinancialPositionItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['category'] = category;
    data['productType'] = productType;
    data['amount'] = amount;
    data['positionList'] = positionList?.map((v) => v.toJson()).toList();
    return data;
  }
}

class MSXFinancialPositionCurrencyResp {
  String? currency;
  String? amount;
  List<MSXFinancialPositionItem>? positionList;

  MSXFinancialPositionCurrencyResp({
    this.currency,
    this.amount,
    this.positionList
  });

  MSXFinancialPositionCurrencyResp.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    amount = json['amount'];
    positionList = <MSXFinancialPositionItem>[];
    if (json['positionList'] != null) {
      json['positionList'].forEach((v) {
        positionList!.add(MSXFinancialPositionItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['currency'] = currency;
    data['amount'] = amount;
    data['positionList'] = positionList?.map((v) => v.toJson()).toList();
    return data;
  }
}

// swagger 文档
//http://app-doc.jc-qa.com/ryzen/ryzen-biz-balance/swagger-ui/index.html#/%E7%90%86%E8%B4%A2%E8%B5%84%E9%87%91%2C%E6%8C%81%E4%BB%93%EF%BC%8C%E8%AE%A2%E5%8D%95/queryPositionInCurrencyUsingGET
class MSXFinancialPositionItem {
  String? positionId;
  String? currency;
  String? category;
  String? productType;
  num? duration;
  String? amount;
  List<MSXApy>? apyList;
  String? accInterest;
  String? interestCurrency;
  num? poolReward;
  num? poolAmount;
  String? subscribed;
  String? productName;
  String? systemTag;
  num? currencyPrecision;
  ///基础年化
  num? baseApy;
  ///高收益区间最大年化
  num? maxApy;
  ///高收益区间最大价格
  num? maxPrice;
  ///高收益区间最小年化
  num? minApy;
  ///高收益区间最小价格
  num? minPrice;
  ///方向
  String? optionSide;
  ///标的币种
  String? target;
  // 收益币种
  List<MSXJCInterestCurrency?>? interestCurrencies;
  // 是否为多种收益币种
  bool? isMultiInterest;
  // 昨日收益
  List<MSXJCInterestCurrency?>? profitYesterdayMulti;
  // 累计收益
  List<MSXJCInterestCurrency?>? totalProfitMulti;
  // 返佣收益
  String? increaseRate;

  // launchpool 年化收益增加字段
  String? totalReward;
  String? rewardPercent;
  String? issuePrice;
  String? totalQuota;



  MSXFinancialPositionItem({
    this.positionId,
    this.currency,
    this.category,
    this.productType,
    this.duration,
    this.amount,
    this.apyList,
    this.accInterest,
    this.interestCurrency,
    this.poolReward,
    this.poolAmount,
    this.subscribed,
    this.productName,
    this.systemTag,
    this.currencyPrecision,
    this.baseApy,
    this.maxApy,
    this.maxPrice,
    this.minApy,
    this.minPrice,
    this.optionSide,
    this.target,
    this.interestCurrencies,
    this.isMultiInterest,
    this.profitYesterdayMulti,
    this.totalProfitMulti,
    this.increaseRate,
    this.totalReward,
    this.rewardPercent,
    this.issuePrice,
    this.totalQuota,
  });

  MSXFinancialPositionItem.fromJson(Map<String, dynamic> json) {
    positionId = json['positionId'];
    subscribed = json['subscribed'];
    productName = json['productName'];
    category = json['category'];
    currency = json['currency'];
    productType = json['productType'];
    duration = json['duration'];
    amount = json['amount'];
    apyList = <MSXApy>[];
    if (json['apyList'] != null) {
      json['apyList'].forEach((v) {
        apyList!.add(MSXApy.fromJson(v));
      });
    }
    accInterest = json['accInterest'];
    interestCurrency = json['interestCurrency'];
    poolReward = json['poolReward'];
    poolAmount = json['poolAmount'];
    systemTag = json['systemTag'];
    currencyPrecision = json['currencyPrecision'];
    baseApy = json['baseApy'];
    maxApy = json['maxApy'];
    maxPrice = json['maxPrice'];
    minApy = json['minApy'];
    minPrice = json['minPrice'];
    optionSide = json['optionSide'];
    target = json['target'];
    if (json['interestCurrencies'] != null) {
      interestCurrencies = <MSXJCInterestCurrency>[];
      json['interestCurrencies'].forEach((v) {
        if (v is Map<String, dynamic>) {
          interestCurrencies!.add(MSXJCInterestCurrency.fromJson(v));
        }
      });
    }
    isMultiInterest = json['isMultiInterest'];
    if (json['profitYesterdayMulti'] != null) {
      profitYesterdayMulti = <MSXJCInterestCurrency>[];
      json['profitYesterdayMulti'].forEach((v) {
        if (v is Map<String, dynamic>) {
          profitYesterdayMulti!.add(MSXJCInterestCurrency.fromJson(v));
        }
      });
    }
    if (json['totalProfitMulti'] != null) {
      totalProfitMulti = <MSXJCInterestCurrency>[];
      json['totalProfitMulti'].forEach((v) {
        if (v is Map<String, dynamic>) {
          totalProfitMulti!.add(MSXJCInterestCurrency.fromJson(v));
        }
      });
    }
    increaseRate = json['increaseRate'];
    totalReward = json['totalReward'].toString();
    rewardPercent = json['rewardPercent'].toString();
    issuePrice = json['issuePrice'].toString();
    totalQuota = json['totalQuota'].toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['positionId'] = positionId;
    data['category'] = category;
    data['productType'] = productType;
    data['duration'] = duration;
    data['subscribed'] = subscribed;
    data['amount'] = amount;
    data['productName'] = productName;
    data['currency'] = currency;
    data['apyList'] = apyList?.map((v) => v.toJson()).toList();
    data['accInterest'] = accInterest;
    data['interestCurrency'] = interestCurrency;
    data['poolReward'] = poolReward;
    data['poolAmount'] = poolAmount;
    data['systemTag'] = systemTag;
    data['currencyPrecision'] = currencyPrecision;
    data['baseApy'] = baseApy;
    data['maxApy'] = maxApy;
    data['maxPrice'] = maxPrice;
    data['minApy'] = minApy;
    data['minPrice'] = minPrice;
    data['optionSide'] = optionSide;
    data['target'] = target;
    data['interestCurrencies'] = interestCurrencies?.map((v) => v?.toJson()).toList();
    data['isMultiInterest'] = isMultiInterest;
    data['profitYesterdayMulti'] = profitYesterdayMulti?.map((v) => v?.toJson()).toList();
    data['totalProfitMulti'] = totalProfitMulti?.map((v) => v?.toJson()).toList();
    data['increaseRate'] = increaseRate;
    data['totalReward'] = totalReward;
    data['rewardPercent'] = rewardPercent;
    data['issuePrice'] = issuePrice;
    data['totalQuota'] = totalQuota;

    return data;
  }
}

class MSXPositionDetailResp {
  String? accInterest;
  String? availableAmount;
  String? amount;
  List<MSXApy>? apyList;
  String? category;
  String? currency;
  int? dueDate;
  num? duration;
  String? interestCurrency;
  bool? interestReinvest;
  num? interestType;
  String? lastInterestAmount;
  num? managementFee;
  num? poolAmount;
  String? subscribed;
  num? poolReward;
  int? currencyPrecision;
  String? positionId;
  String? productName;
  String? productId;
  String? productType;
  num? staking;
  String? stakingCurrency;
  int? startDate;
  int? createTime;
  String? status;
  bool? enableRedemption; // 后台配置是否开启赎回
  bool? autoEnable; // 是否开启自动申购
  String? groupId;

  ///基础年化
  num? baseApy;
  ///高收益区间最大年化
  num? maxApy;
  ///高收益区间最大价格
  num? maxPrice;
  ///高收益区间最小年化
  num? minApy;
  ///高收益区间最小价格
  num? minPrice;
  ///方向
  String? optionSide;
  ///标的币种
  String? target;
  ///是否续投
  bool? reInvest;
  ///自动申购是否可点击
  bool? available;
  // 收益币种
  List<MSXJCInterestCurrency?>? interestCurrencies;
  // 是否为多种收益币种
  bool? isMultiInterest;
  // 昨日收益
  List<MSXJCInterestCurrency?>? profitYesterdayMulti;
  // 累计收益
  List<MSXJCInterestCurrency?>? totalProfitMulti;
  // 返佣收益
  String? increaseRate;

  MSXPositionDetailResp({
    this.accInterest,
    this.availableAmount,
    this.amount,
    this.apyList,
    this.category,
    this.currency,
    this.dueDate,
    this.duration,
    this.interestCurrency,
    this.interestReinvest,
    this.interestType,
    this.lastInterestAmount,
    this.managementFee,
    this.poolAmount,
    this.subscribed,
    this.poolReward,
    this.currencyPrecision,
    this.positionId,
    this.productName,
    this.productId,
    this.productType,
    this.staking,
    this.stakingCurrency,
    this.startDate,
    this.createTime,
    this.status,
    this.enableRedemption,
    this.autoEnable,
    this.groupId,
    this.baseApy,
    this.maxApy,
    this.maxPrice,
    this.minApy,
    this.minPrice,
    this.optionSide,
    this.target,
    this.reInvest,
    this.available,
    this.interestCurrencies,
    this.isMultiInterest,
    this.profitYesterdayMulti,
    this.totalProfitMulti,
    this.increaseRate,
  });

  MSXJCFinanceCategoryType? financeCategory() {
    return MSXJCFinanceCategoryType.fromValue(category);
  }

  String? realStatus() {
    var newStatus = status;
    if (productType == "POS_STAKING" || productType == "TIME_SAVING") {
      final curTime = DateTime.now().millisecondsSinceEpoch;
      final endTime = dueDate ?? 0;
      final startTime =
          DateTime.fromMillisecondsSinceEpoch(getTimeDemand(createTime ?? 0))
              .millisecondsSinceEpoch;
      if (curTime < startTime) {
        newStatus = "START_PENDING";
      }
      if (curTime >= startTime && curTime < endTime) {
        newStatus = "RUNNING";
      }
      if (curTime > endTime && curTime < endTime + 43200) {
        newStatus = "REDEEMING";
      }
    }

    return newStatus;
  }

  /// 计算utc 时间 t+1 4:00
  int getTimeDemand(int time) {
    int d = time ~/ 1000;
    int t = d - (d % 86400);
    int endTime = (t + 86400) * 1000;
    return endTime;
  }

  MSXJCFinanceProductType? financeProduct() {
    return MSXJCFinanceProductType.fromValue(productType);
  }

  MSXFinancePositionStatus? statusEnum() {
    return MSXFinancePositionStatus.fromString(realStatus());
  }

  MSXPositionDetailResp.fromJson(Map<String, dynamic> json) {
    accInterest = json['accInterest'];
    amount = json['amount'];
    apyList = <MSXApy>[];
    if (json['apyList'] != null) {
      json['apyList'].forEach((v) {
        apyList!.add(MSXApy.fromJson(v));
      });
    }
    category = json['category'];
    createTime = json['createTime'];
    subscribed = json['subscribed'];
    currency = json['currency'];
    currencyPrecision = json['currencyPrecision'];
    dueDate = json['dueDate'];
    duration = json['duration'];
    interestCurrency = json['interestCurrency'];
    interestReinvest = json['interestReinvest'];
    interestType = num.tryParse("${json['interestType']}");
    lastInterestAmount = json['lastInterestAmount'];
    managementFee = json['managementFee'];
    poolAmount = json['poolAmount'];
    poolReward = json['poolReward'];
    positionId = json['positionId'];
    productId = json['productId'];
    productName = json['productName'];
    availableAmount = json['availableAmount'];
    productType = json['productType'];
    staking = json['staking'];
    stakingCurrency = json['stakingCurrency'];
    startDate = json['startDate'];
    status = json['status'];
    enableRedemption = json['enableRedemption'];
    autoEnable = json['autoEnable'];
    groupId = json['groupId']?.toString();
    baseApy = json['baseApy'];
    maxApy = json['maxApy'];
    maxPrice= json['maxPrice'];
    minApy = json['minApy'];
    minPrice = json['minPrice'];
    optionSide = json['optionSide'];
    target = json['target'];
    reInvest = json['reInvest'];
    available = json['available'];
    if (json['interestCurrencies'] != null) {
      interestCurrencies = <MSXJCInterestCurrency>[];
      json['interestCurrencies'].forEach((v) {
        if (v is Map<String, dynamic>) {
          interestCurrencies!.add(MSXJCInterestCurrency.fromJson(v));
        }
      });
    }
    isMultiInterest = json['isMultiInterest'];
    if (json['profitYesterdayMulti'] != null) {
      profitYesterdayMulti = <MSXJCInterestCurrency>[];
      json['profitYesterdayMulti'].forEach((v) {
        if (v is Map<String, dynamic>) {
          profitYesterdayMulti!.add(MSXJCInterestCurrency.fromJson(v));
        }
      });
    }
    if (json['totalProfitMulti'] != null) {
      totalProfitMulti = <MSXJCInterestCurrency>[];
      json['totalProfitMulti'].forEach((v) {
        if (v is Map<String, dynamic>) {
          totalProfitMulti!.add(MSXJCInterestCurrency.fromJson(v));
        }
      });
    }
    increaseRate = json['increaseRate'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['accInterest'] = accInterest;
    data['subscribed'] = subscribed;
    data['amount'] = amount;
    data['createTime'] = createTime;
    data['availableAmount'] = availableAmount;
    data['apyList'] = apyList?.map((v) => v.toJson()).toList();
    data['category'] = category;
    data['currency'] = currency;
    data['dueDate'] = dueDate;
    data['currencyPrecision'] = currencyPrecision;
    data['duration'] = duration;
    data['interestCurrency'] = interestCurrency;
    data['productId'] = productId;
    data['interestReinvest'] = interestReinvest;
    data['interestType'] = interestType;
    data['lastInterestAmount'] = lastInterestAmount;
    data['managementFee'] = managementFee;
    data['poolAmount'] = poolAmount;
    data['poolReward'] = poolReward;
    data['positionId'] = positionId;
    data['productName'] = productName;
    data['productType'] = productType;
    data['staking'] = staking;
    data['stakingCurrency'] = stakingCurrency;
    data['startDate'] = startDate;
    data['status'] = status;
    data['enableRedemption'] = enableRedemption;
    data['autoEnable'] = autoEnable;
    data['baseApy'] = baseApy;
    data['maxApy'] = maxApy;
    data['maxPrice'] = maxPrice;
    data['minApy'] = minApy;
    data['minPrice'] = minPrice;
    data['optionSide'] = optionSide;
    data['target'] = target;
    data['reInvest'] = reInvest;
    data['available'] = available;
    data['interestCurrencies'] = interestCurrencies?.map((v) => v?.toJson()).toList();
    data['isMultiInterest'] = isMultiInterest;
    data['profitYesterdayMulti'] = profitYesterdayMulti?.map((v) => v?.toJson()).toList();
    data['totalProfitMulti'] = totalProfitMulti?.map((v) => v?.toJson()).toList();
    data['increaseRate'] = increaseRate;
    return data;
  }
}
