import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_country_select_sheet.dart';

Widget _buildHostApp(Widget home) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: home),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  group('MSXXCardCountrySelectSheet 国家与手机区号选择弹窗测试', () {
    testWidgets('支持展示国旗与手机区号、按关键词搜索过滤并返回选中项', (tester) async {
      MSXXCardCountryOption? selected;
      final options = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['HK', 'SG', 'JP'],
      );

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                selected = await showXCardCountrySelectSheet(
                  ctx,
                  title: '选择国籍',
                  options: options,
                  initialCode: 'HK',
                  showAreaCode: true,
                );
              },
              child: const Text('open_country'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open_country'));
      await tester.pumpAndSettle();

      expect(find.text('中国香港'), findsOneWidget);
      expect(find.text('+852'), findsOneWidget);
      expect(find.text('新加坡'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('xcard_country_search_input')),
        'Singapore',
      );
      await tester.pumpAndSettle();

      expect(find.text('新加坡'), findsOneWidget);
      expect(find.text('中国香港'), findsNothing);

      await tester.tap(find.byKey(const Key('xcard_country_option_SG')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('xcard_country_confirm_btn')));
      await tester.pumpAndSettle();

      expect(selected?.code, 'SG');
      expect(selected?.areaCode, '65');
    });
  });
}
