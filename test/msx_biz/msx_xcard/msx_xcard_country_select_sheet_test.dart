import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_country_select_sheet.dart';

Widget _buildHostApp(Widget home, {Locale locale = const Locale('zh', 'CN')}) {
  return MaterialApp(
    locale: locale,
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
                  initialCode: '',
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
      // 初始未选择时确定按钮禁用，点选国家后启用
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const Key('xcard_country_confirm_btn')),
            )
            .onPressed,
        isNull,
      );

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

    testWidgets('全量 ISO 国家均展示对应简/繁/英文全称与手机区号，不出现两位英文缩写混排',
        (tester) async {
      final options = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['HK', 'AR', 'PK', 'AT'],
      );

      // 1. 简体中文模式：展示完整中文名与区号，不渲染裸 AR / PK / AT 缩写
      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showXCardCountrySelectSheet(
                  ctx,
                  title: '选择国家和地区',
                  options: options,
                  initialCode: 'HK',
                  showAreaCode: true,
                );
              },
              child: const Text('open_zh'),
            ),
          ),
          locale: const Locale('zh', 'CN'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open_zh'));
      await tester.pumpAndSettle();

      expect(find.text('中国香港'), findsOneWidget);
      expect(find.text('阿根廷'), findsOneWidget);
      expect(find.text('巴基斯坦'), findsOneWidget);
      expect(find.text('奥地利'), findsOneWidget);
      expect(find.text('+54'), findsOneWidget);
      expect(find.text('+92'), findsOneWidget);
      expect(find.text('+43'), findsOneWidget);
      expect(find.text('AR'), findsNothing);
      expect(find.text('PK'), findsNothing);
      expect(find.text('AT'), findsNothing);

      // 支持通过繁体关键词搜索定位对应国家
      await tester.enterText(
        find.byKey(const Key('xcard_country_search_input')),
        '奧地利',
      );
      await tester.pumpAndSettle();
      expect(find.text('奥地利'), findsOneWidget);
      expect(find.text('阿根廷'), findsNothing);

      await tester.tap(find.byKey(const Key('xcard_country_cancel_btn')));
      await tester.pumpAndSettle();

      // 2. 繁体中文模式：展示繁体全称
      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showXCardCountrySelectSheet(
                  ctx,
                  title: '選擇國家和地區',
                  options: options,
                  initialCode: 'HK',
                );
              },
              child: const Text('open_tw'),
            ),
          ),
          locale: const Locale('zh', 'TW'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open_tw'));
      await tester.pumpAndSettle();
      expect(find.text('中國香港'), findsOneWidget);
      expect(find.text('奧地利'), findsOneWidget);

      await tester.tap(find.byKey(const Key('xcard_country_cancel_btn')));
      await tester.pumpAndSettle();

      // 3. 英文模式：展示英文全称
      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showXCardCountrySelectSheet(
                  ctx,
                  title: 'Select Country',
                  options: options,
                  initialCode: 'HK',
                );
              },
              child: const Text('open_en'),
            ),
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open_en'));
      await tester.pumpAndSettle();
      expect(find.text('Hong Kong'), findsOneWidget);
      expect(find.text('Argentina'), findsOneWidget);
      expect(find.text('Pakistan'), findsOneWidget);
      expect(find.text('Austria'), findsOneWidget);
    });

    testWidgets('中国台湾(TW)通过内置静态国旗资源 TW.png 渲染国旗图标，不依赖系统 Emoji 字体',
        (tester) async {
      final options = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['HK', 'TW', 'AQ'],
      );

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                showXCardCountrySelectSheet(
                  ctx,
                  title: '选择国家和地区',
                  options: options,
                  initialCode: 'TW',
                  showAreaCode: true,
                );
              },
              child: const Text('open_tw_flag'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open_tw_flag'));
      await tester.pumpAndSettle();

      expect(find.text('中国台湾'), findsOneWidget);
      expect(find.text('+886'), findsOneWidget);

      final twFlagFinder = find.byKey(const Key('xcard_country_flag_TW'));
      expect(twFlagFinder, findsOneWidget);
      final twFlagWidget = tester.widget<MSXCountryFlagWidget>(twFlagFinder);
      expect(twFlagWidget.shortName, 'TW');

      final twImage = tester.widget<Image>(
        find.descendant(of: twFlagFinder, matching: find.byType(Image)),
      );
      expect(twImage.image, const AssetImage('assets/images/country/TW.png'));

      // 未收录本地 PNG 的小众属地（如南极洲 AQ）降级展示地球矢量占位图标，不出现裸二字码文本
      final aqFlagFinder = find.byKey(const Key('xcard_country_flag_AQ'));
      expect(aqFlagFinder, findsOneWidget);
      expect(
        find.descendant(of: aqFlagFinder, matching: find.byType(SvgPicture)),
        findsOneWidget,
      );
      expect(find.text('AQ'), findsNothing);
    });
  });
}
