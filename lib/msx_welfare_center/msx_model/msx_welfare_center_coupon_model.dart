import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';

/// 卡券
class MSXWelfareCenterCouponModel {
  /// 卡券发放记录id
  String? couponDistributeRecordId;

  /// 卡券过期时间
  int? couponExpireTime;

  /// 激活截止时间
  int? taskExpireTime;

  /// 使用时间
  int? couponUsedTime;

  /// 卡券类型
  MSXWelfareCenterCouponType? couponType;

  /// 币种
  String? currency;

  /// 币种id
  int? currencyId;

  /// 面值
  num? distributeAmount;

  /// 限定杠杆倍数
  int? lever;

  /// 限定币种
  String? symbol;

  /// 限定交易对（字符串数组）
  List<String>? symbols;

  /// 限定币种id
  int? symbolId;

  /// 卡券状态
  MSXWelfareCenterCouponStatus? userCouponStatus;

  /// 任务项类型
  MSXWelfareCenterTaskItemType? taskItemType;

  /// 任务进度
  num? currentValue;

  /// 任务目标 数字
  num? thresholdValue;

  /// 激活任务 存的数字 如果任务项类型为 FUTURES_N_DAY_TRADE_VOLUME 数字存两个 第一个是N天 第二个是交易量
  String? taskItemTypeConditions;

  /// 合约体验金新增
  /// 抵扣比例
  num? deductionRatio;
  /// 合约账户最低自有资金余额
  num? balanceLowerLimit;

  /// 合约福利券类型
  String? underlyingType;

  MSXWelfareCenterCouponModel(
      {this.couponDistributeRecordId,
      this.couponExpireTime,
      this.taskExpireTime,
      this.couponType,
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
      this.underlyingType});

  MSXWelfareCenterCouponModel.fromJson(Map<String, dynamic> json) {
    couponDistributeRecordId = json['couponDistributeRecordId'];
    couponExpireTime = json['couponExpireTime'];
    taskExpireTime = json['taskExpireTime'];
    couponUsedTime = json['couponUsedTime'];
    couponType = MSXWelfareCenterCouponType.fromString(json['couponType']);
    currency = json['currency'];
    currencyId = json['currencyId'];
    distributeAmount = json['distributeAmount'];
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
        MSXWelfareCenterCouponStatus.fromString(json['userCouponStatus']);
    taskItemType = MSXWelfareCenterTaskItemType.fromString(json['taskItemType']);
    currentValue = json['currentValue'];
    thresholdValue = json['thresholdValue'];
    taskItemTypeConditions = json['taskItemTypeConditions'];
    deductionRatio = json['deductionRatio'];
    balanceLowerLimit = json['balanceLowerLimit'];
    underlyingType = json['underlyingType'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['couponDistributeRecordId'] = couponDistributeRecordId;
    data['couponExpireTime'] = couponExpireTime;
    data['taskExpireTime'] = taskExpireTime;
    data['couponUsedTime'] = couponUsedTime;
    data['couponType'] = couponType?.value;
    data['currency'] = currency;
    data['currencyId'] = currencyId;
    data['distributeAmount'] = distributeAmount;
    data['lever'] = lever;
    data['symbol'] = symbol;
    data['symbols'] = symbols;
    data['symbolId'] = symbolId;
    data['userCouponStatus'] = userCouponStatus?.value;
    data['taskItemType'] = taskItemType?.value;
    data['currentValue'] = currentValue;
    data['thresholdValue'] = thresholdValue;
    data['taskItemTypeConditions'] = taskItemTypeConditions;
    data['deductionRatio'] = deductionRatio;
    data['balanceLowerLimit'] = balanceLowerLimit;
    data['underlyingType'] = underlyingType;
    return data;
  }
}

/// 卡券分页
class MSXWelfareCenterCouponPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXWelfareCenterCouponModel?>? items;

  MSXWelfareCenterCouponPaging({this.hasNext, this.hasPrev, this.items});

  MSXWelfareCenterCouponPaging.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXWelfareCenterCouponModel>[];
      json['items'].forEach((v) {
        items!.add(MSXWelfareCenterCouponModel.fromJson(v));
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
class MSXWelfareCenterCouponTaskModel {
  /// 创建时间
  int? createdTime;

  /// 任务开始时间
  int? taskCreatedTime;

  /// 任务结束时间
  int? taskExpireTime;

  /// 任务项类型
  MSXWelfareCenterTaskItemType? taskItemType;

  /// 任务目标
  List<MSXWelfareCenterTaskConditionModel?>? taskItemTypeConditions;

  /// 任务进度
  num? currentValue;

  /// 任务目标 数字
  num? thresholdValue;

  /// 任务类型
  MSXWelfareCenterTaskType? taskType;

  /// 任务状态
  MSXWelfareCenterTaskStatus? userTaskStatus;

  /// 合约体验金新增
  /// 抵扣比例
  num? deductionRatio;
  /// 合约账户最低自有资金余额
  num? balanceLowerLimit;

  MSXWelfareCenterCouponTaskModel(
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

  MSXWelfareCenterCouponTaskModel.fromJson(Map<String, dynamic> json) {
    createdTime = json['createdTime'];
    taskCreatedTime = json['taskCreatedTime'];
    taskExpireTime = json['taskExpireTime'];
    taskItemType = MSXWelfareCenterTaskItemType.fromString(json['taskItemType']);
    if (json['taskItemTypeConditions'] != null) {
      taskItemTypeConditions = <MSXWelfareCenterTaskConditionModel>[];
      json['taskItemTypeConditions'].forEach((v) {
        taskItemTypeConditions!
            .add(MSXWelfareCenterTaskConditionModel.fromJson(v));
      },
      );
    }
    currentValue = json['currentValue'];
    thresholdValue = json['thresholdValue'];
    taskType = MSXWelfareCenterTaskType.fromString(json['taskType']);
    userTaskStatus = MSXWelfareCenterTaskStatus.fromString(json['userTaskStatus']);

    deductionRatio = json['deductionRatio'];
    balanceLowerLimit = json['balanceLowerLimit'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['createdTime'] = createdTime;
    data['taskCreatedTime'] = taskCreatedTime;
    data['taskExpireTime'] = taskExpireTime;
    data['taskItemType'] = taskItemType?.value;
    data['taskItemTypeConditions'] = taskItemTypeConditions?.map((v) => v?.toJson()).toList();
    data['currentValue'] = currentValue;
    data['thresholdValue'] = thresholdValue;
    data['taskType'] = taskType?.value;
    data['userTaskStatus'] = userTaskStatus?.value;
    data['deductionRatio'] = deductionRatio;
    data['balanceLowerLimit'] = balanceLowerLimit;
    return data;
  }
}

/// 任务目标
class MSXWelfareCenterTaskConditionModel {
  /// 是否完成 0-未完成 1-完成
  bool? isFinished;

  /// 任务项类型
  MSXWelfareCenterTaskItemType? taskItemType;

  /// 激活任务 存的数字
  String? taskItemTypeConditions;

  MSXWelfareCenterTaskConditionModel(
      {this.isFinished, this.taskItemType, this.taskItemTypeConditions});

  MSXWelfareCenterTaskConditionModel.fromJson(Map<String, dynamic> json) {
    isFinished = json['isFinished'];
    taskItemType = MSXWelfareCenterTaskItemType.fromString(json['taskItemType']);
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
class MSXWelfareCenterCouponTaskPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXWelfareCenterCouponTaskModel?>? items;

  MSXWelfareCenterCouponTaskPaging({this.hasNext, this.hasPrev, this.items});

  MSXWelfareCenterCouponTaskPaging.fromJson(Map<String, dynamic> json) {
    hasNext = json['hasNext'];
    hasPrev = json['hasPrev'];
    if (json['items'] != null) {
      items = <MSXWelfareCenterCouponTaskModel>[];
      json['items'].forEach((v) {
        items!.add(MSXWelfareCenterCouponTaskModel.fromJson(v));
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
class MSXWelfareCenterCouponCountModel {
  /// 卡券数量
  int? couponCount;

  /// 卡券状态
  MSXWelfareCenterCouponStatus? userCouponStatusEnum;

  MSXWelfareCenterCouponCountModel({this.couponCount, this.userCouponStatusEnum});

  MSXWelfareCenterCouponCountModel.fromJson(Map<String, dynamic> json) {
    couponCount = json['couponCount'];
    userCouponStatusEnum =
        MSXWelfareCenterCouponStatus.fromString(json['userCouponStatusEnum']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['couponCount'] = couponCount;
    data['userCouponStatusEnum'] = userCouponStatusEnum?.value;
    return data;
  }
}
