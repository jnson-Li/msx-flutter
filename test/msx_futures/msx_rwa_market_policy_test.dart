import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_rwa/msx_rwa_market_policy.dart';

void main() {
  test('RWA cannot load ordinary copy trade state', () {
    expect(shouldLoadOrdinaryCopyTrade(MSXKlineMarketType.rwaFutures), isFalse);
  });
  test('existing futures markets retain their original copy trade policy', () {
    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.cType,
      MSXKlineMarketType.simUType,
      MSXKlineMarketType.simCType
    ]) {
      expect(shouldLoadOrdinaryCopyTrade(market), isTrue);
    }
  });
  test('trade refresh, subscription and tab paths use market policy', () {
    final source = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    // Supplemental wiring check: the sole unscoped refresh is inside the guarded helper.
    expect(
        RegExp(r'(?<!// )refreshFuturesCopyTradeProvider\(\);')
            .allMatches(source)
            .length,
        1);
    expect(
        source, contains('if (shouldLoadOrdinaryCopyTrade(widget.coinType))'));
    expect(
        source,
        contains(
            'copyTradeDelegate: shouldLoadOrdinaryCopyTrade(widget.coinType) ? this : null'));
    expect(
        source, contains('if (!shouldLoadOrdinaryCopyTrade(widget.coinType))'));
    // 全局跟单切页事件不能让 RWA 进入普通合约跟单页。
    final eventStart = source.indexOf('eventBus.onSticky<MSXFuturesTabSelectEvent>()');
    final eventEnd = source.indexOf('eventBus.on<MSXJCFuturesPositionNotification>()', eventStart);
    expect(eventStart, greaterThanOrEqualTo(0));
    expect(eventEnd, greaterThan(eventStart));
    expect(source.substring(eventStart, eventEnd),
        contains('if (!shouldLoadOrdinaryCopyTrade(widget.coinType)) return;'));
    final tab = File(
            'lib/msx_home_futures/msx_widgets/msx_futures_trade_tab_widget.dart')
        .readAsStringSync();
    expect(tab, contains('if (!shouldLoadOrdinaryCopyTrade(_coinType)'));
  });
}
