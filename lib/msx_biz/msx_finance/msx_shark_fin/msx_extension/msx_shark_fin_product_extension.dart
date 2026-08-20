import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_income_chart_widget.dart';

extension MSXFinancialProductSharkFinEX on MSXFinancialProduct {
  // 是否为鲨鱼鳍
  bool get isSharkFin {
    return MSXJCFinanceProductType.SHARK_FIN == type;
  }

  // 最大年化率
  double get maxApy => _apyList().isEmpty ? 0 : _apyList().max;
  // 最小年化率
  double get minApy => _apyList().isEmpty ? 0 : _apyList().min;
  // 获取年化率数组
  List<double> _apyList() {
    List<double> list = [];
    externalApy?.forEach((e) {
      final v = e.value?.toDouble() ?? 0;
      list.add(v);
    });
    return list;
  }

  // 最大价格
  double get maxPrice => _priceList().max;
  // 最小价格
  double get minPrice => _priceList().min;
  // 获取价格数组
  List<double> _priceList() {
    List<double> list = [];
    externalApy?.forEach((e) {
      final v = e.key?.toDouble() ?? 0;
      list.add(v);
    });
    return list;
  }

  // 获取鲨鱼鳍年化范围
  String getSharkFinApyRange() {
    final apyList = externalApy?.map((e) => e.value?.decimal.toDouble() ?? 0).toList();
    double min = apyList?.min ?? 0;
    min = [min, baseApy.toDouble()].min;
    final max = apyList?.max ?? 0;
    final minRate = min.decimal.scaleString(digits: 2);
    final maxRate = max.decimal.scaleString(digits: 2);
    final rate = max > min ? "$minRate%~$maxRate%" : "$minRate%";
    return rate;
  }
  // 获取已结束产品的实际年化
  String getFinalApyText() {
    // 实际年化没有数据，就展示参考年化
    if (baseApy <= 0 || apyList?.isEmpty == true) {
      return getSharkFinApyRange();
    }
    // 已敲出显示基础年化, 否则为实际年化 (这条已废弃)
    
    // 实际年化显示为获取到的最终年化，如果还获取不到，实际年化先显示基础年化（baseAPY）
    final apy = minYearRate > 0 ? minYearRate : baseApy;
    final apyText = apy.decimal.scaleString(digits: 2);
    // final text = kickOutFlag == true ? "$baseApyText%" : getYearRateRange();
    final text = "$apyText%";
    return text;
  }

  // 预计收益
  String getEstimateIncomeText({
    required Decimal inputAmounts,
    required MSXSharkFinIncomeChartUI chartData,
    required int maxF,
  }) {
    final amounts = inputAmounts;
    final duration = chartData.duration.decimal;
    // 实际收益=本金*实际年化*7/365
    final minIncome = amounts * chartData.baseApy.decimal * duration | 365.decimal | 100.decimal;
    final maxIncome = amounts * chartData.maxApy.decimal * duration | 365.decimal | 100.decimal;
    final minText = minIncome.formatString(digits: maxF, mode: MSXRoundingMode.floor);
    final maxText = maxIncome.formatString(digits: maxF, mode: MSXRoundingMode.floor);
    final incomeText = "$minText~$maxText";
    return incomeText;
  }
}
