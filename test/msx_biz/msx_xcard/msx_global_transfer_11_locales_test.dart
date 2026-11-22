import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_dynamic_field_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

import 'support/msx_global_transfer_test_support.dart';

final RegExp _placeholderRegExp = RegExp(r'\{[a-zA-Z0-9_]+\}');
final RegExp _cjkRegExp = RegExp(r'[\u4e00-\u9fff]');

Set<String> _extractPlaceholders(String text) =>
    _placeholderRegExp.allMatches(text).map((m) => m.group(0)!).toSet();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
    MSXAppInfoManager().appInfo = null;
  });

  tearDown(() {
    Get.reset();
    MSXAppInfoManager().appInfo = null;
  });

  group('MSXGlobalTransferStrings 11 种语言完整性与语言别名归一化测试', () {
    test('全部 11 种语言均完整覆盖 377 个基础键且占位符与 zh/en 严格一致', () {
      final baseKeys = MSXGlobalTransferStrings.allBaseKeys;
      expect(baseKeys.length, greaterThanOrEqualTo(377));
      expect(baseKeys,
          isNot(contains('field_payee_currency_invalid_format_description')));
      expect(MSXGlobalTransferStrings.appSupportedLanguageCodes.length, 11);

      // 遍历 11 种应用语言校验非空、命中字典、占位符一致性与汉字残留拦截
      for (final lang in MSXGlobalTransferStrings.appSupportedLanguageCodes) {
        for (final key in baseKeys) {
          final zhVal = MSXGlobalTransferStrings.trForLang('zh', key);
          final enVal = MSXGlobalTransferStrings.trForLang('en', key);
          final targetVal = MSXGlobalTransferStrings.trForLang(lang, key);

          expect(
            targetVal.trim().isNotEmpty,
            isTrue,
            reason: '[$lang] key "$key" 翻译不能为空',
          );
          if (lang != 'en') {
            expect(
              targetVal,
              isNot(equals(key)),
              reason: '[$lang] key "$key" 未命中词典而原样返回了 key',
            );
          }
          expect(
            _extractPlaceholders(targetVal),
            equals(_extractPlaceholders(zhVal)),
            reason: '[$lang] key "$key" 占位符与 zh 不一致: $targetVal vs $zhVal',
          );
          expect(
            _extractPlaceholders(targetVal),
            equals(_extractPlaceholders(enVal)),
            reason: '[$lang] key "$key" 占位符与 en 不一致: $targetVal vs $enVal',
          );
          if (!const {'zh', 'zh_TW', 'ja'}.contains(lang)) {
            expect(
              _cjkRegExp.hasMatch(targetVal),
              isFalse,
              reason: '[$lang] key "$key" 残留了中文字符: $targetVal',
            );
          }
        }
      }
    });

    test(
        'normalizeLanguageTag 与 getCurrentLanguageCode 覆盖 11 种语言及历史别名，未知语言回退 en',
        () {
      const aliasExpectations = <String, String>{
        'zh_CN': 'zh',
        'zh-Hans': 'zh',
        'cn': 'zh',
        'zh_TW': 'zh_TW',
        'zh-Hant': 'zh_TW',
        'zh_HK': 'zh_TW',
        'hk': 'zh_TW',
        'tw': 'zh_TW',
        'en_US': 'en',
        'es_ES': 'es',
        'id_ID': 'id',
        'in': 'id',
        'ja_JP': 'ja',
        'jp': 'ja',
        'ko_KR': 'ko',
        'kr': 'ko',
        'ms_MY': 'ms',
        'my': 'ms',
        'th_TH': 'th',
        'tr_TR': 'tr',
        'vi_VN': 'vi',
        'vn': 'vi',
        'fr_FR': 'en',
        'de': 'en',
      };

      aliasExpectations.forEach((raw, expected) {
        expect(MSXGlobalTransferStrings.normalizeLanguageTag(raw), expected);
        MSXAppInfoManager().appInfo = MSXAppInfo(lang: raw);
        expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), expected);
      });
    });
  });

  group('MSXPurposeFieldL10n 与 MSXKycDynamicFieldHelper 11 语言动态字段本地化回归测试', () {
    test(
        '当后端因 my-stonks-lang 回退返回纯 ASCII 英文标准字段名时，id/ms/tr/ja/ko/th 优先展示本地 11 语翻译',
        () {
      const asciiServerItem = <String, dynamic>{
        'fieldName': 'purposeOfRemittance',
        'fieldTitle': 'Purpose of Remittance',
        'fieldContent': 'Enter your remark',
      };

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'id');
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'purposeOfRemittance',
          field: asciiServerItem,
          fieldsTranslation: const {
            'purposeOfRemittance': 'Purpose of Remittance',
          },
        ),
        MSXGlobalTransferStrings.trForLang('id', 'purpose'),
      );

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'tr');
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'purposeOfRemittance',
          field: asciiServerItem,
          fieldsTranslation: const {
            'purposeOfRemittance': 'Purpose of Remittance',
          },
        ),
        MSXGlobalTransferStrings.trForLang('tr', 'purpose'),
      );

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'ja');
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'purposeOfRemittance',
          field: asciiServerItem,
          fieldsTranslation: const {
            'purposeOfRemittance': 'Purpose of Remittance',
          },
        ),
        '目的',
      );

      // KYC 动态表单：fieldsTranslation 为纯英文时优先使用本地多语言翻译，并保持对应语种拼接语法
      const kycGenderField = <String, dynamic>{
        'fieldName': 'senderGender',
        'fieldTitle': 'Gender',
        'required': true,
      };
      expect(
        MSXKycDynamicFieldHelper.validateField(
          context: null,
          field: kycGenderField,
          value: '',
          payoutCurrency: 'USD',
          fieldsTranslation: const {'senderGender': 'Gender'},
        ),
        '性別は必須です',
      );

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'id');
      expect(
        MSXKycDynamicFieldHelper.validateField(
          context: null,
          field: kycGenderField,
          value: '',
          payoutCurrency: 'USD',
          fieldsTranslation: const {'senderGender': 'Gender'},
        ),
        'Jenis kelamin wajib diisi',
      );
      final idRuleErr = MSXKycDynamicFieldHelper.validateField(
        context: null,
        field: const <String, dynamic>{
          'fieldName': 'senderCity',
          'fieldTitle': 'City',
          'regex': r'^[A-Za-z ]+$',
        },
        value: '123',
        payoutCurrency: 'USD',
        fieldsTranslation: const {'senderCity': 'City'},
      );
      expect(idRuleErr, contains(': '));
      expect(idRuleErr, isNot(contains('City')));
    });

    test('isNationalityField 与 isCountryRegionField 识别 11 种语言的国籍与国家/地区标题', () {
      for (final lang in MSXGlobalTransferStrings.appSupportedLanguageCodes) {
        final natTitle =
            MSXGlobalTransferStrings.trForLang(lang, 'nationality');
        final countryTitle =
            MSXGlobalTransferStrings.trForLang(lang, 'country_region');
        expect(
          MSXKycDynamicFieldHelper.isNationalityField(
            'custom_f1',
            label: natTitle,
          ),
          isTrue,
          reason: '[$lang] 未识别国籍标题 "$natTitle"',
        );
        expect(
          MSXKycDynamicFieldHelper.isCountryRegionField(
            'custom_f2',
            label: countryTitle,
          ),
          isTrue,
          reason: '[$lang] 未识别国家/地区标题 "$countryTitle"',
        );
      }
    });
  });

  group('全球速汇付款人与收款人列表详情多语言渲染回归测试', () {
    testWidgets('MSXGlobalTabsViewWidget 在日语 (ja) 下展示汇款人卡片与详情弹窗且无硬编码中文残留',
        (tester) async {
      final repo = MockGlobalTransferRepository()
        ..sendersResponse = <String, dynamic>{
          'records': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 101,
              'status': 'pass_audit',
              'extData': <String, dynamic>{
                'senderFirstName': 'Taro',
                'senderLastName': 'Yamada',
                'senderGender': '1',
                'senderNationality': 'JP',
                'senderDateOfBirth': '1992-05-01',
                'senderIdType': 'PASSPORT',
                'senderIdNumber': 'TK1234567',
                'senderCurrency': 'JPY',
                'senderBankName': 'MUFG Bank',
                'senderBankAccountNumber': '1234567890',
                'senderMobileAreaCode': '+81',
                'senderMobileNumber': '9012345678',
              },
            },
          ],
        }
        ..receiversResponse = <String, dynamic>{
          'records': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 201,
              'status': 'pass_audit',
              'extData': <String, dynamic>{
                'receiverFirstName': 'Hanako',
                'receiverLastName': 'Sato',
                'receiverBankName': 'MUFG Bank',
                'receiverBankAccountNumber': '9876543210',
                'receiverCurrency': 'JPY',
                'receiverCountry': 'JP',
              },
            },
          ],
        };

      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      await ctrl.fetchPayers(refresh: true, filterByCurrency: false);
      await ctrl.fetchPayees(refresh: true, filterByCurrency: false);

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'ja');
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: const Scaffold(
            body: SizedBox(
              height: 700,
              child: DefaultTabController(
                initialIndex: 1,
                length: 3,
                child: Column(
                  children: [
                    MSXGlobalTabsWidget(),
                    Expanded(child: MSXGlobalTabsViewWidget()),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Taro Yamada'), findsOneWidget);
      expect(find.text('もっと見る'), findsOneWidget);
      expect(find.text('更多'), findsNothing);

      // 点击“もっと見る”打开汇款人详情底部弹窗，验证详情字段均为日语且无中文硬编码残留
      await tester.tap(find.text('もっと見る'));
      await tester.pumpAndSettle();
      expect(find.text('送金人詳細'), findsOneWidget);
      expect(find.text('基本情報'), findsOneWidget);
      expect(find.text('性別'), findsOneWidget);
      expect(find.text('男性'), findsOneWidget);
      expect(find.text('付款人详情'), findsNothing);
      expect(find.text('基础信息'), findsNothing);
    });
  });
}
