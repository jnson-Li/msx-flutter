import 'dart:async';
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_purpose_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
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
    // 验证汇款目的信息页面 (Step 4) 与顶部流程状态组件视觉与交互对齐设计图（无汇款摘要与底部 Tab）
    testWidgets('汇款目的信息页面 (Step 4) 与顶部流程状态组件对齐设计图改造测试', (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      mockRepo.sendersResponse = {
        'records': [
          {
            'senderId': 'P001',
            'senderName': 'Zhang San',
            'kycStatus': '3',
            'phone': '+86 13800000000',
            'email': 'zs@example.com',
            'payoutCurrency': 'CAD',
          }
        ]
      };
      mockRepo.receiversResponse = {
        'records': [
          {
            'receiverId': 'R001',
            'receiverName': 'Liam Tremblay',
            'kycStatus': '3',
            'phone': '+44 787639712',
            'bankAccount': '428852******9250',
            'bankName': 'Royal Bank of Canada',
            'payoutCurrency': 'CAD',
          }
        ]
      };
      final testCtrl =
          Get.put(MSXGlobalTransferController(repository: mockRepo));

      testCtrl.selectedCurrency.value = {
        'payoutCurrency': 'CAD',
        'exchangeRate': '1.0',
        'feeRate': '0.0',
        'fixedFee': '0.0',
      };
      testCtrl.accountBalance.value = '1000.00';
      testCtrl.sendNumber.value = '50.00';
      testCtrl.receiveNumber.value = '50.00';
      testCtrl.selectedPayer.value = mockRepo.sendersResponse!['records']![0];
      testCtrl.selectedPayee.value = mockRepo.receiversResponse!['records']![0];

      // 跳转至步骤四：汇款目的信息页面
      testCtrl.goToStep(4);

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

      // 1. 验证顶部改造后的状态指示组件（币种汇率已完成带对勾、汇款信息进行中带序号2、生成转账记录未激活带序号3）
      expect(find.text('币种汇率'), findsOneWidget);
      expect(find.text('汇款信息'), findsOneWidget);
      expect(find.text('生成转账记录'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget); // 步骤一已完成徽章
      expect(find.text('2'), findsOneWidget); // 步骤二进行中徽章
      expect(find.text('3'), findsOneWidget); // 步骤三未激活徽章

      // 2. 验证主标题“汇款目的信息”
      expect(find.text('汇款目的信息'), findsOneWidget);

      // 3. 验证表单四个关键字段 Label 及各自对应的 Helper 说明文本
      expect(find.text('汇款目的'), findsOneWidget);
      expect(find.text('解释金融交易或汇款的原因'), findsOneWidget);

      expect(find.text('与收款人的关系'), findsOneWidget);
      expect(find.text('付款人与收款人的关系'), findsOneWidget);

      expect(find.text('附言'), findsOneWidget);
      expect(find.text('付款人关于交易的任何额外评论或备注'), findsOneWidget);

      expect(find.text('收款金额'), findsOneWidget);
      expect(find.text('此次交易的收款金额'), findsOneWidget);

      // 4. 验证收款金额只读展示框显示 50.00 CAD
      expect(find.text('50.00 CAD'), findsOneWidget);

      // 5. 验证“汇款目的”模态下拉选择交互：点击弹出半屏选择器，选择“生活费用”回填
      expect(find.text('请选择'), findsNWidgets(2)); // 汇款目的与关系两个下拉框占位符
      await tester.tap(find.text('请选择').first);
      await tester.pumpAndSettle();

      // 弹窗中包含常见用途选项
      expect(find.text('生活费用'), findsOneWidget);
      expect(find.text('家庭支持'), findsOneWidget);
      expect(find.text('商业服务'), findsOneWidget);

      await tester.tap(find.text('生活费用'));
      await tester.pumpAndSettle();

      // 弹窗关闭，汇款目的已回填“生活费用”
      expect(find.text('生活费用'), findsOneWidget);
      expect(testCtrl.purposeFormValues['purposeOfRemittance'], '2');

      // 再次点击打开“汇款目的”模态弹窗，验证选中项展示实心深黑对勾徽章 (circle_filled_success.svg)
      await tester.tap(find.text('生活费用'));
      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsWidgets);

      // 验证弹窗内选项文案与弹窗顶部标题（title）在左侧垂直对齐（X 坐标完全一致，均为 16.0）
      final sheetTitleTopLeft = tester.getTopLeft(find.text('汇款目的').last);
      final optionTopLeft = tester.getTopLeft(find.text('家庭支持'));
      expect(sheetTitleTopLeft.dx, optionTopLeft.dx);

      // 验证弹窗选项列表项设置了 contentPadding: EdgeInsets.zero，消除了默认水平缩进
      final listTiles = tester.widgetList<ListTile>(find.byType(ListTile));
      for (final tile in listTiles) {
        expect(tile.contentPadding, EdgeInsets.zero);
      }

      await tester.tap(find.text('生活费用').last);
      await tester.pumpAndSettle();

      // 6. 严格验证约束：绝对不包含“汇款摘要”，绝对不包含底部 Tab 列表
      expect(find.text('汇款摘要'), findsNothing);
      expect(find.byType(MSXGlobalTabsWidget), findsNothing);
      expect(find.byType(MSXGlobalTabsViewWidget), findsNothing);

      // 7. 验证底部固定操作栏包含“上一步”与“下一步”
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 8. 验证必填项报错：点击下一步时，未填写的输入框报红并在其下方展示红字提示（对齐 Web 端）
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 汇款目的已选，未报错；关系与附言未填写，在输入框下方展示红字
      expect(find.text('与收款人的关系不能为空'), findsOneWidget);
      expect(find.text('附言不能为空'), findsOneWidget);

      // 验证输入框报红：包含 Color(0xFFD32F2F) 的红色边框
      final redContainers =
          tester.widgetList<Container>(find.byWidgetPredicate((w) {
        if (w is Container && w.decoration is BoxDecoration) {
          final box = w.decoration as BoxDecoration;
          return box.border?.top.color == const Color(0xFFD32F2F);
        }
        return false;
      }));
      expect(redContainers.length, 2); // 关系与附言两个输入框报红

      // 9. 补齐“与收款人的关系”与“附言”后再次点击“下一步”，弹出“谷歌验证码”底部安全校验弹窗
      testCtrl.onPurposeFieldChanged('relationshipWithReceiver', '3');
      testCtrl.onPurposeFieldChanged('remark', '帮我买个iPhone');
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一步'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 验证谷歌验证码弹窗各核心视觉元素（严格对齐 `速汇 · 11 谷歌验证码 · APP.png`）
      expect(find.byType(MSXGlobalTransferGoogleVerifySheet), findsOneWidget);
      expect(find.text('谷歌验证码'), findsOneWidget);
      expect(find.text('请输入谷歌验证器中的6位验证码以完成安全验证。'), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_pinput')), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_paste_btn')), findsOneWidget);
      expect(find.text('粘贴'), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_cancel_btn')), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      expect(find.byKey(const Key('google_2fa_confirm_btn')), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);

      // 未输入满6位时，“确认”按钮处于禁用状态
      final confirmBtnBefore = tester.widget<ElevatedButton>(
        find.byKey(const Key('google_2fa_confirm_btn')),
      );
      expect(confirmBtnBefore.onPressed, isNull);

      // 验证“粘贴”按钮与弹窗标题左边缘垂直对齐（X 坐标一致）
      final verifyTitleLeft = tester.getTopLeft(find.text('谷歌验证码')).dx;
      final pasteBtnLeft = tester.getTopLeft(find.text('粘贴')).dx;
      expect(verifyTitleLeft, pasteBtnLeft);

      // 填入 6 位验证码后，“确认”按钮切换为激活态
      final sheetState = tester.state<MSXGlobalTransferGoogleVerifySheetState>(
        find.byType(MSXGlobalTransferGoogleVerifySheet),
      );
      sheetState.fillCode('123456');
      await tester.pump();

      final confirmBtnAfter = tester.widget<ElevatedButton>(
        find.byKey(const Key('google_2fa_confirm_btn')),
      );
      expect(confirmBtnAfter.onPressed, isNotNull);

      // 点击“取消”按钮关闭弹窗
      await tester.tap(find.byKey(const Key('google_2fa_cancel_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(MSXGlobalTransferGoogleVerifySheet), findsNothing);
    });
  });

  group('MSXGlobalTransferController & Strings - 边界、竞态与契约修复回归测试', () {
    tearDown(() => MSXAppInfoManager().appInfo = null);

    test('fetchFieldParams 竞态保护、purpose 其他项排尾、自动金额取整与 regex 正则校验', () async {
      final mockRepo = MockGlobalTransferRepository();
      final audCompleter = Completer<dynamic>();
      final cnyCompleter = Completer<dynamic>();
      mockRepo.onGetFieldParams = ([data]) => data?['payoutCurrency'] == 'AUD'
          ? audCompleter.future
          : cnyCompleter.future;

      final ctrl = MSXGlobalTransferController(repository: mockRepo)
        ..receiveNumber.value = '724.58';
      ctrl.selectedCurrency.value = {'payoutCurrency': 'AUD'};
      final slowFuture = ctrl.fetchFieldParams();
      ctrl.selectedCurrency.value = {'payoutCurrency': 'CNY'};
      final fastFuture = ctrl.fetchFieldParams();

      cnyCompleter.complete({
        'fieldParams': [
          {
            'fieldName': 'purposeOfRemittance',
            'fieldUserType': 'common',
            'sorting': 1,
            'required': true,
            'selectValues': [
              {'valueId': '9', 'value': 'Other'},
              {'valueId': '1', 'value': 'Family support'}
            ],
          },
          {
            'fieldName': 'remark',
            'fieldUserType': 'common',
            'sorting': 2,
            'required': true,
            'regex': r'^[a-zA-Z0-9 ]+$'
          },
          {
            'fieldName': 'transferAmount',
            'fieldUserType': 'common',
            'sorting': 3,
            'required': true,
            'regex': r'^\d*\.00$'
          },
        ],
      });
      await fastFuture;
      audCompleter.complete({
        'fieldParams': [
          {'fieldName': 'audOnlyField', 'fieldUserType': 'common', 'sorting': 1}
        ],
      });
      await slowFuture;

      expect(ctrl.commonFields.map((f) => f['fieldName']).toList(),
          ['purposeOfRemittance', 'remark', 'transferAmount']);
      expect((ctrl.commonFields.first['selectValues'] as List).last['valueId'],
          '9');
      expect(ctrl.purposeFormValues['transferAmount'], '724.00');

      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
      ctrl.purposeFormValues.addAll({
        'purposeOfRemittance': '1',
        'remark': '非法中文@#',
        'transferAmount': '724.50',
      });
      expect(ctrl.validateStepFour(), '附言格式不正确');
      expect(ctrl.purposeFormErrors['transferAmount'],
          '转账金额整数部分可以为空或是任意多个数字，小数部分必须是恰好两个零');

      ctrl.onPurposeFieldChanged('remark', 'Family living 2026');
      ctrl.onPurposeFieldChanged('transferAmount', '724.00');
      expect(ctrl.validateStepFour(), isNull);
    });
  });

  group('全球速汇 UI 假默认值清除、输入限制、币种切换同步与 2FA 错误透传测试', () {
    testWidgets('MSXPurposeStepWidget 动态字段失败重试、自定义字段翻译防误匹配及 2FA 提交业务错误透传与成功跳转',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      bool failFieldParams = true;
      mockRepo.onGetFieldParams = ([data]) async {
        if (failFieldParams) throw Exception('field params failed');
        return {
          'fieldParams': [
            {
              'fieldName': 'purposeOfRemittance',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'required': true,
              'sorting': 1,
              'selectValues': [
                {'valueId': '1', 'value': 'Family support'}
              ],
            },
            {
              'fieldName': 'relationshipWithReceiver',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'required': true,
              'sorting': 2,
              'selectValues': [
                {'valueId': '2', 'value': 'Family'}
              ],
            },
            {
              'fieldName': 'remark',
              'fieldUserType': 'common',
              'fieldType': 'text',
              'required': true,
              'sorting': 3,
            },
            {
              'fieldName': 'refundReferenceCode',
              'fieldUserType': 'common',
              'fieldType': 'text',
              'required': false,
              'sorting': 4,
            },
          ],
        };
      };
      mockRepo.fieldsTranslationResponse = {
        'refundReferenceCode': {'title': '退汇参考编号', 'desc': '可选填写的退汇追踪号'},
      };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      ctrl.accountBalance.value = '1000.00';
      ctrl.selectedCurrency.value = {
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.400',
        'feeRate': '1.0',
        'fixedFee': '1.00',
        'minQuota': '10',
        'maxQuota': '5000',
      };
      ctrl.onSendAmountChanged('100.00');
      ctrl.payerList.value = [
        {'id': 1, 'status': 'pass_audit', 'senderName': 'Alice'}
      ];
      ctrl.selectedPayer.value = ctrl.payerList.first;
      ctrl.payeeList.value = [
        {'id': 2, 'status': 'pass_audit', 'receiverName': 'Bob'}
      ];
      ctrl.selectedPayee.value = ctrl.payeeList.first;
      ctrl.currentStep.value = 4;

      await ctrl.fetchFieldParams();
      expect(ctrl.fieldParamsLoadError.value, isTrue);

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

      // 1. 字段拉取失败时展示重试按钮而非假兜底字段，点击重试后加载真实动态字段且含 refund 字段不被误译为资金来源
      expect(find.byKey(const Key('purpose_fields_retry_btn')), findsOneWidget);
      failFieldParams = false;
      await tester.tap(find.byKey(const Key('purpose_fields_retry_btn')));
      await tester.pumpAndSettle();

      expect(find.text('退汇参考编号'), findsOneWidget);
      expect(find.text('可选填写的退汇追踪号'), findsOneWidget);
      expect(find.text('资金来源'), findsNothing);

      // 2. 填齐必填字段后触发 2FA 提交：首次抛出 MSXJCBizError 透传后端消息，二次成功后跳转至结果页
      ctrl.onPurposeFieldChanged('purposeOfRemittance', '1');
      ctrl.onPurposeFieldChanged('relationshipWithReceiver', '2');
      ctrl.onPurposeFieldChanged('remark', 'living cost');
      await tester.pumpAndSettle();

      bool failTransferOnce = true;
      mockRepo.onTransfer = (data) async {
        if (failTransferOnce) {
          throw MSXJCBizError(
            requestOptions:
                RequestOptions(path: '/api/xcard/gt/transaction/transfer'),
            code: '400102',
            type: MSXJCErrorType.other,
            message: '谷歌验证码校验未通过',
            ma: const [],
            mc: '400102',
          );
        }
        return {'merchantOrderNo': 'TXN_SUCCESS_888'};
      };

      await tester.tap(find.text('下一步'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final sheetState = tester.state<MSXGlobalTransferGoogleVerifySheetState>(
        find.byType(MSXGlobalTransferGoogleVerifySheet),
      );
      sheetState.fillCode('111111');
      await tester.pump();

      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pumpAndSettle();
      expect(find.text('谷歌验证码校验未通过'), findsOneWidget);
      expect(find.byType(MSXGlobalTransferGoogleVerifySheet), findsOneWidget);

      failTransferOnce = false;
      sheetState.fillCode('222222');
      await tester.pump();
      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pumpAndSettle();

      expect(mockRepo.last2FaBizType, '21');
      expect(mockRepo.last2FaVerifiedCode, '222222');
      expect(
        mockRepo.lastTransferParams?['twoFACode'],
        'fa_res_test_00000000000000222222',
      );
      expect(find.byType(MSXGlobalTransferResultPage), findsOneWidget);
    });

    testWidgets(
        'MSXPurposeStepWidget 汇款目的信息页：关系(senderRelationship)、资金来源(senderSourceOfFund)与来源说明(sourceDescription)在服务端英文回退及已本地化返回下均准确渲染中文标题、说明、下拉选项及必填报错',
        (tester) async {
      Get.reset();
      final prevAppInfo = MSXAppInfoManager().appInfo;
      addTearDown(() {
        MSXAppInfoManager().appInfo = prevAppInfo;
      });
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');

      // 构造服务端真实变体字段：senderRelationship(1=Family,7=Client,8=Supplier)、senderSourceOfFund 与 sourceDescription 均返回英文回退
      final mockRepo = MockGlobalTransferRepository()
        ..fieldParamsResponse = {
          'fieldParams': [
            {
              'fieldName': 'purposeOfRemittance',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'fieldTitle': 'Purpose of Remittance',
              'fieldDescription': 'Reason for transfer',
              'required': true,
              'sorting': 1,
              'selectValues': [
                {'valueId': '1', 'value': 'Family expenses'},
                {'valueId': '2', 'value': 'Savings'},
              ],
            },
            {
              'fieldName': 'senderRelationship',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'fieldTitle': 'Sender Relationship',
              'fieldDescription': 'Relationship between sender and receiver',
              'required': true,
              'sorting': 2,
              'selectValues': [
                {'valueId': '1', 'value': 'Family'},
                {'valueId': '3', 'value': 'Self'},
                {'valueId': '7', 'value': 'Client'},
                {'valueId': '8', 'value': 'Supplier'},
              ],
            },
            {
              'fieldName': 'senderSourceOfFund',
              'fieldUserType': 'common',
              'fieldType': 'select',
              'fieldTitle': 'Source of Fund',
              'fieldDescription': 'Source of funds for this remittance',
              'required': true,
              'sorting': 3,
              'selectValues': [
                {'valueId': '1', 'value': 'Salary'},
                {'valueId': '2', 'value': 'Savings'},
              ],
            },
            {
              'fieldName': 'sourceDescription',
              'fieldUserType': 'common',
              'fieldType': 'text',
              'fieldTitle': 'Source Description',
              'fieldDescription': 'Please explain the source of funds',
              'required': true,
              'sorting': 4,
            },
          ],
        }
        ..fieldsTranslationResponse = {
          'senderRelationship': 'Sender Relationship',
          'senderSourceOfFund': {
            'title': 'Source of Fund',
            'desc': 'Explain sender source of funds',
          },
          'sourceDescription': 'Source Description',
        };

      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      ctrl.accountBalance.value = '1000.00';
      ctrl.selectedCurrency.value = {
        'payoutCurrency': 'AUD',
        'exchangeRate': '1.400',
        'feeRate': '1.0',
        'fixedFee': '1.00',
        'minQuota': '10',
        'maxQuota': '5000',
      };
      ctrl.onSendAmountChanged('100.00');
      ctrl.payerList.value = [
        {'id': 1, 'status': 'pass_audit', 'senderName': 'Alice'}
      ];
      ctrl.selectedPayer.value = ctrl.payerList.first;
      ctrl.payeeList.value = [
        {'id': 2, 'status': 'pass_audit', 'receiverName': 'Bob'}
      ];
      ctrl.selectedPayee.value = ctrl.payeeList.first;
      ctrl.currentStep.value = 4;
      await ctrl.fetchFieldParams();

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

      // 1. 校验关系、汇款人资金来源与来源说明标题及下方辅助说明均显示为中文，且来源说明保持为文本输入框
      expect(find.text('与收款人的关系'), findsOneWidget);
      expect(find.text('付款人与收款人的关系'), findsOneWidget);
      expect(find.text('汇款人资金来源'), findsOneWidget);
      expect(find.text('来源说明'), findsOneWidget);
      expect(find.text('解释汇款人的资金来源'), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey('purpose_input_AUD_sourceDescription')),
        findsOneWidget,
      );
      expect(find.text('Sender Relationship'), findsNothing);
      expect(find.text('Source Description'), findsNothing);

      // 2. 点击下一步触发必填校验：报错文案必须与页面中文标题完全一致
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(find.text('与收款人的关系不能为空'), findsOneWidget);
      expect(find.text('汇款人资金来源不能为空'), findsOneWidget);
      expect(find.text('来源说明不能为空'), findsOneWidget);

      // 3. 打开“与收款人的关系”下拉弹窗：valueId=1 & value=Family 必须显示“亲属/家人”而非“本人”，且 Client/Supplier 映射为“客户/供应商”
      final selectPlaceholders = find.text('请选择');
      expect(selectPlaceholders, findsNWidgets(3));
      await tester.tap(selectPlaceholders.at(1));
      await tester.pumpAndSettle();

      expect(find.text('亲属/家人'), findsOneWidget);
      expect(find.text('本人'), findsOneWidget);
      expect(find.text('客户'), findsOneWidget);
      expect(find.text('供应商'), findsOneWidget);
      await tester.tap(find.text('客户'));
      await tester.pumpAndSettle();
      expect(ctrl.purposeFormValues['senderRelationship'], '7');
      expect(find.text('客户'), findsOneWidget);

      // 4. 打开“汇款人资金来源”下拉弹窗：英文 Salary / Savings 映射为“工资收入 / 个人储蓄”
      await tester.tap(find.text('请选择').last);
      await tester.pumpAndSettle();
      expect(find.text('工资收入'), findsOneWidget);
      expect(find.text('个人储蓄'), findsOneWidget);
      await tester.tap(find.text('工资收入'));
      await tester.pumpAndSettle();
      expect(ctrl.purposeFormValues['senderSourceOfFund'], '1');
      expect(find.text('工资收入'), findsOneWidget);

      // 5. 当服务端携带 my-stonks-lang: zh 已下发本地化中文标题、说明与选项（如“家庭”）时，原样保留不误改写为“本人”
      mockRepo.fieldParamsResponse = {
        'fieldParams': [
          {
            'fieldName': 'senderRelationship',
            'fieldUserType': 'common',
            'fieldType': 'select',
            'required': true,
            'sorting': 1,
            'selectValues': [
              {'valueId': '1', 'value': '家庭'},
              {'valueId': '2', 'value': '朋友'},
            ],
          },
          {
            'fieldName': 'sourceDescription',
            'fieldUserType': 'common',
            'fieldType': 'text',
            'required': true,
            'sorting': 2,
          },
        ],
      };
      mockRepo.fieldsTranslationResponse = {
        'senderRelationship': {'title': '汇款人与收款人关系', 'desc': '请选择真实社会关系'},
        'sourceDescription': {'title': '资金来源详细说明', 'desc': '请补充资金来源背景'},
      };
      ctrl.onPurposeFieldChanged('senderRelationship', '1');
      ctrl.onPurposeFieldChanged('sourceDescription', '工资奖金结余');
      await ctrl.fetchFieldParams();
      await tester.pumpAndSettle();

      expect(find.text('汇款人与收款人关系'), findsOneWidget);
      expect(find.text('请选择真实社会关系'), findsOneWidget);
      expect(find.text('资金来源详细说明'), findsOneWidget);
      expect(find.text('请补充资金来源背景'), findsOneWidget);
      expect(find.text('家庭'), findsOneWidget);

      // 6. 校验繁体中文与英文环境下的语义解析结果
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'senderRelationship',
          field: const {'fieldTitle': 'Sender Relationship'},
        ),
        '與收款人的關係',
      );
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'sourceOfFundsDescription',
          field: const {'fieldTitle': 'Source Description'},
        ),
        '來源說明',
      );
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'en');
      expect(
        MSXPurposeFieldL10n.resolveFieldTitle(
          context: null,
          name: 'sourceDescription',
          field: const {'fieldTitle': 'Source Description'},
          fieldsTranslation: const {'sourceDescription': 'Source Description'},
        ),
        'Source Description',
      );
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh');
    });

    testWidgets(
        'MSXPurposeStepWidget 汇款目的信息下拉框、文本输入框与到账金额展示框浅色/深色双主题（dark #23272E / light #F7F8FA）动态切换校验',
        (tester) async {
      Get.reset();
      final mockRepo = MockGlobalTransferRepository();
      final ctrl = Get.put(MSXGlobalTransferController(repository: mockRepo));
      await tester.pump();

      ctrl.sendNumber.value = '100';
      ctrl.receiveNumber.value = '135';
      ctrl.selectedCurrency.value = {'payoutCurrency': 'CAD'};

      late void Function(bool isDark) switchTheme;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, outerSetState) {
            bool isDark = false;
            return StatefulBuilder(
              builder: (context, setState) {
                switchTheme = (bool nextDark) {
                  setState(() {
                    isDark = nextDark;
                  });
                };
                final appTheme =
                    isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light();
                return MSXAppTheme(
                  theme: appTheme,
                  child: MaterialApp(
                    locale: const Locale('zh', 'CN'),
                    theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
                    supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
                    localizationsDelegates: const [
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    home: const Scaffold(
                      body: SingleChildScrollView(
                        child: MSXPurposeStepWidget(),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      void expectPurposeFieldsTheme({
        required Color expectedBoxBg,
        required Color expectedTitleColor,
        required Color expectedAmountTextColor,
      }) {
        final headerText = tester.widget<Text>(find.text('汇款目的信息'));
        expect(headerText.style?.color, expectedTitleColor);

        final selectPlaceholderFinder = find.text('请选择').first;
        final selectContainer = tester.widget<Container>(
          find
              .ancestor(
                of: selectPlaceholderFinder,
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (selectContainer.decoration as BoxDecoration).color,
          expectedBoxBg,
        );

        final inputContainer = tester.widget<Container>(
          find
              .ancestor(
                of: find.byKey(const ValueKey('purpose_input_CAD_remark')),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (inputContainer.decoration as BoxDecoration).color,
          expectedBoxBg,
        );

        final amountFinder = find.text('135 CAD');
        final amountText = tester.widget<Text>(amountFinder);
        expect(amountText.style?.color, expectedAmountTextColor);
        final amountContainer = tester.widget<Container>(
          find
              .ancestor(
                of: amountFinder,
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (amountContainer.decoration as BoxDecoration).color,
          expectedBoxBg,
        );
      }

      // Light 主题校验
      expect(Get.isDarkMode, isFalse);
      expectPurposeFieldsTheme(
        expectedBoxBg: const Color(0xFFF7F8FA),
        expectedTitleColor: MSXColors.light().textFirst,
        expectedAmountTextColor: const Color(0xFF9EA4AF),
      );

      // 切换 Dark 主题校验
      switchTheme(true);
      await tester.pumpAndSettle();
      expect(Get.isDarkMode, isFalse);
      expectPurposeFieldsTheme(
        expectedBoxBg: const Color(0xFF23272E),
        expectedTitleColor: MSXColors.dark().textFirst,
        expectedAmountTextColor: const Color(0xFF86909C),
      );
    });
  });
}
