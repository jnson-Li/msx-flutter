import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 详情页依赖完整交易环境；限定汇总与逐笔区域检查，避免把所有手续费一并移除。
  // 两个产品各自复用一个页面，此检查同时约束普通及RWA入口的最终布局声明。
  test('spot and RWA spot omit summary fee but retain per-fill fee', () {
    final page = File(
      'lib/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_history_order_detail_widget.dart',
    ).readAsStringSync();
    expect(page, contains('final MSXSpotProduct product;'));
    expect(page, contains('product: widget.product,'));
    final header = page.substring(page.indexOf('Widget _getHead('),
        page.indexOf('Future<void> _loadHeaderLogo('));
    expect(header, isNot(contains('fee_softnote')));
    expect(header, isNot(contains('deductServices')));
    expect(header, contains('spot_create_order_time'));
    expect(header, contains('spot_traded_details'));
    final fills = File(
      'lib/msx_spot_trade/msx_all_order/msx_item/msx_spot/msx_history_deal_item.dart',
    ).readAsStringSync();
    final details =
        fills.substring(fills.indexOf('Widget _getDetailPageBody('));
    expect(details, contains('fee_softnote'));
    expect(details, contains(r'${itemModel?.fee} $feeCurrency'));
  });

  test('futures and RWA futures omit summary fee but retain per-fill fee', () {
    final page = File(
      'lib/msx_biz/msx_futures/msx_pages/msx_futures_history_limit_detail.dart',
    ).readAsStringSync();
    expect(page, contains('final MSXKlineMarketType coinType;'));
    final summary = page.substring(page.indexOf('Widget _secondSection()'),
        page.indexOf('Widget _planSecondSection()'));
    expect(summary, isNot(contains('formatFuturesOrderFee')));
    expect(summary, isNot(contains('context.l10n().fee')));
    expect(summary, contains('realized_pnl'));
    expect(summary, contains('finance_create_time'));
    final fills = page.substring(page.indexOf('Widget _thirdSection('));
    expect(fills, contains('formatFuturesFee('));
    expect(fills, contains('fee_softnote'));
    expect(fills, contains('tradeInfo.fee'));
  });
}
