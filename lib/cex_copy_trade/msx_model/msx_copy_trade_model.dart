import 'dart:io';

import 'package:decimal/decimal.dart';

import 'package:dartx/dartx.dart';

import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_common/msx_int_extension.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';

///交易员最高等级
class MSXLeaderHighestLevelModel {
  int? level; //交易员等级级别
  String? levelName; //交易员等级名称
  String? profitRate; //分润比例

  MSXLeaderHighestLevelModel({this.level, this.levelName, this.profitRate});

  MSXLeaderHighestLevelModel.fromJson(Map<String, dynamic> json) {
    level = json['level'];
    levelName = json['levelName'];
    profitRate = json['profitRate'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['level'] = level;
    data['levelName'] = levelName;
    data['profitRate'] = profitRate;
    return data;
  }
}

///跟单员在跟单首页上方显示的跟单总收益-合约
class MSXMyFollowProfitModel {
  String? todayProfit; //今日收益
  String? availableBalance; // 跟单保证金

  MSXMyFollowProfitModel.fromJson(Map<String, dynamic> json) {
    todayProfit = json['todayProfit'];
    availableBalance = json['availableBalance'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['todayProfit'] = todayProfit;
    data['availableBalance'] = availableBalance;
    return data;
  }
}

/// 跟单员顶部信息
class MSXMyFollowerStatsModel {
  String? todayProfit; // 今日收益
  String? floatProfit; // 浮动收益
  String? totalProfit; // 总收益
  String? fundAmount; // 跟单投入
  String? frozenAmount; // 跟单占用
  String? availableAmount; // 跟单可用

  MSXMyFollowerStatsModel.fromJson(Map<String, dynamic> json) {
    todayProfit = json['todayProfit'];
    floatProfit = json['floatProfit'];
    totalProfit = json['totalProfit'];
    fundAmount = json['fundAmount'];
    frozenAmount = json['frozenAmount'];
    availableAmount = json['availableAmount'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['todayProfit'] = todayProfit;
    data['floatProfit'] = floatProfit;
    data['totalProfit'] = totalProfit;
    data['fundAmount'] = fundAmount;
    data['frozenAmount'] = frozenAmount;
    data['availableAmount'] = availableAmount;
    return data;
  }
}

// 带单员在跟单首页上方显示的待分润收益+规模
class MSXMyLeaderStatsModel {
  String? totalExpectProfitShare; // 待分润收益
  String? manageAssets; // 资管规模

  MSXMyLeaderStatsModel.fromJson(Map<String, dynamic> json) {
    totalExpectProfitShare = json['totalExpectProfitShare'];
    manageAssets = json['manageAssets'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['totalExpectProfitShare'] = totalExpectProfitShare;
    data['manageAssets'] = manageAssets;
    return data;
  }
}

///跟单员在跟单首页上方显示的跟单总收益-现货
class MSXMyFollowProfitSpotModel {
  String? profitTotal; //现货带单 - 带单总分润
  String? profitYesterday; //现货带单 - 昨日分润
  String? todayProfit; //现货跟单 - 今日已结盈亏
  String? totalProfit; //现货跟单 - 跟单总收益
  MSXCopyTradeStatus? userStatus; //LEADER：带单员、FOLLOWER：跟单员、null：无身份

  MSXMyFollowProfitSpotModel.fromJson(Map<String, dynamic> json) {
    profitTotal = json['profitTotal'];
    profitYesterday = json['profitYesterday'];
    todayProfit = json['todayProfit'];
    totalProfit = json['totalProfit'];
    userStatus = json['userStatus'] == 'LEADER' ? MSXCopyTradeStatus.leader : MSXCopyTradeStatus.follower;
  }
}

///精英交易员列表
class MSXEliteLeaderItemModel {
  int? accountId; //账户id
  String? nickName; //名称
  String? avatar; //头像
  int? days; //近N天
  String? income; //收益
  String? incomeRate; //收益率
  String? followerProfit; //跟随者收益
  String? totalFollowerProfit; //总的跟随者收益
  String? followerMargin; //跟单员近N天跟单本金
  String? totalFollowerMargin; //总的跟单本金/带单规模
  String? manageAssets;
  String? winRate; //胜率
  int? followerCount; //当前跟随人数
  int? maxFollowerSize; //最多跟随人数
  int? level; //等级
  String? levelName; //等级名称
  /// 标签
  List<String>? label;
  int? followNumber; //累计跟随人数
  int? newFollowNumber; //近30天新增跟单人数
  num? maxRetraction; //最大回撤
  List<MSXChartModel>? chart; //图表数据
  // int? createTime; // 创建时间戳，毫秒级
  /// 入驻时长
  int? tradeDays;

  MSXEliteLeaderItemModel({this.accountId, this.avatar, this.chart});

  MSXEliteLeaderItemModel.fromJson(Map<String, dynamic> json) {
    accountId = json['accountId'];
    avatar = json['avatar'];
    if (json['chart'] != null) {
      chart = <MSXChartModel>[];
      json['chart'].forEach((v) {
        chart!.add(MSXChartModel.fromJson(v));
      });
    }
    days = json['days'];
    followNumber = json['followNumber'];
    followerCount = tryParseToInt(json['followerCount']);
    followerProfit = json['followerProfit'];
    followerMargin = json['followerMargin'];
    totalFollowerMargin = json['totalFollowerMargin'];
    manageAssets = json['manageAssets'];
    income = json['income'];
    incomeRate = json['incomeRate'];
    level = json['level'];
    levelName = json['levelName'];
    maxFollowerSize = json['maxFollowerSize'];
    nickName = json['nickName'];
    totalFollowerProfit = json['totalFollowerProfit'];
    winRate = json['winRate'];
    maxRetraction = json['maxRetraction'];
    newFollowNumber = json['newFollowNumber'];
    tradeDays = tryParseToInt(json['tradeDays']);
    final labels = json['label'];
    if (labels is List) {
      label = labels.mapNotNull((e) => e is String ? e : null).toList();
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['accountId'] = accountId;
    data['avatar'] = avatar;
    data['chart'] = chart?.map((v) => v.toJson()).toList();
    data['days'] = days;
    data['followNumber'] = followNumber;
    data['followerCount'] = followerCount;
    data['followerProfit'] = followerProfit;
    data['followerMargin'] = followerMargin;
    data['totalFollowerMargin'] = totalFollowerMargin;
    data['manageAssets'] = manageAssets;
    data['income'] = income;
    data['incomeRate'] = incomeRate;
    data['level'] = level;
    data['levelName'] = levelName;
    data['maxFollowerSize'] = maxFollowerSize;
    data['nickName'] = nickName;
    data['totalFollowerProfit'] = totalFollowerProfit;
    data['winRate'] = winRate;
    data['maxRetraction'] = maxRetraction;
    // data['sotType'] = sotType;
    data['newFollowNumber'] = newFollowNumber;
    data['label'] = label;
    data['tradeDays'] = tradeDays;
    return data;
  }

  ///获取格式化后的当前跟随的数据
  String get currentFollow {
    return '${(followerCount ?? 0).toDecimalString()}/${((maxFollowerSize ?? 0).toString()).toDecimalString()}';
  }

  String get followerCountStr {
    return '${(followerCount ?? 0).toDecimalString()}';
  }

  String get maxFollowerSizeStr {
    return '/${((maxFollowerSize ?? 0).toString()).toDecimalString()}';
  }

  ///判断是否满员了
  bool get isFull {
    return (followerCount ?? 0).toDouble() >= (maxFollowerSize ?? 0).toDouble();
  }
}

class MSXChartModel {
  String? amount;
  int? time;

  MSXChartModel.fromJson(Map<String, dynamic> json) {
    amount = json['amount'];
    time = json['time'];
  }

  // get price => null;
  get price => (amount?.toDouble() ?? 0);

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['amount'] = amount;
    data['time'] = time;
    return data;
  }

  MSXChartModel.fromMap(String? a, int? t) {
    amount = a;
    time = t;
  }
}

///跟单主页 - 当前跟单的 交易员列表
class MSXFollowerLeaderListModel {
  int? id;
  int? leaderAccountId;
  String? leaderNickname;
  String? leaderHeadImgUrl;
  int? followType;
  int? state;
  String? margin;
  String? marginFrozen;
  String? totalProfit;
  String? todayProfit;

  MSXFollowerLeaderListModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    leaderAccountId = json['leaderAccountId'];
    leaderNickname = json['leaderNickname'];
    leaderHeadImgUrl = json['leaderHeadImgUrl'];
    followType = json['followType'];
    state = json['state'];
    margin = json['margin'].toString();
    marginFrozen = json['marginFrozen'].toString();
    totalProfit = json['totalProfit'].toString();
    todayProfit = json['todayProfit'].toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['leaderAccountId'] = leaderAccountId;
    data['leaderNickname'] = leaderNickname;
    data['leaderHeadImgUrl'] = leaderHeadImgUrl;
    data['followType'] = followType;
    data['state'] = state;
    data['margin'] = margin;
    data['marginFrozen'] = marginFrozen;
    data['totalProfit'] = totalProfit;
    data['todayProfit'] = todayProfit;
    return data;
  }
}

/// 交易大厅-交易员列表
class MSXSquareLeaderListModel {
  // 交易员列表
  // 跟单广场获取
  int? page;
  int? ps;
  int? total;
  List<MSXEliteLeaderItemModel>? items;

  MSXSquareLeaderListModel({this.items});

  MSXSquareLeaderListModel.fromJson(Map<String, dynamic> json) {
    page = json['page'];
    ps = json['ps'];
    total = json['total'];
    if (json['items'] != null) {
      items = <MSXEliteLeaderItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXEliteLeaderItemModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['page'] = page;
    data['ps'] = ps;
    data['total'] = total;
    data['items'] = items?.map((v) => v.toJson()).toList();
    return data;
  }
}

/// 交易大厅 - 跟单员关注的交易员
class MSXAttentionLeaderListModel {
  // 跟单广场获取
  int? page;
  int? ps;
  int? total;
  List<MSXEliteLeaderItemModel>? items;

  MSXAttentionLeaderListModel({this.items});

  MSXAttentionLeaderListModel.fromJson(Map<String, dynamic> json) {
    page = json['page'];
    ps = json['ps'];
    total = json['total'];
    if (json['items'] != null) {
      items = <MSXEliteLeaderItemModel>[];
      json['items'].forEach((v) {
        items!.add(MSXEliteLeaderItemModel.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['page'] = page;
    data['ps'] = ps;
    data['total'] = total;
    data['items'] = items?.map((v) => v.toJson()).toList();
    return data;
  }
}

///申请交易员页面配置信息
class MSXApplySingleAuditConfigModel {
  int? authLevel; //是否需要实名认证：0-否，1-是
  String? equityThreshold; //账户总资产的阀值

  MSXApplySingleAuditConfigModel.fromJson(Map<String, dynamic> json) {
    authLevel = json['authLevel'];
    equityThreshold = json['equityThreshold'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['authLevel'] = authLevel;
    data['equityThreshold'] = equityThreshold;
    return data;
  }
}

///申请交易员页面配置信息
class MSXApplyLeaderConfigModel {
  int? leaderAuthLevel; //是否需要实名认证：0-否，1-是
  String? leaderEquityThreshold; // 合约账户总资产的阀值

  MSXApplyLeaderConfigModel.fromJson(Map<String, dynamic> json) {
    leaderAuthLevel = json['leaderAuthLevel'];
    leaderEquityThreshold = json['leaderEquityThreshold'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['leaderAuthLevel'] = leaderAuthLevel;
    data['leaderEquityThreshold'] = leaderEquityThreshold;
    return data;
  }
}

///提交截图的数据类
class MSXSubmitScreenshotModel {
  File? imgFile;

  String? netFilePath;

  MSXSubmitScreenshotModel(this.imgFile, {this.netFilePath});
}

class MSXApplySingleAuditStatusModel {
  String? reason;
  int? state;

  MSXApplySingleAuditStatusModel.fromJson(Map<String, dynamic> json) {
    reason = json['reason'];
    state = json['state'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['reason'] = reason;
    data['state'] = state;
    return data;
  }
}

// 分润概览
class MSXProfitShareSummaryModel {
  String? totalProfitShare; // 历史累计分润
  String? lastProfitShare; //  最近分润
  String? totalExpectProfitShare; // 预计待分润
  String? leaderProfitRate; // 分润比例
  int? nextProfitShareSettlementTime; // 下次分润时间

  MSXProfitShareSummaryModel.fromJson(Map<String, dynamic> json) {
    totalProfitShare = json['totalProfitShare'].toString();
    lastProfitShare = json['lastProfitShare'].toString();
    totalExpectProfitShare = json['totalExpectProfitShare'].toString();
    leaderProfitRate = json['leaderProfitRate'].toString();
    nextProfitShareSettlementTime = tryParseToInt(json['nextProfitShareSettlementTime']);
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['totalProfitShare'] = totalProfitShare;
    data['lastProfitShare'] = lastProfitShare;
    data['totalExpectProfitShare'] = totalExpectProfitShare;
    data['leaderProfitRate'] = leaderProfitRate;
    data['nextProfitShareSettlementTime'] = nextProfitShareSettlementTime;
    return data;
  }
}

// 历史分润
class MSXProfitShareHistoryModel {
  bool? hasNext; //是否有下一页
  bool? hasPrev;

  List<MSXProfitShareHistoryItem>? items;

  MSXProfitShareHistoryModel({
    this.items,
  });

  MSXProfitShareHistoryModel.fromJson(Map<String, dynamic> json) {
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
    if (json['items'] != null) {
      items = <MSXProfitShareHistoryItem>[];
      json['items'].forEach((v) {
        items!.add(MSXProfitShareHistoryItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasPrev'] = hasPrev;
    data['hasNext'] = hasNext;
    data['items'] = items?.map((v) => v.toJson()).toList();
    return data;
  }
}

class MSXProfitShareHistoryItem {
  int? statTime;
  String? amount;

  MSXProfitShareHistoryItem.fromJson(Map<String, dynamic> json) {
    statTime = json['statTime'];
    amount = json['amount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['statTime'] = statTime;
    data['amount'] = amount;
    return data;
  }
}

/// 预计待分润
class MSXProfitShareExpectModel {
  bool? hasPrev;
  bool? hasNext;
  List<MSXProfitShareExpectItem>? items;

  MSXProfitShareExpectModel({this.items});

  MSXProfitShareExpectModel.fromJson(Map<String, dynamic> json,
      {required MSXCopyTradeType copyTradeType, bool isIntValue = false}) {
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
    if (json['items'] != null) {
      items = <MSXProfitShareExpectItem>[];
      json['items'].forEach((v) {
        items!.add(MSXProfitShareExpectItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasPrev'] = hasPrev;
    data['hasNext'] = hasNext;
    data['items'] = items?.map((v) => v.toJson()).toList();
    return data;
  }
}

class MSXProfitShareExpectItem {
  int? id;
  String? avatar;
  String? nickName;
  int? userId;
  int? accountId;
  int? firstFollowTime;
  int? followDays;
  String? amount;

  MSXProfitShareExpectItem.fromJson(Map<String, dynamic> json) {
    id = tryParseToInt(json['id']);
    avatar = json['avatar'].toString();
    nickName = json['nickName'].toString();
    userId = tryParseToInt(json['userId']);
    accountId = tryParseToInt(json['accountId']);
    firstFollowTime = tryParseToInt(json['firstFollowTime']);
    followDays = tryParseToInt(json['followDays']);
    amount = json['amount'].toString();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['id'] = id;
    data['avatar'] = avatar;
    data['nickName'] = nickName;
    data['userId'] = userId;
    data['accountId'] = accountId;
    data['firstFollowTime'] = firstFollowTime;
    data['followDays'] = followDays;
    data['amount'] = amount;
    return data;
  }
}

/// 历史分润明细
class MSXProfitShareHistoryDetailModel {
  bool? hasNext; //是否有下一页
  bool? hasPrev;
  List<MSXProfitShareHistoryDetailItem>? items;

  MSXProfitShareHistoryDetailModel({this.items, this.hasNext});

  MSXProfitShareHistoryDetailModel.fromJson(Map<String, dynamic> json,
      {required MSXCopyTradeType copyTradeType}) {
    hasPrev = json['hasPrev'];
    hasNext = json['hasNext'];
    if (json['items'] != null) {
      items = <MSXProfitShareHistoryDetailItem>[];
      json['items'].forEach((v) {
        items!.add(MSXProfitShareHistoryDetailItem.fromJson(v, copyTradeType: copyTradeType));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hasPrev'] = hasPrev;
    data['hasNext'] = hasNext;
    data['items'] = items?.map((v) => v.toJson()).toList();
    return data;
  }
}

class MSXProfitShareHistoryDetailItem {
  int? id;
  String? avatar;
  String? nickName;
  int? userId; //跟单员
  int? accountId;
  String? amount;

  MSXProfitShareHistoryDetailItem.fromJson(Map<String, dynamic> json,
      {required MSXCopyTradeType copyTradeType}) {
    id = tryParseToInt(json['id']);
    avatar = json['avatar'].toString();
    nickName = json['nickName'].toString();
    userId = tryParseToInt(json['userId']);
    accountId = tryParseToInt(json['accountId']);
    amount = json['amount'].toString();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['id'] = id;
    data['avatar'] = avatar;
    data['nickName'] = nickName;
    data['userId'] = userId;
    data['accountId'] = accountId;
    data['amount'] = amount;
    return data;
  }
}

//跟随带单员配置-合约
class MSXFollowLeaderConfigFuturesModel {
  bool? cancel; //是否已取消跟随
  List<String>? symbols; //跟单交易对，逗号分隔
  String? triggerProfitRate; //止盈比率
  String? triggerStopRate; //止损比率
  MSXFollowDirection? followDirection; //方向
  MSXFollowType? followType; //跟单类型:FUND(固定保证金);RATE(按倍率跟单);MARGIN_RATE(同比例跟单)
  String? followVal; //跟单本金/跟单比例
  num? followLoss; //跟单止损
  MSXStopLossOperate? followLossOperate; //跟单止损仓位处理
  bool? autoFollowSymbol;

  MSXFollowLeaderConfigFuturesModel.fromJson(Map<String, dynamic> json) {
    cancel = json['cancel'];
    autoFollowSymbol = json['autoFollowSymbol'];
    if (json['symbols'] != null) {
      symbols = <String>[];
      json['symbols'].toString().split(',').forEach((v) {
        symbols!.add(v.toString());
      });
    }
    triggerProfitRate = json['triggerProfitRate'];
    triggerStopRate = json['triggerStopRate'];
    followDirection = MSXFollowDirection.fromString(json['followDirection']);
    followType = MSXFollowType.fromString(json['followType']);
    followVal = json['followVal'];
    followLoss = json['followLoss'];
    followLossOperate = MSXStopLossOperate.fromString(json['followLossOperate']);
  }
}

//跟随带单员配置-现货
class MSXFollowLeaderConfigSpotModel {
  bool? autoFollowSymbol; //自动跟单新增币对
  String? followLoss; //跟单止损
  List<String>? followSymbols; //跟单员已选交易对
  MSXFollowType? followType; //跟单类型:FUND(固定保证金);RATE(按倍率跟单)
  String? followVal; //保证金/倍率
  List<String>? leaderSymbols; //交易员带单交易对(可选交易对)
  String? profitRate; //交易员分润比例
  MSXStopLossOperate? followLossOperate; //跟单止损仓位处理
  String? triggerStopRate; //单笔止损
  String? triggerProfitRate; //单笔止盈

  MSXFollowLeaderConfigSpotModel.fromJson(Map<String, dynamic> json) {
    autoFollowSymbol = json['autoFollowSymbol'];
    followLoss = json['followLoss'];
    if (json['followSymbols'] != null) {
      followSymbols = <String>[];
      json['followSymbols'].forEach((v) {
        followSymbols!.add(v.toString());
      });
    }
    followType = MSXFollowType.fromString(json['followType']);
    followVal = json['followVal'];
    if (json['leaderSymbols'] != null) {
      leaderSymbols = <String>[];
      json['leaderSymbols'].forEach((v) {
        leaderSymbols!.add(v.toString());
      });
    }
    profitRate = json['profitRate'];
    followLossOperate = MSXStopLossOperate.fromString(json['followLossOperate']);
    triggerStopRate = json['triggerStopRate'];
    triggerProfitRate = json['triggerProfitRate'];
  }
}

//跟单全局配置信息
class MSXLeaderRelConfigModel {
  String? followCapitalMax; //最大跟单本金
  String? followCapitalMin; //最小跟单本金
  String? followRatioMax; //最大跟单比例
  String? followRatioMin; //最小跟单比例

  ///以下字段合约才有
  String? profitRate; //分润比例
  String? platformProfitRate; //平台分润比例
  List<String>? symbols; //交易员带单交易对

  MSXLeaderRelConfigModel.fromJson(Map<String, dynamic> json, {required MSXCopyTradeType copyTradeType}) {
    followCapitalMax = json['followCapitalMax'];
    followCapitalMin = json['followCapitalMin'];
    followRatioMax = json['followRatioMax'];
    followRatioMin = json['followRatioMin'];

    if (copyTradeType == MSXCopyTradeType.futures) {
      profitRate = json['profitRate'];
      platformProfitRate = json['platformProfitRate'];
      if (json['symbols'] != null) {
        symbols = <String>[];
        json['symbols'].forEach((v) {
          symbols!.add(v.toString());
        });
      }
    }
  }
}

/// 带单员详情
class MSXLeaderDetailModel {
  /// 名称
  String? nickName;

  /// 头像
  String? avatar;

  /// 入驻时间
  int? leadDays;

  /// 当前等级id
  int? levelId;

  /// 当前等级
  int? level;

  /// 当前等级名称
  String? levelName;

  /// 标签
  List<String>? label;

  /// 累计跟随人数
  int? followNumber;

  /// 当前跟随人数
  int? currentFollowNumber;

  /// 最多跟随人数
  int? maxFollowerSize;

  /// 分润比例
  String? profitRate;

  /// 平台分润比例
  String? platformProfitRate;

  /// 总权益
  String? totalRights;

  /// 是否展示权益
  bool? displayEquity;

  /// 是否展示持仓量
  bool? displayPosition;

  /// 下次等级更新时间
  int? levelUpdatedTime;

  /// 下一等级,null表示没有下等级
  int? nextLevel;

  /// 下一等级id
  int? nextLevelId;

  /// 粉丝数
  int? fansNum;

  /// 带单简介
  String? leaderIntro;

  MSXLeaderDetailModel({
    this.nickName,
    this.avatar,
    this.leadDays,
    this.levelId,
    this.level,
    this.levelName,
    this.label,
    this.followNumber,
    this.currentFollowNumber,
    this.maxFollowerSize,
    this.profitRate,
    this.platformProfitRate,
    this.totalRights,
    this.displayEquity,
    this.displayPosition,
    this.levelUpdatedTime,
    this.nextLevel,
    this.nextLevelId,
    this.fansNum,
    this.leaderIntro,
  });

  MSXLeaderDetailModel.fromMap(Map<String, dynamic> data) {
    nickName = data['nickName'];
    avatar = data['avatar'];
    leadDays = data['leadDays'];
    levelId = data['levelId'];
    level = data['level'];
    levelName = data['levelName'];
    final labels = data['label'];
    if (labels is List) {
      label = labels.mapNotNull((e) => e is String ? e : null).toList();
    }
    followNumber = data['followNumber'];
    currentFollowNumber = data['currentFollowNumber'];
    maxFollowerSize = data['maxFollowerSize'];
    profitRate = data['profitRate'];
    platformProfitRate = data['platformProfitRate'];
    totalRights = data['totalRights'];
    displayEquity = data['displayEquity'];
    displayPosition = data['displayQuantity'];
    levelUpdatedTime = data['levelUpdatedTime'];
    nextLevel = data['nextLevel'];
    nextLevelId = data['nextLevelId'];
    fansNum = data['fansNum'];
    leaderIntro = data['leaderIntro'];
  }

  MSXLeaderDetailModel.fromFuturesMap(Map<String, dynamic> data) {
    nickName = data['nickName'];
    avatar = data['avatar'];
    leadDays = data['leadDays'];
    levelId = data['levelId'];
    level = data['level'];
    levelName = data['levelName'];
    final labels = data['label'];
    if (labels is List) {
      label = labels.mapNotNull((e) => e is String ? e : null).toList();
    }
    followNumber = data['followNumber'];
    currentFollowNumber = data['currentFollowNumber'];
    maxFollowerSize = data['maxFollowerSize'];
    profitRate = data['profitRate'];
    platformProfitRate = data['platformProfitRate'];
    totalRights = data['totalRights'];
    displayEquity = data['displayEquity'];
    displayPosition = data['displayPosition'];
    levelUpdatedTime = data['levelUpdatedTime'];
    nextLevel = data['nextLevel'];
    nextLevelId = data['nextLevelId'];
    fansNum = data['fansNum'];
    leaderIntro = data['intro'];
  }
}

/// 交易数据
class MSXLeaderStatsModel {
  /// 平均持仓时间(秒)
  String? avgHoldTime;

  /// 平均亏损
  String? avgLossAmount;

  /// 平均盈利
  String? avgProfitAmount;

  /// 带单规模
  String? followerTradeAmount;

  /// 跟单者收益
  String? followersEarnings;

  /// 最近交易时间
  int? lastTradeTime;

  /// 亏损次数
  int? lossCount;

  /// 最大回撤
  num? maxRetraction;

  /// 盈亏比
  String? pnlRate;

  /// 盈利次数
  int? profitCount;

  /// 收益率
  String? recentRate;

  /// 总收益
  String? totalEarnings;

  /// 交易次数
  int? totalTransactions;

  /// 交易天数
  int? tradeDays;

  /// 资料更新时间
  int? updateTime;

  /// 交易频次(每周)
  int? weeklyTradeFrequency;

  /// 胜率
  String? winRate;

  MSXLeaderStatsModel({
    this.avgHoldTime,
    this.avgLossAmount,
    this.avgProfitAmount,
    this.followerTradeAmount,
    this.followersEarnings,
    this.lastTradeTime,
    this.lossCount,
    this.maxRetraction,
    this.pnlRate,
    this.profitCount,
    this.recentRate,
    this.totalEarnings,
    this.totalTransactions,
    this.tradeDays,
    this.updateTime,
    this.weeklyTradeFrequency,
    this.winRate,
  });

  MSXLeaderStatsModel.fromMap(Map<String, dynamic> data) {
    avgHoldTime = data['avgHoldTime'];
    avgLossAmount = data['avgLossAmount'];
    avgProfitAmount = data['avgProfitAmount'];
    followerTradeAmount = data['followerMargin'];
    followersEarnings = data['followersEarnings'];
    lastTradeTime = data['lastTradeTime'];
    lossCount = data['lossCount'];
    maxRetraction = data['maxRetraction'];
    pnlRate = data['pnlRate'];
    profitCount = data['profitCount'];
    recentRate = data['recentRate'];
    totalEarnings = data['totalEarnings'];
    totalTransactions = data['totalTransactions'];
    tradeDays = data['tradeDays'];
    updateTime = data['updateTime'];
    weeklyTradeFrequency = data['weeklyTradeFrequency'];
    winRate = data['winRate'];
  }
}

/// 累计收益
class MSXLeaderDayIncomeRateModel {
  /// 当日收益率
  List<MSXLeaderIncomeModel>? incomeRate;

  /// 累计收益
  List<MSXLeaderIncomeModel>? totalIncome;

  /// 累计收益率
  List<MSXLeaderIncomeModel>? totalIncomeRate;

  MSXLeaderDayIncomeRateModel.fromMap(Map<String, dynamic> data) {
    final incomeRates = data['incomeRate'];
    if (incomeRates is List) {
      incomeRate = incomeRates.mapNotNull((e) => MSXLeaderIncomeModel.fromMap(e)).toList();
    }
    final totalIncomes = data['totalIncome'];
    if (totalIncomes is List) {
      totalIncome = totalIncomes.mapNotNull((e) => MSXLeaderIncomeModel.fromMap(e)).toList();
    }
    final totalIncomeRates = data['totalIncomeRate'];
    if (totalIncomeRates is List) {
      totalIncomeRate = totalIncomeRates.mapNotNull((e) => MSXLeaderIncomeModel.fromMap(e)).toList();
    }
  }
}

/// 收益/交易量
class MSXLeaderIncomeModel {
  String? amount;
  int? time;

  MSXLeaderIncomeModel.fromMap(Map<String, dynamic> data) {
    amount = data['amount'];
    time = data['time'];
  }

  MSXLeaderIncomeModel.fromVolumeMap(Map<String, dynamic> data) {
    time = data['tradingDate'];
    amount = data['volume'];
  }
}

/// 交易偏好
class MSXLeaderSymbolPreferModel {
  /// 交易次数
  int? count;
  int? index;

  /// 占比
  String? percentage;

  /// 交易盈亏
  String? pnl;

  /// 交易对:其他返回others
  String? symbol;

  MSXLeaderSymbolPreferModel.fromMap(Map<String, dynamic> data) {
    count = data['count'];
    index = data['index'];
    percentage = data['percentage'];
    pnl = data['pnl'];
    symbol = data['symbol'];
  }
}

/// 跟单订单分页
class MSXCopyTradeOrderPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXCopyTradeOrderModel>? items;

  MSXCopyTradeOrderPaging.fromFuturesMap(Map<String, dynamic> data) {
    hasNext = data['hasNext'];
    hasPrev = data['hasPrev'];
    final list = data['items'];
    if (list != null && list is List) {
      items = list.map((e) => MSXCopyTradeOrderModel.fromFuturesMap(e)).toList();
    }
  }
}

/// 跟单订单
class MSXCopyTradeOrderModel {
  /// id
  int? id;

  /// (现)市场/(合)交易对
  String? symbol;

  /// 买入数量
  num? buySize;

  /// 收益
  num? profit;

  /// (现)收益率/(合)收益率,已乘100。（当前带单需前端自行实时计算）
  num? profitRate;

  /// 带单订单id
  int? leaderOrderId;

  /// 当前价格
  num? price;

  /// (现)止盈/(合)止盈价
  num? stopProfit;

  /// (现)止损/(合)止损价
  num? stopLoss;

  /// 交易员
  String? leaderNickname;

  /// 交易员Id
  int? leaderAccountId;

  /// 头像
  String? leaderAvatar;
  String? leaderHeadImgUrl;

//----合约----
  /// 可平数量
  num? availableCloseSize;

  /// 平仓订单占用
  num? closeOrderSize;

  /// (现)卖出价格/(合)平仓均价
  num? closePrice;

  /// (现)卖出数量/(合)平仓仓位数量(已平仓位数量)
  num? closeSize;

  /// (现)卖出时间/(合)平仓时间
  int? closeTime;

  /// 持仓均价
  num? entryPrice;

  /// 手续费
  num? fee;

  /// 跟随订单数
  int? followOrderCount;

  /// 杠杆
  int? openLeverage;

  /// 开仓初始保证金
  num? openMargin;

  /// 保证金
  num? isolatedMargin;

  /// (现)买入价格/(合)开仓均价
  num? openPrice;

  /// 开仓仓位数量
  num? openSize;

  num? openOrderSize;

  /// (现)买入时间/(合)开仓时间
  int? openTime;

  /// orderId
  int? orderId;

  /// 持仓方向:LONG;SHORT
  MSXLongShortDirection? positionSide;

  /// 持仓数量
  int? positionSize;

  /// 仓位类型:CROSSED(全仓);ISOLATED(逐仓)
  MSXPositionType? positionType;

  /// 已实现盈亏
  num? realizedPnl;

  /// 跟单trackNo
  int? trackNo;

  /// 触发价格类型:LATEST_PRICE,MARK_PRICE
  MSXJCCoinSelectedPrice? triggerPriceType;

  // 新增
  // 订单强平数量
  num? forceCloseSize;
  // 自动减仓数量
  num? adlCloseSize;
  // 是否强平
  bool? forceClose;
  // 强平价格
  num? liqPrice;
  // 接管资金
  num? takeOverMargin;

  // 保留历史弹窗用到的接口原始十进制值，旧展示调用方仍可读原有字段。
  final Map<String, Decimal?> _historyAmounts;

  static Decimal? _historyDecimal(Object? value) =>
      msxMoneyDecimal(value is double && value.isFinite ? value.toString() : value);

  MSXCopyTradeOrderModel.fromFuturesMap(Map<String, dynamic> data)
      : _historyAmounts = {
          for (final key in [
            'realizedPnl', 'openPrice', 'closePrice', 'closeSize',
            'forceCloseSize', 'takeOverMargin', 'price', 'liqPrice',
          ])
            key: _historyDecimal(data[key]),
        } {
    availableCloseSize = tryParseToNum(data['availableCloseSize']);
    leaderAvatar = data['leaderAvatar'];
    if (leaderAvatar == null || leaderAvatar == '') {
      leaderAvatar = data['avatar'];
    }
    leaderHeadImgUrl = data['leaderHeadImgUrl'];
    closeOrderSize = tryParseToNum(data['closeOrderSize']);
    closePrice = tryParseToNum(data['closePrice']);
    closeSize = tryParseToNum(data['closeSize']);
    closeTime = data['closeTime'];
    entryPrice = tryParseToNum(data['entryPrice']);
    fee = tryParseToNum(data['fee']);
    followOrderCount = data['followOrderCount'];
    id = tryParseToInt(data['id']);
    leaderNickname = data['leaderNickname'];
    leaderAccountId = tryParseToInt(data['leaderAccountId']);
    openLeverage = data['openLeverage'];
    openMargin = tryParseToNum(data['openMargin']);
    isolatedMargin = tryParseToNum(data['isolatedMargin']);
    openPrice = tryParseToNum(data['openPrice']);
    openSize = tryParseToNum(data['openSize']);
    openTime = data['openTime'];
    orderId = tryParseToInt(data['orderId']);
    positionSide = MSXLongShortDirection.fromSting(data['positionSide']);
    positionSize = tryParseToInt(data['positionSize']);
    positionType = MSXPositionType.fromString(data['positionType']);
    profitRate = tryParseToNum(data['profitRate']);
    realizedPnl = tryParseToNum(data['realizedPnl']);
    symbol = data['symbolName'];
    trackNo = tryParseToInt(data['trackNo']);
    triggerPriceType = MSXJCCoinSelectedPrice.fromType(data['triggerPriceType']);
    stopProfit = tryParseToNum(data['triggerProfitPrice']);
    stopLoss = tryParseToNum(data['triggerStopPrice']);

    forceCloseSize = tryParseToNum(data['forceCloseSize']);
    adlCloseSize = tryParseToNum(data['adlCloseSize']);
    forceClose = data['forceClose'];
    liqPrice = tryParseToNum(data['liqPrice']);
    takeOverMargin = tryParseToNum(data['takeOverMargin']);
    price = tryParseToNum(data['price']);
  }

  // 已实现盈亏弹窗使用
  MSXJCPositionHistoryModel toHistoryModelForRealizedDialog() {
    final pnl = _historyAmounts['realizedPnl']?.toString().toDecimalString(
        minDigits: 2, scale: 2, mode: MSXRoundingMode.truncate, isNeedGroupSeparator: true);
    final normalClosePositionSize =
        (_historyAmounts['closeSize'] ?? Decimal.zero) -
        (_historyAmounts['forceCloseSize'] ?? Decimal.zero);

    final model = MSXJCPositionHistoryModel(
      closeOpenPrice: _historyAmounts['openPrice']?.toString(), // 开仓均价
      closePositionSize: _historyAmounts['closeSize']?.toString(),
      closePrice: _historyAmounts['closePrice']?.toString(), // 平仓均价
      closeProfit: pnl, // 顶部
      closeTime: closeTime,
      contractType: '',
      id: id?.toString(),
      maxPositionSize: positionSize?.toString(),
      normalClosePositionSize: normalClosePositionSize.toString(),
      normalCloseProfit: pnl, // 内容
      normalCloseTime: closeTime,
      openTime: openTime,
      positionSide: positionSide?.value,
      positionType: positionType?.positionType,
      startLeverage: openLeverage,
      symbol: symbol,
      force: forceClose, // 是否强平
      liqFund: _historyAmounts['takeOverMargin']?.toString(), // 接管资金
      bankPrice: _historyAmounts['price']?.toString(), // 破产价格
      liqPositionSize: _historyAmounts['forceCloseSize']?.toString(), // 强平仓位
      liqPrice: _historyAmounts['liqPrice']?.toString(), // 强平价格
      liqTime: closeTime, // 强平时间
    );

    return model;
  }
}

/// 跟单数据
class MSXFollowerDetailModel {
  /// 未结盈亏
  num? floatProfit;

  /// 跟单本金
  num? followCapital;

  /// 已结盈亏
  num? profit;

  /// 总收益
  num? totalProfit;

  MSXFollowerDetailModel.fromMap(Map<String, dynamic> data) {
    floatProfit = tryParseToNum(data['floatProfit']);
    followCapital = tryParseToNum(data['followCapital']);
    profit = tryParseToNum(data['profit']);
    totalProfit = tryParseToNum(data['totalProfit']);
  }
}

/// 带单员分页
class MSXLeadersPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXLeadersModel?>? items;

  MSXLeadersPaging.fromMap(Map<String, dynamic> data) {
    hasNext = data['hasNext'];
    hasPrev = data['hasPrev'];
    final list = data['items'];
    if (list != null && list is List) {
      items = list.map((e) => MSXLeadersModel.fromMap(e)).toList();
    }
  }
}

/// 带单员
class MSXLeadersModel {
  /// 交易员id
  int? accountId;

  /// 头像
  String? avatar;

  /// 带单员状态：true带单员 false非带单员"
  bool? leaderStatus;

  /// 状态：0跟随中，1已取消
  bool? cancel;

  /// 累计跟随本金,USDT
  num? followMarginU;

  /// 累计跟随收益,USDT
  num? followProfitU;
  int? id;

  /// 交易员
  String? leaderName;

  /// 等级
  int? level;

  /// 等级名称
  String? levelName;

  /// 累计跟随本金
  num? followMargin;

  /// 累计跟随收益
  num? followProfit;

  MSXLeadersModel.fromMap(Map<String, dynamic> data) {
    accountId = data['accountId'];
    avatar = data['avatar'];
    cancel = data['cancel'];
    leaderStatus = data['leaderStatus'];
    followMarginU = tryParseToNum(data['followMarginU']);
    followProfitU = tryParseToNum(data['followProfitU']);
    id = tryParseToInt(data['id']);
    leaderName = data['leaderName'];
    level = data['level'];
    levelName = data['levelName'];
    followMargin = tryParseToNum(data['followMargin']);
    followProfit = tryParseToNum(data['followProfit']);
  }
}

/// 跟随者分页
class MSXFollowersPaging {
  bool? hasPrev;
  bool? hasNext;
  List<MSXFollowersModel>? items;

  MSXFollowersPaging.fromMap(Map<String, dynamic> data) {
    hasPrev = data['hasPrev'];
    hasNext = data['hasNext'];

    final list = data['items'];
    if (list != null && list is List) {
      items = list.map((e) => MSXFollowersModel.fromMap(e)).toList();
    }
  }
}

/// 跟随者
class MSXFollowersModel {
  int? id;
  int? pageId;

  /// 跟单员帐号id
  int? accountId;
  int? userId;

  /// 跟随用户昵称
  String? followerName;

  /// 头像
  String? avatar;
  String? accountEquity;

  String? followAmountTotal;

  /// 跟单总额 （跟单总投入）
  String? fundAmount;

  /// 累计跟随本金 (跟随占用本金 （开单占用保证金累计之和）)
  String? followMarginU;

  /// 累计跟随收益,usdt
  String? followProfitU;

  /// 跟单收益率
  String? followProfitRate;

  /// 跟单天数
  int? days;

  MSXFollowersModel.fromMap(Map<String, dynamic> data) {
    id = tryParseToInt(data['id']);
    pageId = tryParseToInt(data['pageId']);
    accountId = tryParseToInt(data['accountId']);
    userId = tryParseToInt(data['userId']);
    followerName = data['followerName'].toString();
    avatar = data['avatar'].toString();
    accountEquity = data['accountEquity'].toString();
    followAmountTotal = data['followAmountTotal'].toString();
    fundAmount = data['fundAmount'].toString();
    followMarginU = data['followMarginU'].toString();
    followProfitU = data['followProfitU'].toString();
    followProfitRate = data['followProfitRate'].toString();
    days = tryParseToInt(data['days']);
  }
}

class MSXCopyTradeUserSettingsModel {
  /// 显示总权益：true:展示,false:不展示
  bool? displayEquity;

  /// 显示持仓量：true:展示,false:不展示
  bool? displayPosition;

  /// 最小跟单本金
  String? followCapitalMin;

  /// 主键ID
  int? id;

  /// 简介
  String? intro;

  /// 标签id,逗号分割;例:1,2,3,4
  String? labelIds;

  /// 标签
  List<MSXCopyTradeLabelModel>? labels;

  /// 开启带单
  bool? openLeader;

  /// 带单员已选市场
  List<String>? leaderSymbol;

  /// 全部带单市场
  List<String>? symbolConfig;

  MSXCopyTradeUserSettingsModel({
    this.displayEquity,
    this.displayPosition,
    this.followCapitalMin,
    this.id,
    this.intro,
    this.labelIds,
    this.labels,
    this.openLeader,
    this.leaderSymbol,
    this.symbolConfig,
  });

  MSXCopyTradeUserSettingsModel.fromFuturesMap(Map<String, dynamic> data) {
    displayEquity = data['displayEquity'];
    displayPosition = data['displayPosition'];
    followCapitalMin = data['followCapitalMin'];
    id = data['id'];
    intro = data['intro'];
    labelIds = data['labelIds'];
    final values = data['labels'];
    if (values is List) {
      labels = values.map((e) => MSXCopyTradeLabelModel.fromMap(e)).toList();
    }
    openLeader = data['openLeader'];
  }

  MSXCopyTradeUserSettingsModel.fromSpotMap(Map<String, dynamic> data) {
    // 是否展示总资产
    displayEquity = data['displayEquity'];
    // 是否展示买入数量
    displayPosition = data['displayQuantity'];
    labelIds = data['labelIds'];
    intro = data['leaderIntro'];
    final values = data['tagsConfig'];
    if (values is List) {
      labels = values.map((e) => MSXCopyTradeLabelModel.fromMap(e)).toList();
    }
    openLeader = data['openLeader'];
    final symbols = data['leaderSymbol'];
    if (symbols is List) {
      leaderSymbol = symbols.mapNotNull((e) => e is String ? e : null).toList();
    }
    final configs = data['symbolConfig'];
    if (configs is List) {
      symbolConfig = configs.mapNotNull((e) => e is String ? e : null).toList();
    }
  }
}

class MSXCopyTradeLabelModel {
  /// 标签ID
  int? id;

  /// 标签
  String? label;

  MSXCopyTradeLabelModel({this.id, this.label});

  MSXCopyTradeLabelModel.fromMap(Map<String, dynamic> data) {
    id = data['id'];
    label = data['label'];
  }
}

/// 申请带单用户头像列表
class MSXCopyTradeAvatarConfig {
  List<String>? avatar;
  String? followCapitalMin;
  String? followCapitalMax;

  MSXCopyTradeAvatarConfig({this.avatar, this.followCapitalMin, this.followCapitalMax});

  MSXCopyTradeAvatarConfig.fromJson(Map<String, dynamic> json) {
    avatar = json['avatar'].cast<String>();
    followCapitalMin = json['followCapitalMin'];
    followCapitalMax = json['followCapitalMax'];
  }
}

class MSXCopyTradeSysAvatarTagsConfig {
  /// 最大跟单本金
  String? followCapitalMax;

  /// 最小跟单本金
  String? followCapitalMin;

  /// 标签
  List<MSXCopyTradeLabelModel>? tags;

  /// 默认头像列表
  List<String?>? avatarList;

  MSXCopyTradeSysAvatarTagsConfig(
      {this.followCapitalMax, this.followCapitalMin, this.tags, this.avatarList});

  MSXCopyTradeSysAvatarTagsConfig.fromMap(Map<String, dynamic> data) {
    followCapitalMax = data['followCapitalMax'];
    followCapitalMin = data['followCapitalMin'];
    final values = data['tags'];
    if (values is List) {
      tags = values.map((e) => MSXCopyTradeLabelModel.fromMap(e)).toList();
    }

    final avatars = data['avatar'];
    if (avatars is List) {
      avatarList = avatars.map(((e) => e.toString())).toList();
    }
  }
}

/// 关注列表分页
class MSXAttentionLeaderPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXAttentionLeaderModel?>? items;

  MSXAttentionLeaderPaging.fromMap(Map<String, dynamic> data) {
    hasNext = data['hasNext'];
    hasPrev = data['hasPrev'];
    final list = data['items'];
    if (list != null && list is List) {
      items = list.map((e) => MSXAttentionLeaderModel.fromMap(e)).toList();
    }
  }
}

class MSXAttentionLeaderModel {
  /// 带单员id
  int? accountId;

  /// 关注人数
  int? attentionNum;

  /// 带单员头像
  String? avatar;

  /// 粉丝数
  int? fansNum;

  int? id;

  /// 带单员昵称
  String? leaderName;

  MSXAttentionLeaderModel({
    this.accountId,
    this.attentionNum,
    this.avatar,
    this.fansNum,
    this.id,
    this.leaderName,
  });

  MSXAttentionLeaderModel.fromMap(Map<String, dynamic> data) {
    accountId = data['accountId'];
    attentionNum = data['attentionNum'];
    avatar = data['avatar'];
    fansNum = data['fansNum'];
    id = tryParseToInt(data['id']);
    leaderName = data['leaderName'];
  }
}

class MSXFollowRelationModel {
  /// 是否已关注
  bool? attention;

  /// 是否已跟随
  bool? follow;

  /// 是否已订阅空位提醒
  bool? vacancyRemind;

  MSXFollowRelationModel({
    this.attention,
    this.follow,
    this.vacancyRemind,
  });

  MSXFollowRelationModel.fromMap(Map<String, dynamic> data) {
    attention = data['attention'];
    follow = data['follow'];
    vacancyRemind = data['vacancyRemind'];
  }
}

class MSXConcordanceFutures {
  String? symbol;
  String? showSymbol;
  bool? isSelect;
  int? long;
  int? short;

  MSXConcordanceFutures({this.symbol, this.showSymbol, this.long, this.short, this.isSelect});
}

/// 交易员等级
class MSXLeaderLevelModel {
  /// 交易员等级级别/带单员等级
  int? level;

  /// 交易员等级id/带单员等级id
  int? levelId;

  /// 交易员等级名称/带单员等级名称
  String? levelName;

  /// 平台分润比例
  String? platformProfitRate;

  /// 交易员分润比例/分润比例
  String? profitRate;

  /// 收益率/近30天收益率(yield)
  String? recentRate;

  /// 总权益/近30天现货总资产(equity)
  String? totalRights;

  /// 交易额/近30天带单规模
  String? tradeAmount;

  MSXLeaderLevelModel.fromFuturesMap(Map<String, dynamic> data) {
    level = data['level'];
    levelId = data['levelId'];
    levelName = data['levelName'];
    platformProfitRate = data['platformProfitRate'];
    profitRate = data['profitRate'];
    recentRate = data['recentRate'];
    totalRights = data['totalRights'];
    tradeAmount = data['tradeAmount'];
  }

  MSXLeaderLevelModel.fromSpotMap(Map<String, dynamic> data) {
    level = data['level'];
    levelId = data['levelId'];
    levelName = data['levelName'];
    profitRate = data['profitRate'].toString();
    recentRate = data['yield'];
    totalRights = data['equity'];
    tradeAmount = data['tradeAmount'];
  }
}

/// 等级信息
class MSXLeaderLevelStatsModel {
  MSXLeaderLevelModel? levelInfo;

  /// 下次等级更新时间
  int? levelUpdatedTime;

  MSXLeaderLevelModel? nextLevelInfo;

  /// 最高等级
  MSXLeaderLevelModel? highestLevelInfo;

  MSXLeaderLevelStatsModel.fromFuturesMap(Map<String, dynamic> data) {
    levelUpdatedTime = data['levelUpdatedTime'];
    final list = data['levels'];
    if (list is List) {
      final levels = list.map((e) => MSXLeaderLevelModel.fromFuturesMap(e)).toList();

      /// 当前等级id
      /// final levelId = data['levelId'];
      levelInfo = levels.firstOrNull;

      /// 下一等级id
      final nextLevelId = data['nextLevelId'];
      if (nextLevelId == null) {
        highestLevelInfo = levels.lastOrNull;
      } else {
        nextLevelInfo = levels.lastOrNull;
      }
    }
  }

  MSXLeaderLevelStatsModel.fromSpotMap(Map<String, dynamic> data) {
    levelInfo = MSXLeaderLevelModel.fromSpotMap(data['levelInfo']);
    levelUpdatedTime = tryParseToInt(data['levelUpdatedTime']);
    final next = data['nextLevelInfo'];
    if (next != null) {
      nextLevelInfo = MSXLeaderLevelModel.fromSpotMap(next);
    }
  }
}

/// 关注列表分页
class MSXPositionBillPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXPositionBillModel?>? items;

  MSXPositionBillPaging.fromMap(Map<String, dynamic> data) {
    hasNext = data['hasNext'];
    hasPrev = data['hasPrev'];
    final list = data['items'];
    if (list != null && list is List) {
      items = list.map((e) => MSXPositionBillModel.fromMap(e)).toList();
    }
  }
}

/// 开仓均价变更记录
class MSXPositionBillModel {
  /// 已平数量（张）
  String? closePositionSize;

  /// 持仓(开仓)均价
  String? entryPrice;
  int? id;

  /// ADD:开仓 SUB:平仓
  String? openSide;

  /// 仓位方向
  MSXLongShortDirection? positionSide;

  /// 持仓数量（张）
  String? positionSize;

  /// 交易对
  String? symbol;

  /// 时间
  int? time;

  MSXPositionBillModel.fromMap(Map<String, dynamic> data) {
    closePositionSize = data['closePositionSize'];
    entryPrice = data['entryPrice'];
    id = data['id'];
    openSide = data['openSide'];
    positionSide = MSXLongShortDirection.fromSting(data['positionSide']);
    positionSize = data['positionSize'];
    symbol = data['symbol'];
    time = data['time'];
  }
}

/// 跟单支出流水
class MSXCopyTradeFollowerBillsPaging {
  bool? hasNext;
  bool? hasPrev;
  List<MSXCopyTradeFollowerBillsItem>? items;

  MSXCopyTradeFollowerBillsPaging.fromMap(Map<String, dynamic> data) {
    hasNext = data['hasNext'];
    hasPrev = data['hasPrev'];
    final list = data['items'];
    if (list != null && list is List) {
      items = list.map((e) => MSXCopyTradeFollowerBillsItem.fromMap(e)).toList();
    }
  }
}

/// 跟单支出流水item
class MSXCopyTradeFollowerBillsItem {
  int? id;
  int? accountId; // 帐户id
  int? userId; // 用户id
  String? coin; // 币种
  String? symbol; // 交易对
  int? symbolId;
  String? type;
  num? amount; //金额
  String? side; // ADD:划入;" + "SUB:转出
  num? afterAmount; // 变动后余额
  int? createdTime; // 时间

  MSXCopyTradeFollowerBillsItem.fromMap(Map<String, dynamic> data) {
    id = tryParseToInt(data['id']);
    accountId = tryParseToInt(data['accountId']);
    userId = tryParseToInt(data['userId']);
    coin = data['coin'];
    symbol = data['symbol'];
    symbolId = tryParseToInt(data['symbolId']);
    type = data['type'];
    amount = tryParseToNum(data['amount']);
    side = data['side'];
    afterAmount = tryParseToNum(data['afterAmount']);
    createdTime = tryParseToInt(data['createdTime']);
  }
}
