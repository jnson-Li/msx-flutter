import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_quota/msx_data/msx_quota_prefs.dart';

void main() {
  // 行情选择回调必须保留业务类型，防止同名币对在现货、杠杆、股票之间串线。
  for (final biz in MSXBizType.values) {
    for (final etf in [true, false]) {
      test('行情选择回调 ${biz.name} ETF=$etf', () {
        final callbacks = MSXSymbolCallbackModel();
        final data =
            callbacks.get(symbol: 'fixture_usdt', bizType: biz, isEtf: etf);
        expect(data, {'symbol': 'fixture_usdt', 'bizType': biz, 'isEtf': etf});
        expect(callbacks.getSymbol(data), 'fixture_usdt');
        expect(callbacks.getBizType(data), biz);
        expect(callbacks.getEtf(data), etf);
      });
    }
  }
  test('未选择币对保持 null，缺少回调字段不生成默认业务', () {
    final callbacks = MSXSymbolCallbackModel();
    expect(
        callbacks
            .getSymbol(callbacks.get(bizType: MSXBizType.spot, isEtf: false)),
        isNull);
    expect(callbacks.getSymbol({}), isNull);
    expect(callbacks.getBizType({}), isNull);
    expect(callbacks.getEtf({}), isNull);
  });
  test('板块回调共享当前选项，可替换和清理，避免重进仍使用旧板块', () {
    final callbacks = MSXSymbolCallbackModel();
    final original = callbacks.getSpotTabSelectEvent();
    addTearDown(() => callbacks.setSpotTabSelectEvent(original));
    final first = MSXSpotTabSelectEvent(secondTab: 'USDT', thirdTab: 'hot');
    final second = MSXSpotTabSelectEvent(secondTab: 'BTC');
    callbacks.setSpotTabSelectEvent(first);
    expect(MSXSymbolCallbackModel().getSpotTabSelectEvent(), same(first));
    callbacks.setSpotTabSelectEvent(second);
    expect(callbacks.getSpotTabSelectEvent(), same(second));
    callbacks.setSpotTabSelectEvent(null);
    expect(callbacks.getSpotTabSelectEvent(), isNull);
  });
  test('自选缓存解析保持列表顺序和下划线，不使用原生存储', () {
    expect(MSXQuotaPrefs.toProxyDataLists('["btc_usdt","eth_usdt"]'),
        ['btc_usdt', 'eth_usdt']);
    expect(MSXQuotaPrefs.toProxyDataLists('[]'), isEmpty);
    expect(() => MSXQuotaPrefs.toProxyDataLists('broken-json'),
        throwsFormatException);
  });
}
