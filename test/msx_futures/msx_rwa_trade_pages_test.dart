import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RWA view listens to its own market rather than the U-based market', () {
    final source = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    final start = source.indexOf('    _subMarketSymbolM = ref.listenManual(');
    final end = source.indexOf('    _subGetHttpPositions =', start);
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final listeners = source.substring(start, end);
    expect('futuresStateProvider(type: widget.coinType)'.allMatches(listeners),
        hasLength(2));
    expect(listeners, isNot(contains('MSXKlineMarketType.uType')));
    expect(source, contains('_subMarketSymbolM?.close()'));
    expect(source, contains('_subMarketAllPositionList?.close()'));
  });

  test('trade market isolation remains wired after list and chart withdrawal',
      () {
    // 币对列表和 K线交给其他同事维护；主交易页仍独立加载配置、收藏和杠杆模式。
    final trade = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    final header =
        File('lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart')
            .readAsStringSync();
    // RWA 配置统一走共享 Repository；普通 U/币本位仍走对应的配置接口。
    expect(trade, contains('widget.coinType == MSXKlineMarketType.rwaFutures\n'
        '        ? await MSXFuturesMarketDataRepository.instance\n'
        '            .load(widget.coinType, refresh: noCache)'));
    expect(trade, contains('getFuturesUMarketConfigList(noCache: noCache)'));
    expect(trade, contains('getFuturesBMarketConfigList(noCache: noCache)'));
    expect(trade, contains('getOptionalList(marketType: widget.coinType)'));
    expect(trade, contains('leverModelProvider(widget.coinType)'));
    expect(header, contains('type: 0, marketType: _coinType'));
    expect(header, contains('type: 1, marketType: _coinType'));
    expect(header, contains('getOptionalList(marketType: _coinType)'));
  });
}
