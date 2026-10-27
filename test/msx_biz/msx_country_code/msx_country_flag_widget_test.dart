import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MSXCountryFlagHelper.getLocalFlagAsset 本地国旗资源解析测试', () {
    test('标准国家大写编码正常解析至本地 assets', () {
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('CN'),
        'assets/images/country/CN.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('US'),
        'assets/images/country/US.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('HK'),
        'assets/images/country/HK.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('JP'),
        'assets/images/country/JP.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('SG'),
        'assets/images/country/SG.png',
      );
    });

    test('大小写不敏感与首尾空白字符容错', () {
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('cn'),
        'assets/images/country/CN.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset(' us '),
        'assets/images/country/US.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('Hk'),
        'assets/images/country/HK.png',
      );
    });

    test('别名国家代码映射（GB/UK -> GB_ENG，KY -> CYM）', () {
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('GB'),
        'assets/images/country/GB_ENG.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('UK'),
        'assets/images/country/GB_ENG.png',
      );
      expect(
        MSXCountryFlagHelper.getLocalFlagAsset('KY'),
        'assets/images/country/CYM.png',
      );
    });

    test('空值与非法输入返回 null', () {
      expect(MSXCountryFlagHelper.getLocalFlagAsset(null), isNull);
      expect(MSXCountryFlagHelper.getLocalFlagAsset(''), isNull);
      expect(MSXCountryFlagHelper.getLocalFlagAsset('   '), isNull);
      expect(MSXCountryFlagHelper.getLocalFlagAsset('UNKNOWN_COUNTRY'), isNull);
      expect(MSXCountryFlagHelper.getLocalFlagAsset('ZZ'), isNull);
    });
  });

  group('MSXCountry 实体 localFlagAssetPath 扩展测试', () {
    test('MSXCountry 正常通过 shortName 读取本地国旗路径', () {
      final china = MSXCountry(
        id: 1,
        name: 'China',
        shortName: 'CN',
        nationalFlagIcon:
            'https://web-test.jcwork.net/public/user/country/China.png',
      );
      expect(china.localFlagAssetPath, 'assets/images/country/CN.png');

      final unknown = MSXCountry(
        id: 999,
        name: 'Unknown',
        shortName: 'ZZ',
        nationalFlagIcon: null,
      );
      expect(unknown.localFlagAssetPath, isNull);
    });
  });

  group('MSXCountryFlagWidget 渲染与降级防护测试', () {
    testWidgets('匹配本地国家时正常渲染本地 Image 且不渲染代币金币图标', (tester) async {
      final country = MSXCountry(
        id: 1,
        name: 'China',
        shortName: 'CN',
        nationalFlagIcon:
            'https://web-test.jcwork.net/public/user/country/China.png',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MSXCountryFlagWidget.fromCountry(
              country,
              width: 24,
              height: 24,
            ),
          ),
        ),
      );

      // 应当渲染 Image 组件
      expect(find.byType(Image), findsOneWidget);

      // 回归防线：绝对不能出现虚拟币金币默认图标
      final coinFinder = find.byWidgetPredicate((widget) {
        final desc = widget.toString();
        return desc.contains(MsximageAsset.assetSvgMsxIconsCoinDefault);
      });
      expect(coinFinder, findsNothing);
    });

    testWidgets('本地无资源且无远程图片时展示中性文字/占位符，不展示代币金币图标', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXCountryFlagWidget(
              shortName: 'ZZ',
              flagUrl: '',
              width: 24,
              height: 24,
            ),
          ),
        ),
      );

      // 展示国家字母缩写 ZZ
      expect(find.text('ZZ'), findsOneWidget);

      // 回归防线：不展示代币默认图
      final coinFinder = find.byWidgetPredicate((widget) {
        final desc = widget.toString();
        return desc.contains(MsximageAsset.assetSvgMsxIconsCoinDefault);
      });
      expect(coinFinder, findsNothing);
    });

    testWidgets('isCircle 为 true 时正确包裹 ClipOval', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXCountryFlagWidget(
              shortName: 'US',
              isCircle: true,
              width: 24,
              height: 24,
            ),
          ),
        ),
      );

      expect(find.byType(ClipOval), findsOneWidget);
    });
  });
}
