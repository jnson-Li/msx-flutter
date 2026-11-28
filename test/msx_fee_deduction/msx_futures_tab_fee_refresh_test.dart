import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';

import 'msx_fee_deduction_controller_test.dart' show FakeFeeSource;
import 'msx_fee_deduction_model_test.dart' show feeOverviewJson;

void main() {
  test('selecting a retained futures tab explicitly refreshes fee overview',
      () {
    // 页面依赖完整交易运行环境；接线断言补充下面的请求行为测试，防止保活页遗漏入口。
    final trade =
        File('lib/msx_spot_trade/msx_main_trade_page.dart').readAsStringSync();
    expect(
      trade,
      matches(
        r'if \(changed\) \{\s*'
        r'_prepareSelectedFuturesAnnouncements\(index\);\s*'
        r'_scheduleSelectedAccountValidation\(\);\s*\}',
      ),
    );
    expect(
        trade,
        contains(
            '_futuresPageKey.currentState?.validateAccountOnTradeTabSelected()'));
    final page = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    final start = page.indexOf('void validateAccountOnTradeTabSelected()');
    expect(start, greaterThanOrEqualTo(0));
    final body = page.substring(start, page.indexOf('\n  }', start));
    expect(body, contains('if (!mounted) return;'));
    expect(body, contains('_fetchTradeDeductionFee();'));
  });

  for (final product in ['CRYPTO_FUTURES', 'RWA_FUTURES']) {
    test('$product reloads retained overview and coalesces in-flight loads',
        () async {
      String? identity = 'account-a';
      final source = FakeFeeSource();
      final controller = MSXFeeDeductionController(
          source: source, accountIdentity: () => identity);
      addTearDown(controller.dispose);
      final target = MSXFeeDeductionTarget(
          productLine: product,
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: product);

      // 再次选中同一交易对必须重新读取服务端偏好；连续生命周期事件合并在途请求。
      await controller.load(target);
      expect(controller.overview!.enabled, false);
      expect(controller.waitingForInitialOverview, false);
      final response = Completer<MSXFeeDeductionOverview>();
      source.read = (requested) {
        expect(requested.productLine, product);
        expect(requested.symbolId, '640');
        return response.future;
      };
      final refresh = controller.load(target);
      expect(controller.waitingForInitialOverview, false);
      await controller.load(target);
      expect(source.loads, 2);
      response.complete(MSXFeeDeductionOverview.fromJson(
          feeOverviewJson(productLine: product, enabled: true, version: '1')));
      await refresh;
      expect(controller.overview!.enabled, true);
      expect(controller.overview!.version, '1');

      identity = null;
      await controller.load(target);
      expect(source.loads, 2);
      expect(controller.overview, isNull);
      expect(controller.waitingForInitialOverview, false);
    });
  }
}
