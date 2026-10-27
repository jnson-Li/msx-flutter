import 'package:msx/msx_widgets/msx_market_session_tag.dart';
import 'package:msx/msx_widgets/msx_stock_quote_info.dart';

class MSXRwaKlineFinancialRow {
  const MSXRwaKlineFinancialRow(this.label, this.value);

  final String label;
  final String value;
}

/// 详情页 mock。行情和概况仍用固定数据，财务、新闻、研报已经走接口。
class MSXRwaKlineMock {
  static MSXStockQuoteData quote() {
    return const MSXStockQuoteData(
      price: '228.72',
      fiatPrice: '≈\$228.72',
      changePercent: '+0.59%',
      trend: MSXQuoteTrend.up,
      metrics: {
        MSXStockQuoteMetric.high: '229.60',
        MSXStockQuoteMetric.low: '226.50',
        MSXStockQuoteMetric.open: '226.94',
        MSXStockQuoteMetric.prevClose: '227.38',
        MSXStockQuoteMetric.turnover: '71.15亿',
        MSXStockQuoteMetric.volume: '3120.58万',
        MSXStockQuoteMetric.turnoverRate: '0.13%',
        MSXStockQuoteMetric.week52High: '236.00',
        MSXStockQuoteMetric.week52Low: '163.89',
        MSXStockQuoteMetric.allTimeHigh: '236.00',
        MSXStockQuoteMetric.allTimeLow: '0.03',
        MSXStockQuoteMetric.peTtm: '48.69',
        MSXStockQuoteMetric.peStatic: '24.05',
        MSXStockQuoteMetric.pb: '46.63',
        MSXStockQuoteMetric.bidAskRatio: '-25.36%',
        MSXStockQuoteMetric.volumeRatio: '1.05',
        MSXStockQuoteMetric.avgPrice: '228.01',
        MSXStockQuoteMetric.dividendYieldTtm: '0.12%',
        MSXStockQuoteMetric.marketCap: '5.5万亿',
        MSXStockQuoteMetric.totalShares: '241亿',
        MSXStockQuoteMetric.floatCap: '5.33万亿',
        MSXStockQuoteMetric.floatShares: '233.37亿',
        MSXStockQuoteMetric.amplitude: '1.36%',
        MSXStockQuoteMetric.dividendTtm: '0.28',
      },
    );
  }

  static const extended = MSXStockExtendedQuote(
    session: MSXMarketSession.preMarket,
    price: '226.04',
    currency: 'USD',
    change: '-0.03',
    changePercent: '-0.01%',
    trend: MSXQuoteTrend.down,
    time: '11:14',
  );

  static const overview =
      '英伟达（NVIDIA, NVDA）是全球加速计算领域的先驱。其核心竞争力在于由 GPU、CUDA 软件平台及高性能网络构建的完整 AI 生态系统。其营收主要来自数据中心业务、游戏以及专业可视化。';

  static const profile = [
    MSXRwaKlineFinancialRow('代码', 'NVDA'),
    MSXRwaKlineFinancialRow('名称', '英伟达'),
    MSXRwaKlineFinancialRow('上市时间', '1999-01-22'),
  ];

  static const keyMetrics = [
    MSXRwaKlineFinancialRow('市盈率', '--'),
    MSXRwaKlineFinancialRow('市净率', '24.04'),
    MSXRwaKlineFinancialRow('总股本', '241亿'),
    MSXRwaKlineFinancialRow('总市值', '5.5万亿'),
    MSXRwaKlineFinancialRow('52周最高', '236.00'),
    MSXRwaKlineFinancialRow('52周最低', '163.89'),
  ];
}
