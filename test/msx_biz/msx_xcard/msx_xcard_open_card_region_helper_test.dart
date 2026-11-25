import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_iso_regions_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';

void main() {
  group('MSXXCardOpenCardRegionHelper 国家区号、红区与省市级联测试', () {
    test('isRedMarket 与 documentTypesForNationality 对齐 Web 端 17 国红区及香港证件规则',
        () {
      const expectedRedMarkets = <String>[
        'BD',
        'BY',
        'CN',
        'CU',
        'IN',
        'ID',
        'IR',
        'IQ',
        'KP',
        'MA',
        'NP',
        'RU',
        'LK',
        'SY',
        'TR',
        'UA',
        'US',
      ];
      expect(
        MSXXCardOpenCardRegionHelper.redMarketCountries,
        expectedRedMarkets.toSet(),
      );
      for (final code in expectedRedMarkets) {
        expect(MSXXCardOpenCardRegionHelper.isRedMarket(code), isTrue);
        expect(
          MSXXCardOpenCardRegionHelper.isRedMarket(code.toLowerCase()),
          isTrue,
        );
      }

      // HK 与 SG 均不在红区列表中，无需展示 POA
      expect(MSXXCardOpenCardRegionHelper.isRedMarket('HK'), isFalse);
      expect(MSXXCardOpenCardRegionHelper.isRedMarket('hk'), isFalse);
      expect(MSXXCardOpenCardRegionHelper.isRedMarket('SG'), isFalse);
      expect(MSXXCardOpenCardRegionHelper.isRedMarket(''), isFalse);
      expect(MSXXCardOpenCardRegionHelper.isRedMarket(null), isFalse);

      // 证件类型对齐 Web DOCUMENT_TYPES，且仅 HK 开放 HK_HKID
      expect(
        MSXXCardOpenCardRegionHelper.documentTypesForNationality('HK'),
        ['PASSPORT', 'GOVERNMENT_ISSUED_ID_CARD', 'DLN', 'HK_HKID'],
      );
      expect(
        MSXXCardOpenCardRegionHelper.documentTypesForNationality('US'),
        ['PASSPORT', 'GOVERNMENT_ISSUED_ID_CARD', 'DLN'],
      );
      expect(
        MSXXCardOpenCardRegionHelper.documentTypesForNationality('SG'),
        ['PASSPORT', 'GOVERNMENT_ISSUED_ID_CARD', 'DLN'],
      );
    });

    test('buildCountryOptions 支持全量 ISO 国家中繁英名称映射、Web 默认 203 国顺序与手机区号过滤', () {
      final options = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['HK', 'SG', 'AR', 'PK', 'AT', 'TR', 'AD', 'ZZ'],
      );
      expect(
        options.map((e) => e.code).toList(),
        ['HK', 'SG', 'AR', 'PK', 'AT', 'TR', 'AD', 'ZZ'],
      );
      expect(options[0].nameZh, '中国香港');
      expect(options[0].displayNameForLanguage('zh_TW'), '中國香港');
      expect(options[0].displayNameForLanguage('en'), 'Hong Kong');
      expect(options[0].areaCode, '852');
      expect(options[0].flagEmoji, '🇭🇰');

      expect(options[1].nameEn, 'Singapore');

      // 原 32 国表外的国家均应映射完整简/繁/英名称与手机区号，不再退化为两位英文缩写
      expect(options[2].nameZh, '阿根廷');
      expect(options[2].areaCode, '54');
      expect(options[3].nameZh, '巴基斯坦');
      expect(options[3].areaCode, '92');
      expect(options[4].nameZh, '奥地利');
      expect(options[4].displayNameForLanguage('zh_TW'), '奧地利');
      expect(options[4].displayNameForLanguage('en'), 'Austria');
      expect(options[4].areaCode, '43');
      expect(options[5].nameZh, '土耳其');
      expect(options[5].areaCode, '90');
      expect(options[6].nameZh, '安道尔');
      expect(options[6].areaCode, '376');

      // 未知合成代码仍兜底原值且可被 onlyWithAreaCode 过滤
      expect(options[7].code, 'ZZ');
      expect(options[7].areaCode, isEmpty);

      final areaOnly = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['HK', 'AR', 'AN', 'ZZ'],
        onlyWithAreaCode: true,
      );
      expect(areaOnly.map((e) => e.code).toList(), ['HK', 'AR']);

      // 未传白名单时默认对齐 Web tel-phone.js 203 国顺序，且全部具备本地化中文名
      final webDefault = MSXXCardOpenCardRegionHelper.buildCountryOptions();
      expect(webDefault.length, 203);
      expect(
        webDefault.take(5).map((e) => e.code).toList(),
        ['AU', 'BD', 'KH', 'CN', 'HK'],
      );
      expect(webDefault.last.code, 'ZM');
      for (final item in webDefault) {
        expect(item.nameZh, isNot(equals(item.code)));
        expect(item.areaCode, isNotEmpty);
      }
    });

    test(
        'countryCodesInTowns 递归提取合法两位国家码，statesForCountry 与 cityOptionsForState 级联解析正确',
        () {
      final sampleTowns = [
        {
          'code': 'JP-13',
          'name': 'Tokyo',
          'country': 'JP',
          'parentCode': '0',
          'children': [
            {
              'code': 'JP-13-01',
              'name': 'Shinjuku',
              'country': 'JP',
              'parentCode': 'JP-13',
            },
            {
              'code': 'JP-13-02',
              'name': 'Shibuya',
              'country': 'ar',
              'parentCode': 'JP-13',
            },
          ],
        },
        {
          'code': 'SG-01',
          'name': 'Central Region',
          'country': 'SG',
          'parentCode': '0',
          'children': [],
        },
        {
          'code': 'BAD-01',
          'name': 'Invalid Country Code',
          'country': 'INVALID',
          'parentCode': '0',
          'children': [
            {
              'code': 'BAD-02',
              'name': 'Numeric Code',
              'country': '12',
              'parentCode': 'BAD-01',
            },
          ],
        },
      ];

      expect(
        MSXXCardOpenCardRegionHelper.countryCodesInTowns(sampleTowns),
        ['JP', 'AR', 'SG'],
      );

      final jpStates =
          MSXXCardOpenCardRegionHelper.statesForCountry(sampleTowns, 'jp');
      expect(jpStates.length, 1);
      expect(jpStates.first.name, 'Tokyo');

      final citiesByCode =
          MSXXCardOpenCardRegionHelper.cityOptionsForState(jpStates, 'JP-13');
      expect(citiesByCode.map((e) => e.name).toList(), ['Shinjuku', 'Shibuya']);

      final citiesByName =
          MSXXCardOpenCardRegionHelper.cityOptionsForState(jpStates, 'Tokyo');
      expect(citiesByName.length, 2);

      // 手输小写州/省名称忽略大小写匹配对应城市列表
      final citiesByLowerName =
          MSXXCardOpenCardRegionHelper.cityOptionsForState(jpStates, 'tokyo');
      expect(
        citiesByLowerName.map((e) => e.name).toList(),
        ['Shinjuku', 'Shibuya'],
      );

      // 无下级 children 的一级地区（如新加坡 Central Region）对齐 Web 回退自身作为城市候选
      final sgStates =
          MSXXCardOpenCardRegionHelper.statesForCountry(sampleTowns, 'SG');
      final sgCities = MSXXCardOpenCardRegionHelper.cityOptionsForState(
        sgStates,
        'central region',
      );
      expect(sgCities.map((e) => e.name).toList(), ['Central Region']);
    });

    test(
        'resolveFlagShortName 与 resolveFlagFallbackUrl 对齐 Web flagcdn 兜底并兼容历史保留码',
        () {
      // 1. 本地未内置 PNG 的现行地区（Kosovo XK、Mayotte YT、Cuba CU）生成 Web 同源 flagcdn URL
      final nonLocalOptions = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['XK', 'YT', 'CU'],
      );
      expect(nonLocalOptions[0].code, 'XK');
      expect(nonLocalOptions[0].flagShortName, 'XK');
      expect(
          nonLocalOptions[0].flagFallbackUrl, 'https://flagcdn.com/w40/xk.png');
      expect(nonLocalOptions[1].code, 'YT');
      expect(nonLocalOptions[1].flagShortName, 'YT');
      expect(
          nonLocalOptions[1].flagFallbackUrl, 'https://flagcdn.com/w40/yt.png');
      expect(
          nonLocalOptions[2].flagFallbackUrl, 'https://flagcdn.com/w40/cu.png');
      expect(
        MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl(' xk '),
        'https://flagcdn.com/w40/xk.png',
      );

      // 2. 历史过渡码与例外保留码映射至现行规范二字码，直接命中本地 PNG 或有效 flagcdn 旗帜，同时保留原始业务 code
      final aliasOptions = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['FX', 'BU', 'TP', 'UK', 'AN', 'CQ'],
      );
      expect(aliasOptions[0].code, 'FX');
      expect(aliasOptions[0].flagShortName, 'FR');
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset(aliasOptions[0].flagShortName),
        'assets/images/country/FR.png',
      );
      expect(aliasOptions[0].flagFallbackUrl, 'https://flagcdn.com/w40/fr.png');
      expect(aliasOptions[1].flagShortName, 'MM');
      expect(aliasOptions[2].flagShortName, 'TL');
      expect(aliasOptions[3].flagShortName, 'GB');
      expect(aliasOptions[3].flagFallbackUrl, 'https://flagcdn.com/w40/gb.png');
      expect(aliasOptions[4].flagShortName, 'CW');
      expect(aliasOptions[4].flagFallbackUrl, 'https://flagcdn.com/w40/cw.png');
      expect(aliasOptions[5].flagShortName, 'GG');
      expect(aliasOptions[5].flagFallbackUrl, 'https://flagcdn.com/w40/gg.png');

      // 3. 全量 274 个 ISO 地区记录均具备规范二字码与合法 flagcdn.com 远程兜底地址
      final urlPattern = RegExp(r'^https://flagcdn\.com/w40/[a-z]{2}\.png$');
      for (final iso2 in MSXXCardIsoRegionsData.regionsByIso2.keys) {
        final shortName =
            MSXXCardOpenCardRegionHelper.resolveFlagShortName(iso2);
        final fallbackUrl =
            MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl(iso2);
        expect(shortName.length, 2, reason: 'shortName invalid for $iso2');
        expect(
          fallbackUrl != null && urlPattern.hasMatch(fallbackUrl),
          isTrue,
          reason: 'fallbackUrl invalid for $iso2 -> $fallbackUrl',
        );
      }

      // 4. 空值、非法格式与未知私有合成码（如 ZZ）返回 null，避免无效远程请求
      expect(MSXXCardOpenCardRegionHelper.resolveFlagShortName(null), isEmpty);
      expect(MSXXCardOpenCardRegionHelper.resolveFlagShortName('  '), isEmpty);
      expect(MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl(null), isNull);
      expect(MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl(''), isNull);
      expect(MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl('12'), isNull);
      expect(
          MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl('USA'), isNull);
      expect(MSXXCardOpenCardRegionHelper.resolveFlagFallbackUrl('ZZ'), isNull);
    });

    test(
        'displayNameForLanguage 与 matchesSearchKeyword 支持亚太语种(ja/ko/id/ms)全量 274 国映射与搜索',
        () {
      final opts = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['JP', 'KR', 'HK', 'US', 'XK'],
      );
      final jp = opts[0];
      final kr = opts[1];
      final hk = opts[2];
      final us = opts[3];
      final xk = opts[4];

      // 日语、韩语、印尼语、马来语及历史语言码别名(jp/kr/in)准确返回对应母语地区名
      expect(jp.displayNameForLanguage('ja'), '日本');
      expect(jp.displayNameForLanguage('jp'), '日本');
      expect(jp.displayNameForLanguage('ko'), '일본');
      expect(jp.displayNameForLanguage('kr'), '일본');
      expect(jp.displayNameForLanguage('id'), 'Jepang');
      expect(jp.displayNameForLanguage('in'), 'Jepang');
      expect(jp.displayNameForLanguage('ms'), 'Jepun');

      expect(kr.displayNameForLanguage('ja'), '韓国');
      expect(kr.displayNameForLanguage('ko'), '대한민국');
      expect(us.displayNameForLanguage('ja'), 'アメリカ合衆国');
      expect(us.displayNameForLanguage('ko'), '미국');
      expect(us.displayNameForLanguage('id'), 'Amerika Serikat');
      expect(us.displayNameForLanguage('ms'), 'Amerika Syarikat');
      expect(xk.displayNameForLanguage('ja'), 'コソボ');
      expect(xk.displayNameForLanguage('ko'), '코소보');

      // 支持亚太语种名称与带 + 区号关键词检索
      expect(xk.matchesSearchKeyword('コソボ'), isTrue);
      expect(xk.matchesSearchKeyword('코소보'), isTrue);
      expect(jp.matchesSearchKeyword('jepang'), isTrue);
      expect(jp.matchesSearchKeyword('jepun'), isTrue);
      expect(hk.matchesSearchKeyword('+852'), isTrue);

      // 全量 274 个 ISO 记录在全部 11 种应用支持语言下均具备非空且非裸二字码的本地化名称
      final esOpt = MSXXCardOpenCardRegionHelper.findCountryByCode('ES')!;
      expect(jp.displayNameForLanguage('es'), 'Japón');
      expect(jp.displayNameForLanguage('th'), 'ญี่ปุ่น');
      expect(jp.displayNameForLanguage('tr'), 'Japonya');
      expect(jp.displayNameForLanguage('vi'), 'Nhật Bản');
      expect(jp.displayNameForLanguage('vn'), 'Nhật Bản');
      expect(us.displayNameForLanguage('es'), 'Estados Unidos');
      expect(us.displayNameForLanguage('th'), 'สหรัฐอเมริกา');
      expect(us.displayNameForLanguage('tr'), 'Amerika Birleşik Devletleri');
      expect(us.displayNameForLanguage('vi'), 'Hoa Kỳ');
      expect(xk.displayNameForLanguage('th'), 'โคโซโว');
      expect(xk.displayNameForLanguage('tr'), 'Kosova');

      // 支持西/泰/土/越语种关键词及土耳其语 İ/i 大小写无损检索
      expect(jp.matchesSearchKeyword('ญี่ปุ่น'), isTrue);
      expect(jp.matchesSearchKeyword('nhật bản'), isTrue);
      expect(us.matchesSearchKeyword('estados unidos'), isTrue);
      expect(esOpt.matchesSearchKeyword('İspanya'), isTrue);
      expect(esOpt.matchesSearchKeyword('ispanya'), isTrue);

      for (final iso2 in MSXXCardIsoRegionsData.regionsByIso2.keys) {
        final opt = MSXXCardOpenCardRegionHelper.findCountryByCode(iso2)!;
        for (final lang in MSXXCardOpenCardStrings.appSupportedLanguageCodes) {
          final name = opt.displayNameForLanguage(lang);
          expect(name, isNotEmpty, reason: 'empty $lang name for $iso2');
          expect(name, isNot(equals(iso2)),
              reason: 'raw code fallback for $iso2/$lang');
        }
      }
    });
  });
}
