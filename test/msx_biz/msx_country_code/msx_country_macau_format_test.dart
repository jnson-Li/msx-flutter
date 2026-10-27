import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MSXCountry.formatCountryName 澳门名称规范化测试', () {
    setUp(() {
      // 默认设置为中文简体环境
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
    });

    test('简体中文环境下，“澳门”统一规范格式化为“中国澳门”', () {
      expect(
        MSXCountry.formatCountryName('澳门', shortName: 'MO', code: '853'),
        '中国澳门',
      );
      expect(
        MSXCountry.formatCountryName('澳门'),
        '中国澳门',
      );
    });

    test('简体中文环境下，英文或编码为 MO / MAC / 853 时统一显示为“中国澳门”', () {
      expect(
        MSXCountry.formatCountryName('Macao', shortName: 'MO', code: '853'),
        '中国澳门',
      );
      expect(
        MSXCountry.formatCountryName(null, shortName: 'MO', code: '853'),
        '中国澳门',
      );
      expect(
        MSXCountry.formatCountryName('', shortName: 'MAC', code: '853'),
        '中国澳门',
      );
    });

    test('幂等性测试：已经是“中国澳门”或“中國澳門”不会重复增加前缀', () {
      expect(
        MSXCountry.formatCountryName('中国澳门', shortName: 'MO', code: '853'),
        '中国澳门',
      );
      expect(
        MSXCountry.formatCountryName('中國澳門', shortName: 'MO', code: '853'),
        '中國澳門',
      );
    });

    test('繁体中文环境下，“澳門”统一规范格式化为“中國澳門”', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(
        MSXCountry.formatCountryName('澳門', shortName: 'MO', code: '853'),
        '中國澳門',
      );
      expect(
        MSXCountry.formatCountryName('Macao', shortName: 'MO', code: '853'),
        '中國澳門',
      );
    });

    test('英文语言环境下，Macao 格式化为 Macao, China，对齐 Hong Kong, China', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(
        MSXCountry.formatCountryName('Macao', shortName: 'MO', code: '853'),
        'Macao, China',
      );
      expect(
        MSXCountry.formatCountryName('Macau', shortName: 'MO', code: '853'),
        'Macao, China',
      );
    });

    test('其他国家或特别行政区保持原有名称不变', () {
      expect(
        MSXCountry.formatCountryName('中国', shortName: 'CN', code: '86'),
        '中国',
      );
      expect(
        MSXCountry.formatCountryName('中国香港', shortName: 'HK', code: '852'),
        '中国香港',
      );
      expect(
        MSXCountry.formatCountryName('中国台湾', shortName: 'TW', code: '886'),
        '中国台湾',
      );
      expect(
        MSXCountry.formatCountryName('United States',
            shortName: 'US', code: '1'),
        'United States',
      );
    });
  });

  group('MSXCountry.fromMap 与排序测试', () {
    setUp(() {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
    });

    test('从服务端接口数据解析时，自动将澳门转为中国澳门', () {
      final mockData = {
        'id': 200,
        'name': '澳门',
        'nameEn': 'Macao',
        'des': '澳門',
        'code': '853',
        'shortName': 'MO',
        'shortNameAlph3': 'MAC',
        'nationalFlagIcon':
            'https://web-test.jcwork.net/public/user/country/Macao.png',
      };

      final country = MSXCountry.fromMap(mockData);
      expect(country.name, '中国澳门');
      expect(country.code, '853');
      expect(country.shortName, 'MO');
      expect(country.localFlagAssetPath, 'assets/images/country/MO.png');
    });

    test('MSXCountrySortModel 将“中国澳门”拼音正确首字母归类到“Z”分组', () {
      final country = MSXCountry(
        id: 200,
        name: '澳门',
        shortName: 'MO',
        code: '853',
      );
      expect(country.name, '中国澳门');

      final sortModel = MSXCountrySortModel.fromCountry(country);
      expect(sortModel.firstKey, 'Z');
      expect(sortModel.sortKey?.toLowerCase().contains('zhongguo'), isTrue);
    });
  });

  group('实名认证模型与别名映射测试', () {
    setUp(() {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
    });

    test('MSXUserAuthInfoVo 反序列化时，澳门国家名称规范化为“中国澳门”', () {
      final userAuthInfo = MSXUserAuthInfoVo.fromJson(
        {
          'realName': '张三',
          'countryId': '200',
          'countryCode': '853',
          'cardId': '123456',
        },
        '澳门',
      );

      expect(userAuthInfo.countryName, '中国澳门');
    });

    test('MSXCountryFlagHelper 支持通过三位字母 MAC 别名解析本地 MO.png 国旗', () {
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('MAC'),
        'assets/images/country/MO.png',
      );
    });
  });
}
