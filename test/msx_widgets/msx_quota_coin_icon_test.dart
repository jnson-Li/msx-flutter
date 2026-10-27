import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

void main() {
  group('MSXQuotaCoinIcon.fallbackInitial', () {
    test('空 symbol 返回空串', () {
      expect(MSXQuotaCoinIcon.fallbackInitial(null), '');
      expect(MSXQuotaCoinIcon.fallbackInitial(''), '');
      expect(MSXQuotaCoinIcon.fallbackInitial('   '), '');
    });

    test('取币种 symbol 首字母并转大写', () {
      expect(MSXQuotaCoinIcon.fallbackInitial('btc'), 'B');
      expect(MSXQuotaCoinIcon.fallbackInitial('ETH'), 'E');
      expect(MSXQuotaCoinIcon.fallbackInitial(' btc_usdt'), 'B');
    });
  });

  testWidgets('无 logo 时展示灰色圆和 symbol 首字母', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MSXQuotaCoinIcon(logo: '', symbol: 'btc'),
        ),
      ),
    );

    expect(find.text('B'), findsOneWidget);
    expect(find.byType(Container), findsWidgets);
  });
}
