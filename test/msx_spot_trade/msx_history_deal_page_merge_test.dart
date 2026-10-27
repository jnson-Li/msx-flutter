import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_history_deal_page_merge.dart';

void main() {
  test('refresh replaces the previous page even when more history exists', () {
    expect(
      mergeHistoryDealPage(['old-1', 'old-2'], ['new-1'], isRefresh: true),
      ['new-1'],
    );
  });

  test('loading another page appends to the current records', () {
    expect(
      mergeHistoryDealPage(['page-1'], ['page-2'], isRefresh: false),
      ['page-1', 'page-2'],
    );
  });
}
