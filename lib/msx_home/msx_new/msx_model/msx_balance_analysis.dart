import 'package:msx/msx_home/msx_new/msx_chart/msx_interface/msx_balance_chart_data_interface.dart';

class MSXBalanceAnalysis {
  final String totalBalanceBtc;
  final String totalBalanceUsdt;
  final String todayPnl;
  final String todayPnlRate;
  final List<MSXAssetTrendItem> trendList;

  MSXBalanceAnalysis({
    required this.totalBalanceBtc,
    required this.totalBalanceUsdt,
    required this.todayPnl,
    required this.todayPnlRate,
    required this.trendList,
  });

  factory MSXBalanceAnalysis.fromJson(Map<String, dynamic> json) {
    return MSXBalanceAnalysis(
      totalBalanceBtc: json['totalBalanceBtc'],
      totalBalanceUsdt: json['totalBalanceUsdt'],
      todayPnl: json['todayPnl'],
      todayPnlRate: json['todayPnlRate'],
      trendList: (json['trendList'] as List)
          .map(
            (e) => MSXAssetTrendItem.fromJson(e),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalBalanceBtc': totalBalanceBtc,
      'totalBalanceUsdt': totalBalanceUsdt,
      'todayPnl': todayPnl,
      'todayPnlRate': todayPnlRate,
      'trendList': trendList.map((e) => e.toJson()).toList(),
    };
  }
}

class MSXAssetTrendItem implements MSXBalanceChartTrendDataInterface {
  final int period;
  final String valuationUsdt;

  MSXAssetTrendItem({
    required this.period,
    required this.valuationUsdt,
  });

  factory MSXAssetTrendItem.fromJson(Map<String, dynamic> json) {
    return MSXAssetTrendItem(
      period: json['period'] ?? 0,
      valuationUsdt: json['valuationUsdt'] ?? '0',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'period': period,
      'valuationUsdt': valuationUsdt,
    };
  }
}
