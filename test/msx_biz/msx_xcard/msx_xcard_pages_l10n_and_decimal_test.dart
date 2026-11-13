import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_apply_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_kyc_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_bin_selector_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_transaction_details_page.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

/// 隔离真实网络请求的 XCard 模拟仓储，用于多语言页面与精确金额回归验证
class _FakeL10nXCardRepository extends MSXXCardRepository {
  Map<String, dynamic>? lastCreatedCardPayload;
  List<Map<String, dynamic>> operationRecords = const [];
  Map<String, dynamic> detailPayload = const {
    'card_no': 'CARD_001',
    'cardNumber': '493728******1234',
    'organizationCode': 'VISA',
    'status': 'normal',
    'firstName': 'John',
    'lastName': 'Doe',
    'email': 'john@example.com',
    'available_balance': '128.50',
    'preTransactionAmount': '5000',
  };

  @override
  Future<dynamic> cardDetailInfoV2(Map<String, dynamic> data) async {
    return detailPayload;
  }

  @override
  Future<dynamic> xcardCardAuthTransaction(Map<String, dynamic> data) async {
    return <String, dynamic>{'list': <dynamic>[], 'count': 0};
  }

  @override
  Future<dynamic> cardOperationTransaction(Map<String, dynamic> data) async {
    return <String, dynamic>{
      'list': operationRecords,
      'count': operationRecords.length,
    };
  }

  @override
  Future<dynamic> cardCreatedCard(Map<String, dynamic> data) async {
    lastCreatedCardPayload = Map<String, dynamic>.from(data);
    return <String, dynamic>{'id': 1};
  }
}

/// 隔离旧版 KYC 状态网络查询的测试控制器子类
class _OfflineKycController extends MSXXCardKycController {
  @override
  Future<void> fetchKycStatus() async {
    currentStep.value = 0;
  }
}

Widget _buildLocalizedApp({
  required Widget home,
  required Locale locale,
  required String appLang,
}) {
  MSXAppInfoManager().appInfo = MSXAppInfo(lang: appLang);
  return GetMaterialApp(
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: home,
  );
}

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

  group('XCard 交易详情、选卡弹窗与 KYC 页面多语言渲染测试', () {
    testWidgets('MSXXCardTransactionDetailsPage 在日语 (ja) 下展示完整本地化文案',
        (tester) async {
      final repo = _FakeL10nXCardRepository();
      Get.put(MSXXcardController(repository: repo, isLoggedIn: () => false));

      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('ja'),
          appLang: 'ja',
          home: MSXXCardTransactionDetailsPage(
            cardNo: 'CARD_001',
            cardNumber: '493728******1234',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('有効期限'), findsOneWidget);
      expect(find.text('チャージ'), findsOneWidget);
      expect(find.text('利用可能残高'), findsOneWidget);
      expect(find.text('1回あたりの取引限度額'), findsOneWidget);
      expect(find.text('カード所有者'), findsOneWidget);
      expect(find.text('有效期'), findsNothing);
      expect(find.text('可用余额'), findsNothing);
      expect(find.text('单笔交易额度'), findsNothing);
    });

    testWidgets('MSXBinSelectorBottomSheet 在英语下正确本地化标题、条款与确认按钮',
        (tester) async {
      const sampleBins = <Map<String, dynamic>>[
        <String, dynamic>{
          'cardTypeId': '101',
          'bankCardBin': '493728',
          'country': 'US',
          'organization': 'Visa',
        },
      ];

      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('en'),
          appLang: 'en',
          home: Scaffold(
            body: MSXBinSelectorBottomSheet(
              bins: sampleBins,
              initialSelectedBinId: '101',
              onSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Select a BIN'), findsOneWidget);
      expect(find.text('Supported Merchants'), findsOneWidget);
      expect(find.text('Select This BIN'), findsOneWidget);
      expect(find.textContaining('I understand and accept'), findsOneWidget);
      expect(find.text('选择一个 BIN'), findsNothing);
      expect(find.text('选择此 BIN'), findsNothing);
    });

    testWidgets('MSXXCardKycPage 正确渲染步骤序号 1/2/3 与出生日期且多语言校验无转义异常',
        (tester) async {
      final kycCtrl = Get.put<MSXXCardKycController>(_OfflineKycController());
      kycCtrl.birthDate.value = DateTime(1993, 6, 8);

      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('ja'),
          appLang: 'ja',
          home: const MSXXCardKycPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1993-06-08'), findsOneWidget);
      expect(find.textContaining(r'${step + 1}'), findsNothing);

      expect(kycCtrl.validateStepOne(), isFalse);
      expect(kycCtrl.firstNameError.value.trim().isNotEmpty, isTrue);
    });
  });

  group('资金与费率纯 Decimal 精度边界回归测试', () {
    test(
        'MSXXCardActivationWidget.formatRechargeFeeText：覆盖 0.58 -> 58.00%、0.29 -> 29.00%、极小数、大额、零值与非法输入',
        () {
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{'recharge_card_rate': '0.58'},
        ),
        '58.00%',
      );
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{'recharge_card_rate': '0.29'},
        ),
        '29.00%',
      );
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{
            'recharge_card_rate': '0.015',
            'recharge_card_fix_rate': '0.50',
          },
        ),
        '0.5 + 1.50%',
      );
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{'recharge_card_rate': '0.00019'},
        ),
        '0.01%',
      );
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{
            'recharge_card_rate': '0',
            'recharge_card_fix_rate': '0.00',
          },
        ),
        '0.00%',
      );
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{'recharge_card_rate': '12.3456'},
        ),
        '1234.56%',
      );
      expect(MSXXCardActivationWidget.formatRechargeFeeText(null), '--');
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{'recharge_card_rate': 'abc'},
        ),
        '--',
      );
      expect(
        MSXXCardActivationWidget.formatRechargeFeeText(
          const <String, dynamic>{'recharge_card_rate': '-0.05'},
        ),
        '--',
      );
    });

    test(
        'MSXXCardTransactionRecordsController 与 MSXXCardApplyCardController 金额解析不经过 double',
        () async {
      final repo = _FakeL10nXCardRepository()
        ..operationRecords = <Map<String, dynamic>>[
          <String, dynamic>{
            'amt': '100',
            'received_amount': '100.00',
            'fee': '0',
            'order_no': 'ORD_1',
            'card_number': '493728******1234',
            'type': 2,
            'status': 'success',
          },
          <String, dynamic>{
            'amt': '30.00',
            'received_amount': '29.85',
            'fee': '0.15',
            'order_no': 'ORD_2',
            'card_number': '493728******1234',
            'type': 2,
            'status': 'success',
          },
        ];

      final recordsCtrl =
          MSXXCardTransactionRecordsController(repository: repo);
      recordsCtrl.initLoad('CARD_001');
      await Future<void>.delayed(Duration.zero);

      expect(recordsCtrl.records.length, 2);
      expect(recordsCtrl.records[0]['receivedAmount'], '100 USD');
      expect(recordsCtrl.records[1]['receivedAmount'], '29.85 USD');

      final applyCtrl = Get.put(MSXXCardApplyCardController(repository: repo));
      applyCtrl.selectedCardholder.value = <String, dynamic>{
        'holderId': '12',
        'cardTypeId': '5',
      };
      applyCtrl.initialAmount.value = '29.90';
      applyCtrl.handleSubmit();
      await Future<void>.delayed(Duration.zero);

      expect(repo.lastCreatedCardPayload?['amount'], '29.9');
      expect(repo.lastCreatedCardPayload?['amount'] is double, isFalse);

      applyCtrl.initialAmount.value = '';
      applyCtrl.handleSubmit();
      await Future<void>.delayed(Duration.zero);
      expect(repo.lastCreatedCardPayload?['amount'], 0);
      expect(repo.lastCreatedCardPayload?['amount'] is double, isFalse);
    });
  });
}
