// 资产盈亏分析
import 'package:msx/msx_common/msx_int_extension.dart';

class MSXProfitLossStats {
  // 返回时间戳 精确到时分秒
  int? updateTime;

  /// 总资产折usdt
  String? totalAsset;

  /// 总资产折btc
  String? totalAssetBtc;

  /// 今日盈亏
  String? todayProfitLoss;

  /// 今日盈亏率
  String? todayProfitLossRate;

  /// 7日盈亏
  String? weekProfitLoss;

  /// 7日盈亏率
  String? weekProfitLossRate;

  /// 30日盈亏
  String? monthProfitLoss;

  /// 30日盈亏率
  String? monthProfitLossRate;

  MSXProfitLossStats({
    this.updateTime,
    this.totalAsset,
    this.totalAssetBtc,
    this.todayProfitLoss,
    this.todayProfitLossRate,
    this.weekProfitLoss,
    this.weekProfitLossRate,
    this.monthProfitLoss,
    this.monthProfitLossRate,
  });

  MSXProfitLossStats.fromJson(Map<String, dynamic> json) {
    updateTime = tryParseToInt(json['updateTime']);
    totalAsset = json['totalAsset'].toString();
    totalAssetBtc = json['totalAssetBtc'].toString();
    todayProfitLoss = json['todayProfitLoss'].toString();
    todayProfitLossRate = json['todayProfitLossRate'].toString();
    weekProfitLoss = json['weekProfitLoss'].toString();
    weekProfitLossRate = json['weekProfitLossRate'].toString();
    monthProfitLoss = json['monthProfitLoss'].toString();
    monthProfitLossRate = json['monthProfitLossRate'].toString();
  }
}

/// 盈亏分析图表
class MSXAnalysisChartModel {
  /// 时间
  int? bizDate;

  /// 累计收益率
  String? totalIncomeRate;

  /// btc价格累计涨跌率
  String? totalBtcUpDownRate;

  /// 累计收益额
  String? totalIncome;

  /// 总资产估值
  String? totalValuation;

  String? totalProfitLoss;

  String? dayProfitLoss;

  String? netTransfer;

  String? initialAsset;

  MSXAnalysisChartModel({
    this.bizDate,
    this.totalIncomeRate,
    this.totalBtcUpDownRate,
    this.totalIncome,
    this.totalValuation,
    this.totalProfitLoss,
    this.dayProfitLoss,
    this.netTransfer,
    this.initialAsset,
  });

  MSXAnalysisChartModel.fromJson(Map<String, dynamic> json) {
    bizDate = tryParseToInt(json['bizDate']);
    totalIncomeRate = json['totalIncomeRate'].toString();
    totalBtcUpDownRate = json['totalBtcUpDownRate'].toString();
    totalIncome = json['totalIncome'].toString();
    totalValuation = json['totalValuation'].toString();
    totalProfitLoss = json['totalProfitLoss'].toString();
    dayProfitLoss = json['dayProfitLoss'].toString();
    netTransfer = json['netTransfer'].toString();
    initialAsset = json['initialAsset'].toString();
  }
}

/// 盈亏分析列表
class MSXAnalysisListModel {
  /// 当前页码
  int? page;

  /// 每页大小
  int? pageSize;

  /// 数据总条数
  int? total;

  /// 数据内容
  List<MSXAnalysisListItemModel>? list;

  MSXAnalysisListModel({
    this.page,
    this.pageSize,
    this.total,
    this.list,
  });

  MSXAnalysisListModel.fromJson(Map<String, dynamic> json) {
    page = tryParseToInt(json['page']);
    pageSize = tryParseToInt(json['pageSize']);
    total = tryParseToInt(json['total']);
    final listJson = json['list'];
    if (listJson is List) {
      list = listJson.map(
        (e) => MSXAnalysisListItemModel.fromJson(e),
      ).toList();
    }
  }
}

class MSXAnalysisListItemModel {
  /// 时间
  String? bizDate;

  /// 每日盈亏
  num? dayProfitLoss;

  /// 日初资产
  String? initialAsset;

  /// 净划入
  String? netTransfer;

  /// 累计盈亏
  String? totalProfitLoss;

  MSXAnalysisListItemModel({
    this.bizDate,
    this.dayProfitLoss,
    this.initialAsset,
    this.netTransfer,
    this.totalProfitLoss,
  });

  MSXAnalysisListItemModel.fromJson(Map<String, dynamic> json) {
    bizDate = json['bizDate'].toString();
    dayProfitLoss = tryParseToNum(json['dayProfitLoss']);
    initialAsset = json['initialAsset'].toString();
    netTransfer = json['netTransfer'].toString();
    totalProfitLoss = json['totalProfitLoss'].toString();
  }
}

/// 资产分布
class MSXAnalysisDistributeModel {
  /// 币种
  String? currency;

  /// 占比
  String? proportion;

  String? amount;

  String? value;

  MSXAnalysisDistributeModel({
    this.currency,
    this.proportion,
    this.amount,
    this.value,
  });

  MSXAnalysisDistributeModel.fromJson(Map<String, dynamic> json) {
    currency = json['currency'].toString();
    proportion = json['proportion'].toString();
    amount = json['amount'].toString();
    value = json['value'].toString();
  }
}

/// 合约资产盈亏统计
class MSXAnalysisFutureDataModel {
  /// 总盈利
  String? totalProfit;

  /// 总亏损
  String? totalLoss;

  /// 净盈利/亏损
  String? netProfit;

  /// 盈利天数
  int? profitNum;

  /// 亏损天数
  int? lossNum;

  MSXAnalysisFutureDataModel({
    this.totalProfit,
    this.totalLoss,
    this.netProfit,
    this.profitNum,
    this.lossNum,
  });

  MSXAnalysisFutureDataModel.fromJson(Map<String, dynamic> json) {
    totalProfit = json['totalProfit'].toString();
    totalLoss = json['totalLoss'].toString();
    netProfit = json['netProfit'].toString();
    profitNum = tryParseToInt(json['profitNum']);
    lossNum = tryParseToInt(json['lossNum']);
  }
}
