import 'package:decimal/decimal.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_decimal.dart';

Decimal? _readCouponAmount(Map<String, dynamic> json, String key) {
  final raw = json[key];
  if (raw == null) return null;
  final amount = parseCouponDecimal(raw);
  if (amount == null) throw FormatException('无效的卡券数值字段 $key');
  return amount;
}

/// 卡券
class MSXCouponCenterCouponModel {
  /// 卡券发放记录id
  String? couponDistributeRecordId;

  /// 卡券过期时间
  int? couponExpireTime;

  /// 激活截止时间
  int? taskExpireTime;

  /// 使用时间
  int? couponUsedTime;

  /// 卡券类型
  MSXCouponCenterType? couponType;

  /// 体验金适用的合约市场。旧版通用体验金缺少该字段时按币币合约处理。
  MSXCouponContractScope? contractScope;

  /// 币种
  String? currency;

  /// 币种id
  int? currencyId;

  /// 面值
  Decimal? distributeAmount;

  /// 限定杠杆倍数
  int? lever;

  /// 限定币种
  String? symbol;

  /// 限定交易对（字符串数组）
  List<String>? symbols;

  /// 限定币种id
  int? symbolId;

  /// 卡券状态
  MSXCouponCenterCouponStatus? userCouponStatus;

  /// 任务项类型
  MSXCouponCenterTaskItemType? taskItemType;

  /// 任务进度
  Decimal? currentValue;

  /// 任务目标 数字
  Decimal? thresholdValue;

  /// 激活任务 存的数字 如果任务项类型为 FUTURES_N_DAY_TRADE_VOLUME 数字存两个 第一个是N天 第二个是交易量
  String? taskItemTypeConditions;

  /// 合约体验金新增
  /// 抵扣比例
  Decimal? deductionRatio;

  /// 合约账户最低自有资金余额
  Decimal? balanceLowerLimit;

  /// 合约福利券类型
  String? underlyingType;

  MSXCouponCenterCouponModel(
      {this.couponDistributeRecordId,
      this.couponExpireTime,
      this.taskExpireTime,
      this.couponType,
      MSXCouponContractScope? contractScope,
      this.currency,
      this.currencyId,
      this.distributeAmount,
      this.lever,
      this.symbol,
      this.symbols,
      this.symbolId,
      this.userCouponStatus,
      this.taskItemType,
      this.currentValue,
      this.thresholdValue,
      this.taskItemTypeConditions,
      this.deductionRatio,
      this.balanceLowerLimit,
      this.underlyingType})
      : contractScope = contractScope ??
            (couponType == MSXCouponCenterType.futureBonus
                ? MSXCouponContractScope.crypto
                : null);

  MSXCouponCenterCouponModel.fromJson(Map<String, dynamic> json) {
    couponDistributeRecordId = json['couponDistributeRecordId'];
    couponExpireTime = json['couponExpireTime'];
    taskExpireTime = json['taskExpireTime'];
    couponUsedTime = json['couponUsedTime'];
    couponType = MSXCouponCenterType.fromString(json['couponType']);
    final scope = json['contractScope'];
    if (couponType == null || couponType == MSXCouponCenterType.futureBonus) {
      contractScope =
          scope == null && couponType == MSXCouponCenterType.futureBonus
              ? MSXCouponContractScope.crypto
              : MSXCouponContractScope.fromString(scope);
    }
    currency = json['currency'];
    currencyId = json['currencyId'];
    distributeAmount = _readCouponAmount(json, 'distributeAmount');
    lever = json['lever'];
    symbol = json['symbol'];
    if (json['symbols'] != null) {
      symbols = <String>[];
      json['symbols'].forEach((v) {
        symbols!.add(v.toString());
      });
    }
    symbolId = json['symbolId'];
    userCouponStatus =
        MSXCouponCenterCouponStatus.fromString(json['userCouponStatus']);
    taskItemType = MSXCouponCenterTaskItemType.fromString(json['taskItemType']);
    currentValue = _readCouponAmount(json, 'currentValue');
    thresholdValue = _readCouponAmount(json, 'thresholdValue');
    taskItemTypeConditions = json['taskItemTypeConditions'];
    deductionRatio = _readCouponAmount(json, 'deductionRatio');
    balanceLowerLimit = _readCouponAmount(json, 'balanceLowerLimit');
    underlyingType = json['underlyingType'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['couponDistributeRecordId'] = couponDistributeRecordId;
    data['couponExpireTime'] = couponExpireTime;
    data['taskExpireTime'] = taskExpireTime;
    data['couponUsedTime'] = couponUsedTime;
    data['couponType'] = couponType?.value;
    data['contractScope'] = contractScope?.value;
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['distributeAmount'] = distributeAmount?.toString();
    data['lever'] = lever;
    data['symbol'] = symbol;
    data['symbols'] = symbols;
    data['symbolId'] = symbolId;
    data['userCouponStatus'] = userCouponStatus?.value;
    data['taskItemType'] = taskItemType?.value;
    data['currentValue'] = currentValue?.toString();
    data['thresholdValue'] = thresholdValue?.toString();
    data['taskItemTypeConditions'] = taskItemTypeConditions;
    data['deductionRatio'] = deductionRatio?.toString();
    data['balanceLowerLimit'] = balanceLowerLimit?.toString();
    data['underlyingType'] = underlyingType;
    return data;
  }
}

/// 卡券分页
class MSXCouponCenterCouponPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXCouponCenterCouponModel?>? items;

  MSXCouponCenterCouponPaging({this.hasNext, this.hasPrev, this.items});

  MSXCouponCenterCouponPaging.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXCouponCenterCouponModel>[];
      json['items'].forEach((v) {
        items!.add(MSXCouponCenterCouponModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items?.map((v) => v?.toJson()).toList();
    return data;
  }
}

/// 任务
class MSXCouponCenterCouponTaskModel {
  /// 创建时间
  int? createdTime;

  /// 任务开始时间
  int? taskCreatedTime;

  /// 任务结束时间
  int? taskExpireTime;

  /// 任务项类型
  MSXCouponCenterTaskItemType? taskItemType;

  /// 任务目标
  List<MSXCouponCenterTaskConditionModel?>? taskItemTypeConditions;

  /// 任务进度
  Decimal? currentValue;

  /// 任务目标 数字
  Decimal? thresholdValue;

  /// 任务类型
  MSXCouponCenterTaskType? taskType;

  /// 任务状态
  MSXCouponCenterTaskStatus? userTaskStatus;

  /// 合约体验金新增
  /// 抵扣比例
  Decimal? deductionRatio;

  /// 合约账户最低自有资金余额
  Decimal? balanceLowerLimit;

  MSXCouponCenterCouponTaskModel(
      {this.createdTime,
      this.taskCreatedTime,
      this.taskExpireTime,
      this.taskItemType,
      this.taskItemTypeConditions,
      this.currentValue,
      this.thresholdValue,
      this.taskType,
      this.userTaskStatus,
      this.deductionRatio,
      this.balanceLowerLimit});

  MSXCouponCenterCouponTaskModel.fromJson(Map<String, dynamic> json) {
    createdTime = json['createdTime'];
    taskCreatedTime = json['taskCreatedTime'];
    taskExpireTime = json['taskExpireTime'];
    taskItemType = MSXCouponCenterTaskItemType.fromString(json['taskItemType']);
    if (json['taskItemTypeConditions'] != null) {
      taskItemTypeConditions = <MSXCouponCenterTaskConditionModel>[];
      json['taskItemTypeConditions'].forEach((v) {
        taskItemTypeConditions!
            .add(MSXCouponCenterTaskConditionModel.fromJson(v));
      });
    }
    currentValue = _readCouponAmount(json, 'currentValue');
    thresholdValue = _readCouponAmount(json, 'thresholdValue');
    taskType = MSXCouponCenterTaskType.fromString(json['taskType']);
    userTaskStatus =
        MSXCouponCenterTaskStatus.fromString(json['userTaskStatus']);

    deductionRatio = _readCouponAmount(json, 'deductionRatio');
    balanceLowerLimit = _readCouponAmount(json, 'balanceLowerLimit');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['createdTime'] = createdTime;
    data['taskCreatedTime'] = taskCreatedTime;
    data['taskExpireTime'] = taskExpireTime;
    data['taskItemType'] = taskItemType?.value;
    data['taskItemTypeConditions'] =
        taskItemTypeConditions?.map((v) => v?.toJson()).toList();
    data['currentValue'] = currentValue?.toString();
    data['thresholdValue'] = thresholdValue?.toString();
    data['taskType'] = taskType?.value;
    data['userTaskStatus'] = userTaskStatus?.value;
    data['deductionRatio'] = deductionRatio?.toString();
    data['balanceLowerLimit'] = balanceLowerLimit?.toString();
    return data;
  }
}

/// 任务目标
class MSXCouponCenterTaskConditionModel {
  /// 是否完成 0-未完成 1-完成
  bool? isFinished;

  /// 任务项类型
  MSXCouponCenterTaskItemType? taskItemType;

  /// 激活任务 存的数字
  String? taskItemTypeConditions;

  MSXCouponCenterTaskConditionModel(
      {this.isFinished, this.taskItemType, this.taskItemTypeConditions});

  MSXCouponCenterTaskConditionModel.fromJson(Map<String, dynamic> json) {
    isFinished = json['isFinished'];
    taskItemType = MSXCouponCenterTaskItemType.fromString(json['taskItemType']);
    taskItemTypeConditions = json['taskItemTypeConditions'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['isFinished'] = isFinished;
    data['taskItemType'] = taskItemType?.value;
    data['taskItemTypeConditions'] = taskItemTypeConditions;
    return data;
  }
}

/// 任务分页
class MSXCouponCenterCouponTaskPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXCouponCenterCouponTaskModel?>? items;

  MSXCouponCenterCouponTaskPaging({this.hasNext, this.hasPrev, this.items});

  MSXCouponCenterCouponTaskPaging.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXCouponCenterCouponTaskModel>[];
      json['items'].forEach((v) {
        items!.add(MSXCouponCenterCouponTaskModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasNext'] = hasNext;
    data['hasPrev'] = hasPrev;
    data['items'] = items?.map((v) => v?.toJson()).toList();
    return data;
  }
}

/// 卡券数量
class MSXCouponCenterCouponCountModel {
  /// 卡券数量
  int? couponCount;

  /// 卡券状态
  MSXCouponCenterCouponStatus? userCouponStatusEnum;

  MSXCouponCenterCouponCountModel(
      {this.couponCount, this.userCouponStatusEnum});

  MSXCouponCenterCouponCountModel.fromJson(Map<String, dynamic> json) {
    couponCount = json['couponCount'];
    userCouponStatusEnum =
        MSXCouponCenterCouponStatus.fromString(json['userCouponStatusEnum']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['couponCount'] = couponCount;
    data['userCouponStatusEnum'] = userCouponStatusEnum?.value;
    return data;
  }
}
