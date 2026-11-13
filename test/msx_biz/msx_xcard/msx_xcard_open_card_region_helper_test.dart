import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';

void main() {
  group('MSXXCardOpenCardRegionHelper 国家区号、红区与省市级联测试', () {
    test('isRedMarket 与 documentTypesForNationality 对齐 Web 端 17 国红区及香港证件规则', () {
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

    test('countryCodesInTowns 递归提取合法两位国家码，statesForCountry 与 cityOptionsForState 级联解析正确',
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
  });
}
