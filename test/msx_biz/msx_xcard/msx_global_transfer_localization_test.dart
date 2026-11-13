import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'support/msx_global_transfer_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put(
      MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
    );
  });

  group('MSXGlobalTransferStrings - 多语言解析与全流程国际化测试', () {
    tearDown(() {
      MSXAppInfoManager().appInfo = null;
    });

    test('getCurrentLanguageCode 双通道语言识别与标准代码归一化', () {
      // 1. 原生注入语言识别
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'cn');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh_TW');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'hk');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh_TW');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'en');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en_US');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'en');

      // 2. 默认兜底
      MSXAppInfoManager().appInfo = null;
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'zh');
    });

    test('tr 多语言词典检索与多语言对齐验证', () {
      // 简体中文
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      expect(MSXGlobalTransferStrings.tr(null, 'purpose'), '汇款目的');
      expect(MSXGlobalTransferStrings.tr(null, 'relationship'), '与收款人的关系');
      expect(
          MSXGlobalTransferStrings.tr(null, 'step_currency_and_rate'), '币种汇率');
      expect(MSXGlobalTransferStrings.tr(null, 'confirm_transfer'), '确认转账');
      expect(MSXGlobalTransferStrings.tr(null, 'is_required'), '为必填项');

      // 繁体中文
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(MSXGlobalTransferStrings.tr(null, 'purpose'), '匯款目的');
      expect(MSXGlobalTransferStrings.tr(null, 'relationship'), '與收款人的關係');
      expect(
          MSXGlobalTransferStrings.tr(null, 'step_currency_and_rate'), '幣種匯率');
      expect(MSXGlobalTransferStrings.tr(null, 'confirm_transfer'), '確認轉帳');
      expect(MSXGlobalTransferStrings.tr(null, 'is_required'), '為必填項');

      // 英文
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(
          MSXGlobalTransferStrings.tr(null, 'purpose'), 'Remittance Purpose');
      expect(MSXGlobalTransferStrings.tr(null, 'relationship'),
          'Relationship with Payee');
      expect(MSXGlobalTransferStrings.tr(null, 'step_currency_and_rate'),
          'Currency Rate');
      expect(MSXGlobalTransferStrings.tr(null, 'confirm_transfer'),
          'Confirm Transfer');
      expect(MSXGlobalTransferStrings.tr(null, 'is_required'), 'is required');
    });

    test('validateStepFour 必填校验支持多语言提示文案（对齐 Web 端 field_required 规范）', () {
      final ctrl = Get.put(
        MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
      );
      ctrl.commonFields.value = [
        {
          'fieldName': 'purposeOfRemittance',
          'fieldTitle': '汇款目的',
          'mandatory': true,
        },
      ];
      ctrl.purposeFormValues.clear();

      // 中文环境下：对齐 Web 端 field_required 模板 “{name}不能为空”
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      expect(ctrl.validateStepFour(), '汇款目的不能为空');

      // 繁体中文环境下：对齐 Web 端 field_required 模板 “{name} 不可為空”
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(ctrl.validateStepFour(), '匯款目的 不可為空');

      // 英文环境下：对齐 Web 端 field_required 模板 “{name} is required”
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(ctrl.validateStepFour(), 'Remittance Purpose is required');
    });

    test('validateStepFour 核心必填校验：汇款目的、与收款人关系、附言均须非空且记录 purposeFormErrors', () {
      final ctrl = Get.put(
        MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
      );
      ctrl.commonFields.clear(); // 测试保底默认 3 字段状态
      ctrl.purposeFormValues.clear();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');

      // 1. 全部未填写：首先拦截汇款目的，且目的、关系、附言均被记录进 purposeFormErrors 驱动 UI 报红与红字
      expect(ctrl.validateStepFour(), '汇款目的不能为空');
      expect(ctrl.purposeFormErrors['purposeOfRemittance'], '汇款目的不能为空');
      expect(ctrl.purposeFormErrors['relationshipWithReceiver'], '与收款人的关系不能为空');
      expect(ctrl.purposeFormErrors['remark'], '附言不能为空');

      // 2. 填写汇款目的，对应字段错误被即时清除
      ctrl.onPurposeFieldChanged('purposeOfRemittance', '1');
      expect(ctrl.purposeFormErrors['purposeOfRemittance'], '');
      expect(ctrl.validateStepFour(), '与收款人的关系不能为空');

      // 3. 填写与收款人关系，拦截附言（附言未填写或全为空白字符）
      ctrl.onPurposeFieldChanged('relationshipWithReceiver', '2');
      expect(ctrl.purposeFormErrors['relationshipWithReceiver'], '');
      expect(ctrl.validateStepFour(), '附言不能为空');

      ctrl.onPurposeFieldChanged('remark', '   ');
      expect(ctrl.validateStepFour(), '附言不能为空');

      // 4. 附言填写有效内容后，全部通过且错误清空
      ctrl.onPurposeFieldChanged('remark', 'living expenses for family');
      expect(ctrl.validateStepFour(), null);
      expect(ctrl.purposeFormErrors.isEmpty, true);
    });

    test('validateStepFour 服务端配置下：即使附言标记为非必填，也强制执行必填校验', () {
      final ctrl = Get.put(
        MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
      );
      ctrl.commonFields.value = [
        {
          'fieldName': 'purposeOfRemittance',
          'fieldTitle': '汇款目的',
          'mandatory': true,
        },
        {
          'fieldName': 'relationshipWithReceiver',
          'fieldTitle': '与收款人的关系',
          'mandatory': true,
        },
        {
          'fieldName': 'remark',
          'fieldTitle': '附言',
          'mandatory': false, // 服务端标记为非必填
        },
      ];
      ctrl.purposeFormValues.clear();
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');

      // 填写汇款目的与关系，但未填附言
      ctrl.purposeFormValues['purposeOfRemittance'] = '1';
      ctrl.purposeFormValues['relationshipWithReceiver'] = '1';
      expect(ctrl.validateStepFour(), '附言不能为空');
      expect(ctrl.purposeFormErrors['remark'], '附言不能为空');

      // 填写附言后校验通过
      ctrl.onPurposeFieldChanged('remark', 'gift');
      expect(ctrl.validateStepFour(), null);
      expect(ctrl.purposeFormErrors.isEmpty, true);
    });
  });

  group('MSXGlobalTransferController & Strings - 边界、竞态与契约修复回归测试', () {
    tearDown(() => MSXAppInfoManager().appInfo = null);

    test('已补齐 ja 等 11 种支持语言，未支持语言（如 fr）回退至 en，且新增多语言键完整', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'ja');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'ja');
      expect(MSXGlobalTransferStrings.tr(null, 'purpose'), '目的');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'fr');
      expect(MSXGlobalTransferStrings.getCurrentLanguageCode(), 'en');
      expect(
          MSXGlobalTransferStrings.tr(null, 'purpose'), 'Remittance Purpose');
      expect(MSXGlobalTransferStrings.tr(null, 'unknown_custom_key'),
          'unknown_custom_key');
      for (final lang in MSXGlobalTransferStrings.appSupportedLanguageCodes) {
        MSXAppInfoManager().appInfo = MSXAppInfo(lang: lang);
        expect(
            MSXGlobalTransferStrings.tr(
                null, 'fee_rate_cny_id_card_restriction'),
            isNot('fee_rate_cny_id_card_restriction'));
        expect(MSXGlobalTransferStrings.tr(null, 'transfer_amount_regex_error'),
            isNot('transfer_amount_regex_error'));
      }
    });
  });

  group('全球速汇 UI 假默认值清除、输入限制、币种切换同步与 2FA 错误透传测试', () {
    test(
        'MSXLanguageUtils.getMyStonksLanguageCode、MSXGlobalTransferRepository my-stonks-lang 请求头注入及语言切换刷新校验',
        () async {
      Get.reset();
      final prevAppInfo = MSXAppInfoManager().appInfo;
      addTearDown(() {
        MSXAppInfoManager().appInfo = prevAppInfo;
      });

      // 1. 校验语言代码归一化映射：对齐 Web 与 RN 端 my-stonks-lang 取值集合
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh_CN'), 'zh');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('cn'), 'zh');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh-SG'), 'zh');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh_TW'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('hk'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh-HK'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('zh_Hant'), 'zh_TW');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('en_US'), 'en');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('ja_JP'), 'ja');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('ko'), 'ko');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('ru'), 'ru');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('es'), 'es');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('pt'), 'pt');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('th'), 'th');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('vi'), 'vi');
      expect(MSXLanguageUtils.getMyStonksLanguageCode(''), 'en');
      expect(MSXLanguageUtils.getMyStonksLanguageCode('fr_FR'), 'en');

      // 2. 校验仓储层仅为 /api/xcard/* 注入 my-stonks-lang，且非 XCard 现货网关不污染 headers
      final recordedGetHeaders = <String, Map<String, dynamic>?>{};
      final recordedPostHeaders = <String, Map<String, dynamic>?>{};
      final repo = MSXGlobalTransferRepository(
        getHandler: ({required path, queryParameters, headers}) async {
          recordedGetHeaders[path] = headers;
          return <String, dynamic>{};
        },
        postHandler: ({required path, data, headers}) async {
          recordedPostHeaders[path] = headers;
          return <String, dynamic>{};
        },
      );

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      await repo.getAvailableFieldParams({'payoutCurrency': 'AUD'});
      await repo.getFieldsTranslation({'payoutCurrency': 'AUD'});
      await repo.getFundAccountBalances();

      expect(
        recordedPostHeaders['/api/xcard/gt/availableFieldParams']
            ?['my-stonks-lang'],
        'zh',
      );
      expect(
        recordedPostHeaders['/api/xcard/gt/fieldsTranslation']
            ?['my-stonks-lang'],
        'zh',
      );
      expect(
        recordedGetHeaders[MSXGlobalTransferRepository.fundAccountBalancesPath],
        isNull,
      );

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'hk');
      await repo.getAvailableCurrencies();
      expect(
        recordedPostHeaders['/api/xcard/gt/availableCurrencies']
            ?['my-stonks-lang'],
        'zh_TW',
      );

      // 3. 校验控制器监听 MSXLanChangeNotify 刷新币种与动态字段翻译，并在 onClose 销毁后取消订阅
      int currenciesFetchCount = 0;
      int fieldParamsFetchCount = 0;
      int translationFetchCount = 0;
      final mockRepo = MockGlobalTransferRepository()
        ..onGetAvailableCurrencies = ([_]) async {
          currenciesFetchCount++;
          return {
            'currencies': [
              {
                'payoutCurrency': 'AUD',
                'exchangeRate': '1.400',
                'feeRate': '1.0',
                'fixedFee': '1.00',
                'minQuota': '10',
                'maxQuota': '5000',
              }
            ]
          };
        }
        ..onGetFieldParams = ([_]) async {
          fieldParamsFetchCount++;
          return {'fieldParams': []};
        }
        ..onGetFieldsTranslation = ([_]) async {
          translationFetchCount++;
          return <String, dynamic>{};
        };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      ctrl.onPurposeFieldChanged('sourceDescription', '工资奖金结余');
      ctrl.purposeFormErrors['sourceDescription'] = '旧语言残留报错';
      final prevCurrenciesCount = currenciesFetchCount;
      final prevFieldCount = fieldParamsFetchCount;
      final prevTransCount = translationFetchCount;

      eventBus.fire(MSXLanChangeNotify());
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(ctrl.purposeFormErrors, isEmpty);
      expect(ctrl.purposeFormValues['sourceDescription'], '工资奖金结余');
      expect(currenciesFetchCount, greaterThan(prevCurrenciesCount));
      expect(fieldParamsFetchCount, greaterThan(prevFieldCount));
      expect(translationFetchCount, greaterThan(prevTransCount));

      await Get.delete<MSXGlobalTransferController>(force: true);
      final countAfterClose = translationFetchCount;
      eventBus.fire(MSXLanChangeNotify());
      await Future<void>.delayed(Duration.zero);
      expect(translationFetchCount, countAfterClose);
    });
  });
}
