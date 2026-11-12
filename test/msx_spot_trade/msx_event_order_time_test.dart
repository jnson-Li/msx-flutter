import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_extension/msx_timestamp_format_extension.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_controller/msx_event_trading_controller.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_order_widget.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  final localTime = DateTime(2025, 7, 9, 23, 5, 6);
  final milliseconds = localTime.millisecondsSinceEpoch;

  for (final entry in {
    '秒': milliseconds ~/ 1000,
    '毫秒': milliseconds,
  }.entries) {
    testWidgets('事件订单以本地时间显示${entry.key}级开仓时间', (tester) async {
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXEventOrderWidget(
              model: MSXEventTradingOrderModel(
                symbol: 'BTC_USDT',
                isHigher: true,
                price: '100',
                amount: '10',
                rate: '10%',
                bonus: '1',
                time: 1000,
                date: entry.value,
                id: 1,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('07-09 23:05:06'), findsOneWidget);
    });
  }

  test('空时间戳可由调用方显示占位', () {
    const int? missing = null;
    expect(missing.formatAsDateTimeWithoutYearOrNull, isNull);
  });
}
