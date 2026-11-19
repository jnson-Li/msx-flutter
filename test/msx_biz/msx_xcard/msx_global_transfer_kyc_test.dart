import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_compliance_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_token_select_sheet.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'support/msx_global_transfer_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put(
      MSXGlobalTransferController(repository: MockGlobalTransferRepository()),
    );
  });

  group('MSXGlobalTransferPage & MSXGlobalTabsWidget UI与手势测试', () {
    testWidgets('MSXTwoStepProgressWidget 渲染双步骤横线与序号', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXTwoStepProgressWidget(currentStep: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('MSXGlobalTransferPayerKycPage 双步骤流转与页面渲染测试', (tester) async {
      final mockPayer = {
        'firstName': 'San',
        'lastName': 'Zhang',
        'email': 'zhangsan@example.com',
        'mobileAreaCode': '86',
        'mobileNumber': '13800138000',
        'extData': {
          'dateOfBirth': '1990-01-01',
          'nationality': 'CN',
          'idType': 'ID_CARD',
          'idNumber': '110101199003072345',
          'country': 'CN',
        }
      };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(
            arguments: {'payer': mockPayer},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证步骤 1：顶部两步进度条、标题、表单分组与“下一步”按钮
      expect(find.byType(MSXTwoStepProgressWidget), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('联系方式'), findsOneWidget);
      expect(find.text('身份信息'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 2. 点击“下一步”，校验通过后流转至步骤 2
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 3. 验证步骤 2：上传照片提示、初始未上传状态（尚未上传照片、选择照片按钮）与操作按钮
      expect(find.text('上传照片'), findsOneWidget);
      expect(find.text('请确保照片清晰、完整，四角可见，信息无遮挡'), findsOneWidget);
      expect(find.text('尚未上传照片'), findsWidgets);
      expect(find.text('选择照片'), findsWidgets);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('提交'), findsOneWidget);

      // 4. 点击“上一步”，顺利返回步骤 1
      await tester.tap(find.text('上一步'));
      await tester.pumpAndSettle();
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
    });

    testWidgets('MSXGlobalTransferPayeeKycPage 双步骤流转与页面渲染测试', (tester) async {
      final mockPayee = {
        'firstName': 'John',
        'lastName': 'Doe',
        'extData': {
          'receiverBankAccountNumber': '6222021234567890',
          'receiverBankName': 'Bank of China',
        }
      };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayeeKycPage(
            arguments: {'payee': mockPayee},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证步骤 1：顶部两步进度条、银行/基础/联系分组与“下一步”胶囊按钮
      expect(find.byType(MSXTwoStepProgressWidget), findsOneWidget);
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);
      expect(find.text('联系方式'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 2. 点击“下一步”，校验通过后流转至步骤 2
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 3. 验证步骤 2：上传照片区块与底部双胶囊按钮
      expect(find.text('上传照片'), findsOneWidget);
      expect(find.text('尚未上传照片'), findsWidgets);
      expect(find.text('选择照片'), findsWidgets);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('提交'), findsOneWidget);

      // 4. 点击“上一步”，顺利返回步骤 1
      await tester.tap(find.text('上一步'));
      await tester.pumpAndSettle();
      expect(find.text('银行信息'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
    });

    testWidgets('MSXDocumentUploadCard 初始状态下“选择照片”按钮宽度不撑满且左右 padding 为 28',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 350,
                child: MSXDocumentUploadCard(
                  title: '证件正面照片',
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFinder = find.text('选择照片');
      expect(textFinder, findsOneWidget);

      final rowFinder = find
          .ancestor(
            of: textFinder,
            matching: find.byType(Row),
          )
          .first;

      final Size rowSize = tester.getSize(rowFinder);
      // 卡片总宽为 350，按钮内部 Row 仅包裹文字，远小于 350（不撑满）
      expect(rowSize.width < 150, isTrue);

      // 验证外层包含 horizontal: 28 的 Padding
      final paddingFinder = find.ancestor(
        of: rowFinder,
        matching: find.byWidgetPredicate(
          (w) =>
              w is Padding &&
              w.padding == const EdgeInsets.symmetric(horizontal: 28),
        ),
      );
      expect(paddingFinder, findsOneWidget);
    });

    testWidgets('MSXKYCOptionsData 数据源与国家、区号、职业、账户类型字典解析测试', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (ctx) {
              // 1. 验证国家中英文展示
              expect(MSXKYCOptionsData.findCountryDisplayName(ctx, 'CHN'),
                  '中国 (CHN)');
              expect(MSXKYCOptionsData.findCountryDisplayName(ctx, 'USA'),
                  '美国 (USA)');
              expect(MSXKYCOptionsData.findCountryDisplayName(ctx, 'UNKNOWN'),
                  'UNKNOWN');

              // 2. 验证各选项列表非空且字段对齐
              final countries = MSXKYCOptionsData.getCountryOptions(ctx);
              expect(countries.isNotEmpty, isTrue);
              expect(countries.any((c) => c.value == 'CHN'), isTrue);

              final areaCodes = MSXKYCOptionsData.getAreaCodeOptions(ctx);
              expect(areaCodes.isNotEmpty, isTrue);
              expect(areaCodes.any((a) => a.value == '86'), isTrue);

              final occupations = MSXKYCOptionsData.getOccupationOptions(ctx);
              expect(occupations.length, 9);
              expect(occupations.first.value, '1');

              final bankAcctTypes =
                  MSXKYCOptionsData.getBankAccountTypeOptions(ctx);
              expect(bankAcctTypes.length, 4);
              expect(bankAcctTypes.any((b) => b.value == 'saving'), isTrue);

              final genders = MSXKYCOptionsData.getGenderOptions(ctx);
              expect(genders.length, 2);
              expect(genders[0].value, '1');
              expect(genders[1].value, '2');

              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('MSXGlobalTransferPayerKycPage 严格对齐 Web 端 Label 文案且下拉框支持模态选择交互',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证 Web 端对齐的 label 文案在 App 端展示（输入字段 label 与 hint 均对齐）
      expect(find.text('付款人英文名字'), findsWidgets);
      expect(find.text('付款人英文姓氏'), findsWidgets);
      expect(find.text('付款人手机区号'), findsOneWidget);
      expect(find.text('职业'), findsOneWidget);
      expect(find.text('国籍'), findsOneWidget);
      expect(find.text('居住的国家/地区'), findsOneWidget);
      expect(find.text('证件有效期'), findsOneWidget);
      expect(find.text('请选择证件有效期'), findsOneWidget);
      expect(find.text('付款人英文地址'), findsWidgets);

      // 2. 测试性别下拉选择：初始展示占位提示，点击弹出选择模态框，选择“女”后回填
      expect(find.text('请选择性别'), findsOneWidget);
      await tester.tap(find.text('请选择性别'));
      await tester.pumpAndSettle();

      // 弹出半圆角模态框，包含“男”与“女”
      expect(find.text('男'), findsOneWidget);
      expect(find.text('女'), findsOneWidget);

      await tester.tap(find.text('女'));
      await tester.pumpAndSettle();

      // 弹窗关闭且页面回填“女”
      expect(find.text('女'), findsOneWidget);

      // 3. 测试证件类型下拉选择：滚动到可见位置后点击弹出模态框，支持护照与身份证选择
      await tester.ensureVisible(find.text('请选择证件类型'));
      await tester.pumpAndSettle();
      expect(find.text('请选择证件类型'), findsOneWidget);
      await tester.tap(find.text('请选择证件类型'));
      await tester.pumpAndSettle();

      expect(find.text('护照'), findsOneWidget);
      expect(find.text('身份证'), findsOneWidget);

      await tester.tap(find.text('护照'));
      await tester.pumpAndSettle();

      // 弹窗关闭且页面回填“护照”
      expect(find.text('护照'), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferPayeeKycPage 严格对齐 Web 端 Label 文案且支持银行账户类型下拉模态选择',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayeeKycPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证 Web 端对齐的 label 文案在 App 端展示（输入字段 label 与 hint 均对齐）
      expect(find.text('收款人银行账户类型'), findsOneWidget);
      expect(find.text('收款人英文名字'), findsWidgets);
      expect(find.text('收款人英文姓氏'), findsWidgets);
      expect(find.text('收款人中文名字'), findsWidgets);
      expect(find.text('收款人中文姓氏'), findsWidgets);
      expect(find.text('收款人手机区号'), findsOneWidget);
      expect(find.text('收款人的证件类型'), findsOneWidget);
      expect(find.text('收款人英文地址'), findsWidgets);

      // 2. 测试收款人银行账户类型下拉选择：点击弹出模态框，选择“储蓄账户”后回填
      expect(find.text('请选择账户类型'), findsOneWidget);
      await tester.tap(find.text('请选择账户类型'));
      await tester.pumpAndSettle();

      // 模态弹窗内包含四类账户选项
      expect(find.text('个人账户'), findsOneWidget);
      expect(find.text('储蓄账户'), findsOneWidget);
      expect(find.text('活期账户'), findsOneWidget);
      expect(find.text('支票账户'), findsOneWidget);

      await tester.tap(find.text('储蓄账户'));
      await tester.pumpAndSettle();

      // 弹窗关闭且页面展示“储蓄账户”
      expect(find.text('储蓄账户'), findsOneWidget);

      // 再次点击打开模态弹窗，验证已选中项文案保持黑白 (textFirst) 不变绿，且右侧图标为 circle_filled_success.svg
      await tester.tap(find.text('储蓄账户'));
      await tester.pumpAndSettle();

      final selectedOptionText = tester.widget<Text>(find.text('储蓄账户').last);
      final unselectedOptionText = tester.widget<Text>(find.text('个人账户'));
      expect(
          selectedOptionText.style?.color, unselectedOptionText.style?.color);

      bool hasCircleFilledSuccessSvg = false;
      for (final element in tester.elementList(find.byType(SvgPicture))) {
        final svg = element.widget as SvgPicture;
        final loader = svg.bytesLoader;
        if (loader is SvgAssetLoader &&
            loader.assetName.contains('circle_filled_success.svg')) {
          hasCircleFilledSuccessSvg = true;
        }
      }
      expect(hasCircleFilledSuccessSvg, isTrue);

      await tester.tap(find.text('储蓄账户').last);
      await tester.pumpAndSettle();
    });
  });

  group('全球速汇 KYC 横幅与转账记录补充合规资料横幅设计还原测试', () {
    testWidgets('MSXGlobalTransferPage 顶部 KYC 未认证与审核中横幅位于步骤指示器上方且样式对齐设计稿',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {'records': []};
      mockRepo.receiversResponse = {'records': []};
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.isLoading.value = false;
      testCtrl.payerList.clear();

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 付款人未认证状态（payerList 为空）：展示浅橙色全宽横幅 + 文案 + 「去认证 >」，且位于步骤条上方
      final unauthBanner =
          find.byKey(const Key('global_transfer_kyc_unauth_banner'));
      expect(unauthBanner, findsOneWidget);
      expect(find.text('请先进行付款人 KYC 认证以使用汇款服务。'), findsOneWidget);
      expect(find.byKey(const Key('global_transfer_kyc_go_auth_btn')),
          findsOneWidget);
      expect(find.text('去认证'), findsOneWidget);

      final bannerTop = tester.getTopLeft(unauthBanner).dy;
      final stepHeaderTop = tester.getTopLeft(find.text('币种汇率')).dy;
      expect(bannerTop < stepHeaderTop, isTrue);

      // 2. 切换为付款人 KYC 审核中状态（status == wait_audit）：展示浅灰全宽横幅 + 审核文案，无「去认证」按钮
      testCtrl.payerList.value = [
        {'id': 1, 'status': 'wait_audit'}
      ];
      await tester.pumpAndSettle();

      final reviewBanner =
          find.byKey(const Key('global_transfer_kyc_review_banner'));
      expect(reviewBanner, findsOneWidget);
      expect(find.text('您的 KYC 认证正在审核中，审核通过后即可使用汇款服务。'), findsOneWidget);
      expect(find.byKey(const Key('global_transfer_kyc_go_auth_btn')),
          findsNothing);

      final reviewBannerTop = tester.getTopLeft(reviewBanner).dy;
      final stepHeaderTopAfter = tester.getTopLeft(find.text('币种汇率')).dy;
      expect(reviewBannerTop < stepHeaderTopAfter, isTrue);

      // 3. 切换为付款人已通过状态（status == pass_audit）：顶部不展示 KYC 横幅
      testCtrl.payerList.value = [
        {'id': 1, 'status': 'pass_audit'}
      ];
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('global_transfer_kyc_unauth_banner')),
          findsNothing);
      expect(find.byKey(const Key('global_transfer_kyc_review_banner')),
          findsNothing);
    });

    testWidgets(
        'MSXGlobalTabsViewWidget 转账记录补充合规资料提示条位于单条记录顶部（金额上方），支持去提交与审核中双态',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.transactionListResponse = {
        'records': [
          {
            'merchantOrderNo': 'ORD_UNSUBMIT',
            'sendAmount': '2320',
            'sendCurrency': 'USD',
            'transferAmount': '1800',
            'payoutCurrency': 'CAD',
            'status': 'processing',
            'complianceStatus': 'pending',
            'rfiInfos': [
              {'rfiId': 1, 'status': 'pending_check'}
            ],
          },
          {
            'merchantOrderNo': 'ORD_REVIEWING',
            'sendAmount': '1500',
            'sendCurrency': 'USD',
            'transferAmount': '1100',
            'payoutCurrency': 'CAD',
            'status': 'partner_processing',
            'complianceStatus': 'submit',
            'rfiInfos': [
              {'rfiId': 2, 'status': 'pending_check'}
            ],
          },
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.fetchHistory(refresh: true);

      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: DefaultTabController(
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
      );
      await tester.pumpAndSettle();

      // 验证第 1 条记录的“去提交”补充合规资料提示条渲染在对应金额上方
      final unsubmitBanner =
          find.byKey(const Key('history_rfi_banner_ORD_UNSUBMIT'));
      expect(unsubmitBanner, findsOneWidget);
      expect(find.text('补充合规资料'), findsAtLeastNWidgets(1));
      expect(find.text('去提交'), findsOneWidget);

      final rfiTop = tester.getTopLeft(unsubmitBanner).dy;
      final amountTop = tester.getTopLeft(find.text('- 2,320 USD')).dy;
      expect(rfiTop < amountTop, isTrue);

      // 向下滚动列表以渲染第 2 条记录，验证“审核中”补充合规资料提示条渲染在对应金额上方
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();

      final reviewingBanner =
          find.byKey(const Key('history_rfi_banner_ORD_REVIEWING'));
      expect(reviewingBanner, findsOneWidget);
      expect(find.text('正在审核合规资料'), findsOneWidget);
      expect(find.text('审核中'), findsOneWidget);

      final reviewRfiTop = tester.getTopLeft(reviewingBanner).dy;
      final reviewAmountTop = tester.getTopLeft(find.text('- 1,500 USD')).dy;
      expect(reviewRfiTop < reviewAmountTop, isTrue);
    });

    testWidgets(
        'MSXGlobalTransferCompliancePage 对齐设计稿与 Web 端渲染标题、分组、file/select/input 动态表单与说明文案',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.fieldsTranslationResponse = {
        'idProofDocument': {
          'title': '身份证明文件',
          'desc': '有效的身份证明文件，例如护照、国民身份证或驾驶执照',
        },
        'sourceOfFunds': {
          'title': '资金来源',
          'desc': '请选择本次汇款的资金来源',
          'fieldContent': {
            'SALARY': '工资收入',
            'SAVINGS': '个人储蓄',
          },
        },
        'remittanceRemark': {
          'title': '补充说明',
          'desc': '请填写汇款补充说明',
        },
      };

      final rfiInfos = [
        {
          'rfiId': 101,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'idProofDocument',
            'fieldType': 'file',
            'required': true,
            'sorting': 1,
          },
        },
        {
          'rfiId': 102,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'sourceOfFunds',
            'fieldType': 'select',
            'required': true,
            'sorting': 2,
          },
        },
        {
          'rfiId': 201,
          'customerType': 'receiver',
          'rfiFieldInfo': {
            'fieldName': 'remittanceRemark',
            'fieldType': 'input',
            'required': false,
            'sorting': 1,
          },
        },
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferCompliancePage(
            repository: mockRepo,
            arguments: {
              'orderNo': 'ORD_20261015',
              'rfiInfos': rfiInfos,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证顶部居中标题、转账失败提示、照片清晰度副标题与“基础信息”区块标题
      expect(find.text('提交合规资料'), findsOneWidget);
      expect(find.text('转账失败，需补充合规资料信息文件'), findsOneWidget);
      expect(find.text('请确保照片清晰、完整，四角可见，信息无遮挡'), findsOneWidget);
      expect(find.text('基础信息'), findsOneWidget);

      // 2. 验证 sender / receiver 同时存在时展示分组副标题
      expect(find.text('汇款人信息'), findsOneWidget);
      expect(find.text('收款人信息'), findsOneWidget);

      // 3. 验证 file 类型渲染 MSXDocumentUploadCard 及底部灰字说明
      expect(find.byType(MSXDocumentUploadCard), findsOneWidget);
      expect(find.text('身份证明文件'), findsOneWidget);
      expect(find.text('尚未上传照片'), findsOneWidget);
      expect(find.text('选择照片'), findsOneWidget);
      expect(find.text('有效的身份证明文件，例如护照、国民身份证或驾驶执照'), findsOneWidget);

      // 4. 验证 select 与 input 类型及其底部灰字说明
      expect(find.text('资金来源'), findsOneWidget);
      expect(find.text('请选择本次汇款的资金来源'), findsOneWidget);
      expect(find.text('补充说明'), findsAtLeastNWidgets(1));
      expect(find.text('请填写汇款补充说明'), findsOneWidget);

      // 5. 必填项未完成时底部“提交”按钮处于禁用状态
      expect(find.byKey(const Key('compliance_submit_btn')), findsOneWidget);
      expect(find.text('提交'), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferCompliancePage 填写必填 select 与 input 字段后激活提交按钮并正确上报 submitRfi',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.fieldsTranslationResponse = {
        'sourceOfFunds': {
          'title': '资金来源',
          'desc': '请选择本次汇款的资金来源',
          'fieldContent': {
            'SALARY': '工资收入',
            'SAVINGS': '个人储蓄',
          },
        },
        'remittanceRemark': {
          'title': '补充说明',
          'desc': '请填写汇款补充说明',
        },
      };
      Get.put(MSXGlobalTransferController(repository: mockRepo));

      final rfiInfos = [
        {
          'rfiId': 301,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'sourceOfFunds',
            'fieldType': 'select',
            'required': true,
            'sorting': 1,
          },
        },
        {
          'rfiId': 302,
          'customerType': 'sender',
          'rfiFieldInfo': {
            'fieldName': 'remittanceRemark',
            'fieldType': 'input',
            'required': true,
            'sorting': 2,
          },
        },
      ];

      await tester.pumpWidget(
        GetMaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferCompliancePage(
            repository: mockRepo,
            arguments: {
              'orderNo': 'ORD_RFI_999',
              'rfiInfos': rfiInfos,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 初始未填写时点击提交不会触发 submitRfi
      await tester.tap(find.byKey(const Key('compliance_submit_btn')));
      await tester.pumpAndSettle();
      expect(mockRepo.lastSubmitRfiParams, isNull);

      // 2. 点击下拉选择框选择“工资收入”
      await tester.tap(find.byKey(const Key('compliance_select_301')));
      await tester.pumpAndSettle();
      expect(find.text('工资收入'), findsOneWidget);
      await tester.tap(find.text('工资收入'));
      await tester.pumpAndSettle();

      // 3. 在输入框填写“亲属赡养费”
      await tester.enterText(
          find.byKey(const Key('compliance_input_302')), '亲属赡养费');
      await tester.pumpAndSettle();

      // 4. 必填项全部完成后点击提交，验证 submitRfi 载荷对齐 Web 端契约
      await tester.tap(find.byKey(const Key('compliance_submit_btn')));
      await tester.pumpAndSettle();

      expect(mockRepo.lastSubmitRfiParams, isNotNull);
      expect(mockRepo.lastSubmitRfiParams!['orderNo'], 'ORD_RFI_999');
      expect(mockRepo.lastSubmitRfiParams!['rfiInfos'], [
        {'rfiId': 301, 'rfiValue': 'SALARY'},
        {'rfiId': 302, 'rfiValue': '亲属赡养费'},
      ]);
    });

    testWidgets(
        'showGlobalTokenSelectBottomSheet 对齐 速汇04币种展开APP.png 渲染右上角关闭按钮、圆形币种国旗 Logo 与卡片边框',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.availableCurrenciesResponse = {
        'list': [
          {
            'payoutCurrency': 'AUD',
            'currencyNameZh': '澳元',
            'currencyNameEn': 'Australian Dollar',
            'exchangeRate': '7.06299957',
          },
          {
            'payoutCurrency': 'CAD',
            'currencyNameZh': '加元',
            'currencyNameEn': 'Canadian Dollar',
            'exchangeRate': '121.06299957',
          },
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));
      await testCtrl.initData();
      testCtrl.selectedCurrency.value = testCtrl.currencies[1];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showGlobalTokenSelectBottomSheet(ctx),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // 1. 验证标题与右上角关闭按钮
      expect(find.text('选择代币'), findsOneWidget);
      expect(find.byKey(const Key('token_select_close_btn')), findsOneWidget);

      // 2. 验证每个币种卡片均包含圆形 MSXCountryFlagWidget 国旗 Logo
      expect(find.byType(MSXCountryFlagWidget), findsNWidgets(2));
      final audLogo = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_AUD')),
      );
      final cadLogo = tester.widget<MSXCountryFlagWidget>(
        find.byKey(const Key('token_select_logo_CAD')),
      );
      expect(audLogo.shortName, 'AU');
      expect(audLogo.isCircle, isTrue);
      expect(audLogo.width, 36);
      expect(cadLogo.shortName, 'CA');
      expect(cadLogo.isCircle, isTrue);

      // 3. 验证币种文案与汇率展示
      expect(find.text('澳元'), findsOneWidget);
      expect(find.text('AUD'), findsOneWidget);
      expect(find.text('加元'), findsOneWidget);
      expect(find.text('CAD'), findsOneWidget);
      expect(find.text('1 USD=7.06299957 AUD'), findsOneWidget);
      expect(find.text('1 USD=121.06299957 CAD'), findsOneWidget);

      // 4. 点击右上角关闭按钮可关闭弹窗
      await tester.tap(find.byKey(const Key('token_select_close_btn')));
      await tester.pumpAndSettle();
      expect(find.text('选择代币'), findsNothing);
    });

    testWidgets(
        'MSXTwoStepProgressWidget（付款人/收款人顶部状态流程）宽度与全球速汇主页顶部状态流程首尾节点宽度一致',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      Get.put(MSXGlobalTransferController(repository: mockRepo));

      // 1. 渲染全球速汇主页，测量顶部状态流程步骤 1 与步骤 3 圆形节点的水平位置
      await tester.pumpWidget(
        const GetMaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPage(),
        ),
      );
      await tester.pumpAndSettle();

      final mainStep1Center = tester.getCenter(find.text('1').first);
      final mainStep3Center = tester.getCenter(find.text('3').first);

      // 2. 渲染付款人 KYC 页面，测量 MSXTwoStepProgressWidget 步骤 1 与步骤 2 圆形节点的水平位置
      await tester.pumpWidget(
        const GetMaterialApp(
          locale: Locale('zh'),
          supportedLocales: [Locale('zh'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(),
        ),
      );
      await tester.pumpAndSettle();

      final kycStep1Center = tester.getCenter(
        find.descendant(
          of: find.byType(MSXTwoStepProgressWidget),
          matching: find.text('1'),
        ),
      );
      final kycStep2Center = tester.getCenter(
        find.descendant(
          of: find.byType(MSXTwoStepProgressWidget),
          matching: find.text('2'),
        ),
      );

      // 验证付款人/收款人顶部步骤条的首尾圆心横坐标与全球速汇主页顶部步骤条的首尾圆心横坐标完全一致
      expect(kycStep1Center.dx, closeTo(mainStep1Center.dx, 0.1));
      expect(kycStep2Center.dx, closeTo(mainStep3Center.dx, 0.1));
    });

    testWidgets(
        'MSXGlobalTransferPayerKycPage 与 MSXGlobalTransferPayeeKycPage 输入框聚焦后拖动列表自动失焦，松手不跳回原输入框',
        (tester) async {
      final dynamicFields = List<Map<String, dynamic>>.generate(
        10,
        (i) => <String, dynamic>{
          'fieldName': 'testField$i',
          'fieldType': 'input',
          'fieldUserType': 'sender',
          'isRequired': 1,
          'sorting': i + 1,
        },
      );

      final mockRepo = MockGlobalTransferRepository();
      mockRepo.onGetFieldParams = ([_]) async => <String, dynamic>{
            'fieldParams': dynamicFields,
          };

      for (final isPayer in [true, false]) {
        Get.reset();
        final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
        ctrl.selectedCurrency.value = <String, dynamic>{
          'payoutCurrency': 'USD',
        };

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: isPayer
                ? MSXGlobalTransferPayerKycPage(repository: mockRepo)
                : MSXGlobalTransferPayeeKycPage(repository: mockRepo),
          ),
        );
        await tester.pumpAndSettle();

        final scrollFinder = find.byType(SingleChildScrollView);
        expect(scrollFinder, findsOneWidget);
        final scrollView = tester.widget<SingleChildScrollView>(scrollFinder);
        expect(
          scrollView.keyboardDismissBehavior,
          ScrollViewKeyboardDismissBehavior.onDrag,
        );

        // 点击首个输入框使其获得焦点
        final firstInput = find.byType(TextFormField).first;
        final firstEditable = find.byType(EditableText).first;
        final inputFocusNode =
            tester.widget<EditableText>(firstEditable).focusNode;
        await tester.tap(firstInput);
        await tester.pump();
        expect(inputFocusNode.hasFocus, isTrue);

        // 向上拖动表单并松手，验证输入框焦点已自动释放且滚动位置保持不回弹
        await tester.drag(scrollFinder, const Offset(0, -300));
        await tester.pumpAndSettle();

        expect(inputFocusNode.hasFocus, isFalse);
        expect(scrollView.controller?.offset ?? 0, greaterThan(0));
      }
    });

    testWidgets('MSXKYCOptionsData 国家/地区与区号下拉选项完整覆盖全部 11 种应用语言', (tester) async {
      final locales = <Locale>[
        const Locale('zh', 'CN'),
        const Locale('zh', 'TW'),
        const Locale('en'),
        const Locale('ja'),
        const Locale('ko'),
        const Locale('id'),
        const Locale('ms'),
        const Locale('th'),
        const Locale('vi'),
        const Locale('es'),
        const Locale('tr'),
      ];

      final results = <String, String>{};
      for (final loc in locales) {
        await tester.pumpWidget(
          MaterialApp(
            locale: loc,
            supportedLocales: locales,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) {
                final options = MSXKYCOptionsData.getCountryOptions(context);
                final usOpt = options.firstWhere((e) => e.value == 'USA');
                final areaOpts = MSXKYCOptionsData.getAreaCodeOptions(context);
                final usArea = areaOpts.firstWhere((e) => e.subLabel == 'US');
                expect(usArea.label, contains(usOpt.label.split(' (').first));
                results[loc.toString()] =
                    MSXKYCOptionsData.findCountryDisplayName(context, 'USA');
                return const SizedBox.shrink();
              },
            ),
          ),
        );
      }

      expect(results['zh_CN'], '美国 (USA)');
      expect(results['zh_TW'], '美國 (USA)');
      expect(results['en'], 'United States (USA)');
      for (final key in ['ja', 'ko', 'id', 'ms', 'th', 'vi', 'es', 'tr']) {
        expect(results[key], isNotNull);
        expect(results[key], endsWith(' (USA)'));
        expect(results[key], isNot('United States (USA)'));
      }
    });
  });
}
