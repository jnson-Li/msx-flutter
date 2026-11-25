
class MSXProfitLossAnalysisModel {
  MSXProfitLossAnalysisModel({
      this.totalBalanceBtc, 
      this.totalBalanceUsdt, 
      this.todayPnl,
      this.todayPnlBtc,
      this.todayPnlRate, 
      this.quoteCurrency,
      this.trendList,
  });

  MSXProfitLossAnalysisModel.fromJson(dynamic json) {
    totalBalanceBtc = json['totalBalanceBtc'];
    totalBalanceUsdt = json['totalBalanceUsdt'];
    todayPnl = json['todayPnl'];
    todayPnlBtc = json['todayPnlBtc'];
    todayPnlRate = json['todayPnlRate'];
    quoteCurrency = json['quoteCurrency'];
    if (json['trendList'] != null) {
      trendList = [];
      json['trendList'].forEach((v) {
        trendList?.add(MSXTrendList.fromJson(v));
      },
      );
    }
  }
  ///总资产Btc
  String? totalBalanceBtc;
  ///总资产折U
  String? totalBalanceUsdt;
  ///今日盈亏折U
  String? todayPnl;
  ///今日盈亏BTC
  String? todayPnlBtc;
  ///今日盈亏率
  String? todayPnlRate;
  ///计价币种
  String? quoteCurrency;
  List<MSXTrendList>? trendList;

  MSXProfitLossAnalysisModel copyWith({  String? totalBalanceBtc,
  String? totalBalanceUsdt,
  String? todayPnl,
  String? todayPnlBtc,
  String? todayPnlRate,
  String? quoteCurrency,
  List<MSXTrendList>? trendList,
}) => MSXProfitLossAnalysisModel(  totalBalanceBtc: totalBalanceBtc ?? this.totalBalanceBtc,
  totalBalanceUsdt: totalBalanceUsdt ?? this.totalBalanceUsdt,
  todayPnl: todayPnl ?? this.todayPnl,
  todayPnlBtc: todayPnlBtc??this.todayPnlBtc,
  todayPnlRate: todayPnlRate ?? this.todayPnlRate,
  quoteCurrency: quoteCurrency ?? this.quoteCurrency,
  trendList: trendList ?? this.trendList,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['totalBalanceBtc'] = totalBalanceBtc;
    map['totalBalanceUsdt'] = totalBalanceUsdt;
    map['todayPnl'] = todayPnl;
    map['todayPnlBtc']=todayPnlBtc;
    map['todayPnlRate'] = todayPnlRate;
    map['quoteCurrency'] = quoteCurrency;
    if (trendList != null) {
      map['trendList'] = trendList?.map((v) => v.toJson()).toList();
    }
    return map;
  }

}

/// period : 1755072000000
/// valuationUsdt : "0.0000"

class MSXTrendList {
  MSXTrendList({
      this.period, 
      this.valuationUsdt,});

  MSXTrendList.fromJson(dynamic json) {
    period = json['period'];
    valuationUsdt = json['valuationUsdt'];
  }
  num? period;
  String? valuationUsdt;
MSXTrendList copyWith({  num? period,
  String? valuationUsdt,
}) => MSXTrendList(  period: period ?? this.period,
  valuationUsdt: valuationUsdt ?? this.valuationUsdt,
);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['period'] = period;
    map['valuationUsdt'] = valuationUsdt;
    return map;
  }

}