import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';

void main() {
  group('MSXXCardOpenCardRegionHelper 国家区号、红区与省市级联测试', () {
    test('isRedMarket 与 documentTypesForNationality 对齐 Web 端 HK 红区及证件规则', () {
      expect(MSXXCardOpenCardRegionHelper.isRedMarket('HK'), isTrue);
      expect(MSXXCardOpenCardRegionHelper.isRedMarket('hk'), isTrue);
      expect(MSXXCardOpenCardRegionHelper.isRedMarket('SG'), isFalse);
      expect(MSXXCardOpenCardRegionHelper.isRedMarket(null), isFalse);

      expect(
        MSXXCardOpenCardRegionHelper.documentTypesForNationality('HK'),
        ['PASSPORT', 'ID_CARD', 'HK_HKID'],
      );
      expect(
        MSXXCardOpenCardRegionHelper.documentTypesForNationality('SG'),
        ['PASSPORT', 'ID_CARD'],
      );
    });

    test('buildCountryOptions 支持白名单过滤、国旗 Emoji 生成与未收录国家兜底', () {
      final options = MSXXCardOpenCardRegionHelper.buildCountryOptions(
        allowedIso2Codes: ['HK', 'SG', 'ZZ'],
      );
      expect(options.map((e) => e.code).toList(), ['HK', 'SG', 'ZZ']);
      expect(options[0].nameZh, '中国香港');
      expect(options[0].areaCode, '852');
      expect(options[0].flagEmoji, '🇭🇰');
      expect(options[1].nameEn, 'Singapore');
      expect(options[2].code, 'ZZ');
    });

    test('countryCodesInTowns、statesForCountry 与 cityOptionsForState 级联解析正确',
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
              'country': 'JP',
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
      ];

      expect(
        MSXXCardOpenCardRegionHelper.countryCodesInTowns(sampleTowns),
        ['JP', 'SG'],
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
    });
  });
}
