import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_uri_routers.dart';

void main() {
  test('外链 product=rwa 进入 RWA 现货全部订单', () {
    expect(
      msxSpotMarginOrderDeepLink(bizType: 'SPOT', product: 'rwa'),
      '/spot/spot-margin-order?bizType=SPOT&product=rwa',
    );
  });

  test('外链缺省或未知 product 仍进入币币现货全部订单', () {
    expect(
      msxSpotMarginOrderDeepLink(bizType: 'SPOT'),
      '/spot/spot-margin-order?bizType=SPOT&product=spot',
    );
    expect(
      msxSpotMarginOrderDeepLink(bizType: 'SPOT', product: 'unknown'),
      '/spot/spot-margin-order?bizType=SPOT&product=spot',
    );
  });

  test('外链仍按 bizType 区分现货和杠杆', () {
    expect(
      msxSpotMarginOrderDeepLink(bizType: 'LEVER', product: 'rwa'),
      '/spot/spot-margin-order?bizType=LEVER&product=rwa',
    );
    expect(
      msxSpotMarginOrderDeepLink(),
      '/spot/spot-margin-order?bizType=SPOT&product=spot',
    );
  });
}
