import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_open_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_country_select_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';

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

    testWidgets('全量 ISO 国家均展示对应简/繁/英文全称与手机区号，不出现两位英文缩写混排', (tester) async {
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

      // 未收录本地 PNG 的小众属地（如南极洲 AQ）配置 flagcdn 远程兜底，离线测试环境下降级展示地球矢量占位图标，不出现裸二字码文本
      final aqFlagFinder = find.byKey(const Key('xcard_country_flag_AQ'));
      expect(aqFlagFinder, findsOneWidget);
      expect(
        find.descendant(of: aqFlagFinder, matching: find.byType(SvgPicture)),
        findsOneWidget,
      );
      expect(find.text('AQ'), findsNothing);
    });

    testWidgets(
        'Kosovo(XK) 与 Mayotte(YT) 挂载 Web 同源 flagcdn 远程国旗兜底，历史保留码映射规范国旗且不改写选中业务码',
        (tester) async {
      MSXXCardCountryOption? selected;
      final options = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['XK', 'YT', 'FX'],
      );

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                selected = await showXCardCountrySelectSheet(
                  ctx,
                  title: 'Select Country',
                  options: options,
                  initialCode: '',
                );
              },
              child: const Text('open_flag_fallback'),
            ),
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('open_flag_fallback'));
      await tester.pumpAndSettle();

      expect(find.text('Kosovo'), findsOneWidget);
      expect(find.text('Mayotte'), findsOneWidget);

      // 1. 验证 Kosovo(XK) 与 Mayotte(YT) 透传 flagcdn.com 远程 URL 并挂载 CachedNetworkImage
      final xkFlagFinder = find.byKey(const Key('xcard_country_flag_XK'));
      final xkFlagWidget = tester.widget<MSXCountryFlagWidget>(xkFlagFinder);
      expect(xkFlagWidget.shortName, 'XK');
      expect(xkFlagWidget.flagUrl, 'https://flagcdn.com/w40/xk.png');
      expect(xkFlagWidget.fit, BoxFit.cover);
      expect(xkFlagWidget.isCircle, isTrue);
      final xkCachedImg = tester.widget<CachedNetworkImage>(
        find.descendant(
          of: xkFlagFinder,
          matching: find.byType(CachedNetworkImage),
        ),
      );
      expect(xkCachedImg.imageUrl, 'https://flagcdn.com/w40/xk.png');

      final ytFlagFinder = find.byKey(const Key('xcard_country_flag_YT'));
      final ytFlagWidget = tester.widget<MSXCountryFlagWidget>(ytFlagFinder);
      expect(ytFlagWidget.shortName, 'YT');
      expect(ytFlagWidget.flagUrl, 'https://flagcdn.com/w40/yt.png');
      final ytCachedImg = tester.widget<CachedNetworkImage>(
        find.descendant(
          of: ytFlagFinder,
          matching: find.byType(CachedNetworkImage),
        ),
      );
      expect(ytCachedImg.imageUrl, 'https://flagcdn.com/w40/yt.png');

      // 2. 验证历史保留码 FX 映射 FR 本地静态国旗 FR.png，且选中确认仍返回原始业务码 FX
      final fxFlagFinder = find.byKey(const Key('xcard_country_flag_FX'));
      final fxFlagWidget = tester.widget<MSXCountryFlagWidget>(fxFlagFinder);
      expect(fxFlagWidget.shortName, 'FR');
      expect(fxFlagWidget.flagUrl, 'https://flagcdn.com/w40/fr.png');
      final fxLocalImg = tester.widget<Image>(
        find.descendant(of: fxFlagFinder, matching: find.byType(Image)),
      );
      expect(
          fxLocalImg.image, const AssetImage('assets/images/country/FR.png'));

      await tester.tap(find.byKey(const Key('xcard_country_option_FX')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('xcard_country_confirm_btn')));
      await tester.pumpAndSettle();
      expect(selected?.code, 'FX');
    });

    testWidgets('开卡第1步选国籍、第2步选区号与选居住国三个弹窗及回显框在日/韩/西/泰等非中英语种下均展示对应多语言国家名并支持母语搜索',
        (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['JP', 'KR', 'US', 'XK'];
          }
          if (path == '/api/xcard/card/v2/region-options') {
            return [
              {
                'code': 'JP-13',
                'name': 'Tokyo',
                'country': 'JP',
                'parentCode': '0'
              },
              {
                'code': 'US-CA',
                'name': 'California',
                'country': 'US',
                'parentCode': '0'
              },
              {
                'code': 'XK-01',
                'name': 'Pristina',
                'country': 'XK',
                'parentCode': '0'
              },
            ];
          }
          return const <dynamic>[];
        },
      );
      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        repository: repo,
      );
      await ctrl.loadInitialRegions();

      // 1. 日语环境 (ja)：第 1 步「选择国家或地区」页选国籍弹窗与回显
      await tester.pumpWidget(
        MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('ja'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardOpenCardPage(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('xcard_open_card_nationality_selector')),
      );
      await tester.pumpAndSettle();

      expect(find.text('日本'), findsOneWidget);
      expect(find.text('韓国'), findsOneWidget);
      expect(find.text('アメリカ合衆国'), findsOneWidget);
      expect(find.text('コソボ'), findsOneWidget);
      expect(find.text('United States'), findsNothing);

      // 支持输入日语「コソボ」过滤出 XK 并确认回显
      await tester.enterText(
        find.byKey(const Key('xcard_country_search_input')),
        'コソボ',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('xcard_country_option_XK')),
          matching: find.text('コソボ'),
        ),
        findsOneWidget,
      );
      expect(find.text('日本'), findsNothing);

      await tester.tap(find.byKey(const Key('xcard_country_option_XK')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('xcard_country_confirm_btn')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('xcard_open_card_nationality_selector')),
          matching: find.text('コソボ'),
        ),
        findsOneWidget,
      );

      // 2. 西班牙语环境 (es)：第 2 步「提交身份证明材料」页选手机区号弹窗与账单地址选国家弹窗
      ctrl.step.value = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('es'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardOpenCardPage(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 2a. 打开手机区号弹窗：验证西班牙语国家名与 +区号 同时展示且支持西语搜索
      final areaSelector =
          find.byKey(const Key('xcard_open_card_area_code_selector'));
      await tester.ensureVisible(areaSelector);
      await tester.tap(areaSelector);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('xcard_country_search_input')),
        'Japón',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('xcard_country_option_JP')),
          matching: find.text('Japón'),
        ),
        findsOneWidget,
      );
      expect(find.text('+81'), findsOneWidget);

      await tester.tap(find.byKey(const Key('xcard_country_option_JP')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('xcard_country_confirm_btn')));
      await tester.pumpAndSettle();
      expect(ctrl.areaCode.value, '+81');

      // 2b. 打开账单地址国家/地区选择弹窗：验证西班牙语国家名展示及选中回显
      final resSelector =
          find.byKey(const Key('xcard_open_card_residence_selector'));
      await tester.ensureVisible(resSelector);
      await tester.tap(resSelector);
      await tester.pumpAndSettle();

      expect(find.text('Estados Unidos'), findsOneWidget);
      expect(find.text('Japón'), findsOneWidget);

      await tester.tap(find.byKey(const Key('xcard_country_option_US')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('xcard_country_confirm_btn')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: resSelector,
          matching: find.text('Estados Unidos'),
        ),
        findsOneWidget,
      );
    });
  });
}
