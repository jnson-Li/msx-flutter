import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_details_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_set_cardholder_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_transaction_details_page.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';

Widget _buildHostApp({
  required Widget home,
  Locale locale = const Locale('zh', 'CN'),
}) {
  return MaterialApp(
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

  group('MSXXCardHolderNameHelper 持卡人姓名格式化与校验测试（对齐 Web SetCardHolderSheet.jsx）',
      () {
    test('formatCardholderName：纯中日韩姓名按「姓+名」无空格拼接，英文或混用按「First Last」空格拼接', () {
      expect(
        MSXXCardHolderNameHelper.formatCardholderName('伟', '张'),
        '张伟',
      );
      expect(
        MSXXCardHolderNameHelper.formatCardholderName('太郎', '山田'),
        '山田太郎',
      );
      expect(
        MSXXCardHolderNameHelper.formatCardholderName('John', 'Doe'),
        'John Doe',
      );
      expect(
        MSXXCardHolderNameHelper.formatCardholderName('  Alice ', ' Smith  '),
        'Alice Smith',
      );
      expect(
        MSXXCardHolderNameHelper.formatCardholderName('', ''),
        '',
      );
    });

    testWidgets('validate：覆盖空值、单字段缺失、非法字符/超长、跨语种混用与合法通过', (tester) async {
      late BuildContext capturedContext;
      await tester.pumpWidget(
        _buildHostApp(
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 姓和名均为空
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: '  ',
          lastName: '',
        ),
        '请输入持卡人的姓氏和名字',
      );

      // 2. 仅姓氏为空
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: '三',
          lastName: '',
        ),
        '请输入持卡人的姓氏',
      );

      // 3. 仅名字为空
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: '',
          lastName: '张',
        ),
        '请输入持卡人的名字',
      );

      // 4. 含数字或非法符号
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: 'San123',
          lastName: 'Zhang',
        ),
        '持卡人姓名仅支持中文、英文、日文、韩文，姓/名各最多16个字符',
      );

      // 5. 超过 16 个字符
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: 'A' * 17,
          lastName: 'Smith',
        ),
        '持卡人姓名仅支持中文、英文、日文、韩文，姓/名各最多16个字符',
      );

      // 6. 中英文混用（不同语种脚本）
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: 'John',
          lastName: '张',
        ),
        '姓氏和名字请使用同一种语言',
      );

      // 7. 纯中文、纯日文、纯韩文、中日混用及恰好 16 字符边界合法通过
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: '三',
          lastName: '张',
        ),
        isNull,
      );
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: '太郎',
          lastName: '山田',
        ),
        isNull,
      );
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: '철수',
          lastName: '김',
        ),
        isNull,
      );
      expect(
        MSXXCardHolderNameHelper.validate(
          capturedContext,
          firstName: 'A' * 16,
          lastName: "O'Connor",
        ),
        isNull,
      );
    });
  });

  group('MSXXCardTransactionDetailsPage 基本信息精简与编辑持卡人端到端交互测试', () {
    testWidgets('基本信息区域不展示地址与手机号，保留持卡人、邮箱与单笔交易额度', (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/info') {
            return <String, dynamic>{
              'card_no': 'CARD_INFO_001',
              'cardNumber': '400011******8471',
              'organizationCode': 'VISA',
              'status': 'normal',
              'holderId': 1024,
              'firstName': 'John',
              'lastName': 'Doe',
              'address1': '742 Evergreen Terrace',
              'city': 'Springfield',
              'state': 'IL',
              'zipCode': '62704',
              'country': 'US',
              'phone': '+1 555-0199',
              'limit': '50000 USD',
              'wsbUserInfo': <String, dynamic>{
                'email': 'holder@msx.com',
                'amount': '360.00',
              },
            };
          }
          return <String, dynamic>{
            'list': <dynamic>[],
            'count': 0,
          };
        },
      );
      Get.put(MSXXcardController(repository: repo));

      await tester.pumpWidget(
        _buildHostApp(
          home: MSXXCardTransactionDetailsPage(
            cardNo: 'CARD_INFO_001',
            cardNumber: '400011******8471',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 验证持卡人、邮箱、单笔交易额度正常展示
      expect(find.text('持卡人'), findsOneWidget);
      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('邮箱'), findsOneWidget);
      expect(find.text('holder@msx.com'), findsOneWidget);
      expect(find.text('单笔交易额度'), findsOneWidget);
      expect(find.text('50000 USD'), findsOneWidget);

      // 验证地址和手机号不展示
      expect(find.text('地址'), findsNothing);
      expect(find.textContaining('742 Evergreen Terrace'), findsNothing);
      expect(find.text('手机号'), findsNothing);
      expect(find.text('+1 555-0199'), findsNothing);
    });

    testWidgets(
        '点击编辑持卡人 -> 校验通过后拉取 getCardHolderDetail 获取 merchantOrderNo -> 2FA 换票调用 updateCardUsername -> 页面立即更新为新持卡人姓名',
        (tester) async {
      Map<String, dynamic>? capturedHolderDetailReq;
      Map<String, dynamic>? capturedUpdateUsernameReq;

      final repo = MSXXCardRepository(
        getHandler: ({
          required String path,
          Map<String, dynamic>? queryParameters,
        }) async {
          if (path == MSXXCard2FaService.getFaCheckItemPath) {
            return <String, dynamic>{
              'faCheckId': 'fa_check_holder_001',
              'faType': 2,
              'faLastEnable': false,
              'faItems': <Map<String, dynamic>>[
                <String, dynamic>{
                  'validateItemType': 2,
                  'priority': 1,
                  'msgType': 'USER_2011',
                },
              ],
            };
          }
          if (path == MSXXCard2FaService.checkSendCodePath) {
            return true;
          }
          if (path == MSXXCard2FaService.getFaResultV2Path) {
            return <String, dynamic>{
              'faResultId': 'fa_res_holder_mock_00000000000001',
            };
          }
          return null;
        },
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/info') {
            return <String, dynamic>{
              'card_no': 'CARD_EDIT_001',
              'cardNumber': '400011******8471',
              'organizationCode': 'VISA',
              'status': 'normal',
              'holderId': 1024,
              'firstName': 'San',
              'lastName': 'Zhang',
              'wsbUserInfo': <String, dynamic>{
                'email': 'zhangsan@msx.com',
                'amount': '500.00',
              },
            };
          }
          if (path == '/api/xcard/card/holder/detail') {
            capturedHolderDetailReq =
                data != null ? Map<String, dynamic>.from(data) : null;
            return <String, dynamic>{
              'holderId': 1024,
              'merchantOrderNo': 'M_ORDER_20261105_001',
            };
          }
          if (path == '/api/xcard/card/update/username') {
            capturedUpdateUsernameReq =
                data != null ? Map<String, dynamic>.from(data) : null;
            return <String, dynamic>{
              'code': 0,
              'msg': 'success',
            };
          }
          return <String, dynamic>{
            'list': <dynamic>[],
            'count': 0,
          };
        },
      );
      Get.put(MSXXcardController(repository: repo));
      Get.put(MSXXCardTransactionRecordsController(repository: repo));

      await tester.pumpWidget(
        _buildHostApp(
          home: MSXXCardTransactionDetailsPage(
            cardNo: 'CARD_EDIT_001',
            cardNumber: '400011******8471',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('San Zhang'), findsOneWidget);

      // 1. 点击持卡人编辑入口打开「设置持卡人」底部弹窗
      await tester.tap(find.byKey(const Key('xcard_detail_edit_holder_btn')));
      await tester.pumpAndSettle();

      expect(find.text('设置持卡人'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_set_holder_close_btn')),
        findsOneWidget,
      );

      // 2. 先输入中英文混用触发校验拦截
      await tester.enterText(
        find.byKey(const Key('xcard_set_holder_last_name_input')),
        '李',
      );
      await tester.enterText(
        find.byKey(const Key('xcard_set_holder_first_name_input')),
        'Lei',
      );
      await tester.tap(find.byKey(const Key('xcard_set_holder_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('姓氏和名字请使用同一种语言'), findsWidgets);
      expect(capturedHolderDetailReq, isNull);

      // 3. 修正为合法纯中文「李」「雷」并点击完成
      await tester.enterText(
        find.byKey(const Key('xcard_set_holder_first_name_input')),
        '雷',
      );
      await tester.tap(find.byKey(const Key('xcard_set_holder_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // 验证已请求持卡人详情并自动打开谷歌 2FA 验证弹窗
      expect(capturedHolderDetailReq, <String, dynamic>{'holderId': 1024});
      expect(find.text('设置持卡人'), findsNothing);
      expect(find.byKey(const Key('xcard_verify_pinput')), findsOneWidget);

      // 4. 输入 6 位谷歌验证码并确认
      await tester.enterText(
        find.byKey(const Key('xcard_verify_pinput')),
        '123456',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // 5. 验证 updateCardUsername 入参完整且页面持卡人立即更新为无空格中文「李雷」
      expect(capturedUpdateUsernameReq, <String, dynamic>{
        'firstName': '雷',
        'lastName': '李',
        'holderId': 1024,
        'merchantOrderNo': 'M_ORDER_20261105_001',
        'twoFACode': 'fa_res_holder_mock_00000000000001',
      });
      expect(find.text('李雷'), findsOneWidget);
      expect(find.text('San Zhang'), findsNothing);
    });

    testWidgets('当卡片状态为 blocked 且持卡人姓名为空时，显示「设置」与「已锁卡」并拦截 holder/detail 请求',
        (tester) async {
      int holderDetailCallCount = 0;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/info') {
            return <String, dynamic>{
              'card_no': 'CARD_EMPTY_HOLDER',
              'cardNumber': '400011******8471',
              'organizationCode': 'VISA',
              'status': 'blocked',
              'holderId': 2048,
              'firstName': '',
              'lastName': '',
              'wsbUserInfo': <String, dynamic>{
                'email': 'empty@msx.com',
                'amount': '100.00',
              },
            };
          }
          if (path == '/api/xcard/card/holder/detail') {
            holderDetailCallCount++;
          }
          return <String, dynamic>{
            'list': <dynamic>[],
            'count': 0,
          };
        },
      );
      Get.put(MSXXcardController(repository: repo));

      await tester.pumpWidget(
        _buildHostApp(
          home: MSXXCardTransactionDetailsPage(
            cardNo: 'CARD_EMPTY_HOLDER',
            cardNumber: '400011******8471',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 持卡人为空时显示「设置」按钮文案，状态标签显示「已锁卡」
      expect(find.text('设置'), findsOneWidget);
      expect(find.text('已锁卡'), findsOneWidget);

      // 锁卡状态下点击编辑持卡人不弹出设置持卡人弹窗且不发起 holder/detail 请求
      await tester.tap(find.byKey(const Key('xcard_detail_edit_holder_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('设置持卡人'), findsNothing);
      expect(holderDetailCallCount, 0);
    });

    testWidgets(
        '异常分支：submitUpdateHolder 校验缺失参数不发请求，且 MSXXCardSetCardholderSheet 捕获 onConfirm 异常展示错误',
        (tester) async {
      int updateCalls = 0;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/update/username') {
            updateCalls++;
          }
          return <String, dynamic>{'code': 500, 'msg': 'holder_failed'};
        },
      );
      final controller = MSXXCardTransactionDetailsController(repository: repo);

      // 1. holderId 缺失时直接返回失败，不请求 update/username
      final missingHolderRes = await controller.submitUpdateHolder(
        firstName: 'San',
        lastName: 'Zhang',
        twoFACode: 'fa_01',
      );
      expect(missingHolderRes.isSuccess, isFalse);
      expect(updateCalls, 0);

      // 2. holderId 存在但 ensureMerchantOrderNo 获取失败时直接返回失败，不请求 update/username
      controller.cardInfo['holderId'] = 1024;
      final missingOrderRes = await controller.submitUpdateHolder(
        firstName: 'San',
        lastName: 'Zhang',
        twoFACode: 'fa_01',
      );
      expect(missingOrderRes.isSuccess, isFalse);
      expect(updateCalls, 0);

      // 3. MSXXCardSetCardholderSheet 的 onConfirm 抛异常时捕获并展示错误提示，不崩溃且不关闭弹窗
      await tester.pumpWidget(
        _buildHostApp(
          home: Scaffold(
            body: MSXXCardSetCardholderSheet(
              initialFirstName: 'San',
              initialLastName: 'Zhang',
              onConfirm: (_, __) async {
                throw StateError('network timeout');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('xcard_set_holder_confirm_btn')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('xcard_set_holder_error_text')),
        findsOneWidget,
      );
    });

    testWidgets(
        '当 card/v2/info 返回 preTransactionAmount 与 wsbUserInfo.email 时，正确展示 5000USD 与邮箱',
        (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/info') {
            return <String, dynamic>{
              'code': 0,
              'data': <String, dynamic>{
                'organizationCode': 'Visa',
                'cardNumber': '409636******4002',
                'wsbUserInfo': <String, dynamic>{
                  'email': 'msxcard020@yopmail.net',
                  'amount': '98.5',
                },
                'status': 'normal',
                'level': 'level_silver',
                'firstName': 'mn',
                'lastName': 'bn',
                'holderId': 281695,
                'preTransactionAmount': '5000',
              },
              'msg': 'success',
              'success': true,
            };
          }
          return <String, dynamic>{
            'list': <dynamic>[],
            'count': 0,
          };
        },
      );
      Get.put(MSXXcardController(repository: repo));

      await tester.pumpWidget(
        _buildHostApp(
          home: MSXXCardTransactionDetailsPage(
            cardNo: 'CARD_4002',
            cardNumber: '409636******4002',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('mn bn'), findsOneWidget);
      expect(find.text('\$ 98.5'), findsOneWidget);
      expect(find.text('msxcard020@yopmail.net'), findsOneWidget);
      expect(find.text('5000USD'), findsOneWidget);
    });
  });
}
