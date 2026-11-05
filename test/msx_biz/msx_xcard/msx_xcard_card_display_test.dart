import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_transaction_details_page.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'support/msx_xcard_test_support.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('MSXXCardShowCardsWidget - 顶部卡片组件状态标签与 CVV/EXP 样式测试', () {
    testWidgets('浅色模式下已激活与未激活状态标签圆角、边距、配色及 CVV/EXP 默认黑白色字体符合规范',
        (tester) async {
      final fakeRepo = FakeXCardRepository()
        ..customCardList = <dynamic>[
          {
            'id': 1,
            'level': 'level_silver',
            'card_no': 'CARD_NO_1210',
            'cardNumber': '409636******1210',
            'status': 'normal',
            'isValidActivation': 1,
            'amount': '272.00',
          },
          {
            'id': 2,
            'level': 'level_black',
            'card_no': 'CARD_NO_8888',
            'cardNumber': '409636******8888',
            'status': 'un_activated',
            'isValidActivation': 0,
            'amount': '0.00',
          },
        ];
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 浅色模式下校验第一张卡（已激活 + 银卡默认深色文字）
      final badgeFinder0 = find.byKey(const Key('xcard_status_badge_0'));
      expect(badgeFinder0, findsOneWidget);
      final badgeContainer0 = tester.widget<Container>(badgeFinder0);
      expect(
        badgeContainer0.padding,
        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      );
      final decoration0 = badgeContainer0.decoration as BoxDecoration;
      expect(decoration0.borderRadius, BorderRadius.circular(2));
      expect(decoration0.color, const Color(0xFFF0FDF4));

      final statusText0 = tester.widget<Text>(
        find.descendant(of: badgeFinder0, matching: find.text('已激活')),
      );
      expect(statusText0.style?.color, const Color(0xFF22C55E));

      // 校验 CVV 与 EXP 标签颜色与银卡默认文字颜色 Color(0xFF3F3F3F) 一致
      final cvvText0 = tester.widget<Text>(find.text('CVV ').first);
      final expText0 = tester.widget<Text>(find.text('EXP ').first);
      expect(cvvText0.style?.color, const Color(0xFF3F3F3F));
      expect(expText0.style?.color, const Color(0xFF3F3F3F));

      // 左滑切换到第二张卡（浅色模式下 un_activated 红档背景 #FEF2F2 + 文字 #EF4444）
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      final badgeFinder1 = find.byKey(const Key('xcard_status_badge_1'));
      expect(badgeFinder1, findsOneWidget);
      final badgeLight1 = tester.widget<Container>(badgeFinder1);
      expect((badgeLight1.decoration as BoxDecoration).color,
          const Color(0xFFFEF2F2));
      final statusText1 = tester.widget<Text>(
        find.descendant(of: badgeFinder1, matching: find.text('待激活')),
      );
      expect(statusText1.style?.color, const Color(0xFFEF4444));
    });

    testWidgets('深色模式下已激活与未激活状态标签背景色及黑卡 CVV/EXP 白色字体符合规范', (tester) async {
      final fakeRepo = FakeXCardRepository()
        ..customCardList = <dynamic>[
          {
            'id': 1,
            'level': 'level_silver',
            'card_no': 'CARD_NO_1210',
            'cardNumber': '409636******1210',
            'status': 'normal',
            'isValidActivation': 1,
            'amount': '272.00',
          },
          {
            'id': 2,
            'level': 'level_black',
            'card_no': 'CARD_NO_8888',
            'cardNumber': '409636******8888',
            'status': 'un_activated',
            'isValidActivation': 0,
            'amount': '0.00',
          },
        ];
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();

      // 深色模式下第一张卡（已激活深色背景 #022B1B）
      final badgeDark0 = tester
          .widget<Container>(find.byKey(const Key('xcard_status_badge_0')));
      expect((badgeDark0.decoration as BoxDecoration).color,
          const Color(0xFF022B1B));

      // 左滑切换到第二张卡（un_activated 红档深色背景 #381015 + 文字 #EF4444 + 黑卡白色文字）
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      final badgeFinder1 = find.byKey(const Key('xcard_status_badge_1'));
      expect(badgeFinder1, findsOneWidget);
      final badgeDark1 = tester.widget<Container>(badgeFinder1);
      expect((badgeDark1.decoration as BoxDecoration).color,
          const Color(0xFF381015));
      final statusText1 = tester.widget<Text>(
        find.descendant(of: badgeFinder1, matching: find.text('待激活')),
      );
      expect(statusText1.style?.color, const Color(0xFFEF4444));

      // 校验黑卡上的 CVV 与 EXP 标签颜色为 Colors.white
      final cvvText1 = tester.widget<Text>(find.text('CVV ').last);
      final expText1 = tester.widget<Text>(find.text('EXP ').last);
      expect(cvvText1.style?.color, Colors.white);
      expect(expText1.style?.color, Colors.white);
    });
  });

  // 验证资金流水列表在持卡人姓名为纯空格或空串时不发生数组越界异常
  group('MSXXCardTransactionRecordsWidget - 持卡人姓名脱敏边界回归测试', () {
    testWidgets('当持卡人姓名为纯空格、空字符串或正常英文姓名时，安全渲染占位符与脱敏文本而不抛出 RangeError',
        (tester) async {
      final recordsController =
          Get.put(MSXXCardTransactionRecordsController(), tag: '');
      addTearDown(() {
        if (Get.isRegistered<MSXXCardTransactionRecordsController>(tag: '')) {
          Get.delete<MSXXCardTransactionRecordsController>(
              tag: '', force: true);
        }
      });

      recordsController.records.value = [
        {
          'amount': '100 USD',
          'receivedAmount': '100 USD',
          'transactionId': 'TX_SPACE',
          'cardNumber': '409636******1210',
          'type': 2,
          'fee': '0 USD',
          'totalAmount': '100 USD',
          'transactionTime': '2026-10-28 18:00:00',
          'status': 2,
          'cardholderName': '   ',
        },
        {
          'amount': '200 USD',
          'receivedAmount': '200 USD',
          'transactionId': 'TX_NORMAL',
          'cardNumber': '409636******1210',
          'type': 2,
          'fee': '0 USD',
          'totalAmount': '200 USD',
          'transactionTime': '2026-10-28 18:01:00',
          'status': 2,
          'cardholderName': 'John Doe',
        },
      ];

      await tester.pumpWidget(
        buildXCardTestApp(
          const Scaffold(
            body: MSXXCardTransactionRecordsWidget(cardNo: ''),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('* Doe'), findsOneWidget);
      expect(find.text('-'), findsWidgets);
    });
  });

  // 验证交易详情页（NestedScrollView headerSliverBuilder）与首页卡片轮播在 2FA 验证通过后同步展示卡号、有效期、CVV 明文并支持关闭恢复掩码
  group(
      'MSXXCardTransactionDetailsPage & MSXXCardShowCardsWidget - 敏感信息明文查看与隐藏回归测试',
      () {
    testWidgets(
        '交易详情页点击眼睛输入谷歌验证码后，经 MSXDioWrapper 解包 /card/privacy 响应，卡号、有效期与 CVV 实时明文显示并支持再次点击隐藏',
        (tester) async {
      Map<String, dynamic>? capturedPrivacyReq;
      final mockDio = dio.Dio()
        ..interceptors.add(
          dio.InterceptorsWrapper(
            onRequest: (options, handler) {
              final path = options.uri.path;
              if (path == '/api/v1/xcard/card/v2/info') {
                handler.resolve(
                  dio.Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: <String, dynamic>{
                      'code': 0,
                      'data': <String, dynamic>{
                        'card_no': 'CARD_TEST_0001',
                        'cardNumber': '400011******8471',
                        'organizationCode': 'VISA',
                        'status': 'normal',
                        'firstName': 'Zhang',
                        'lastName': 'San',
                        'available_balance': '128.50',
                      },
                      'msg': 'success',
                    },
                  ),
                );
                return;
              }
              if (path == '/api/v1/xcard/card/privacy') {
                if (options.data is Map) {
                  capturedPrivacyReq =
                      Map<String, dynamic>.from(options.data as Map);
                }
                handler.resolve(
                  dio.Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: <String, dynamic>{
                      'code': 0,
                      'data': <String, dynamic>{
                        'cardNumber': '4000111122228471',
                        'cvv': '123',
                        'expireDate': '03/2031',
                        'firstName': '',
                        'lastName': '',
                      },
                      'msg': 'success',
                      'success': true,
                    },
                  ),
                );
                return;
              }
              // 授权流水与交易记录分页接口返回空列表
              handler.resolve(
                dio.Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: <String, dynamic>{
                    'code': 0,
                    'data': <String, dynamic>{
                      'list': <dynamic>[],
                      'count': 0,
                    },
                    'msg': 'success',
                  },
                ),
              );
            },
          ),
        );
      addTearDown(mockDio.close);

      final testRequest =
          MSXRequest.forTesting(mockDio, host: 'test.msxzcun.click');
      final repo = MSXXCardRepository(
        request: testRequest,
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          if (path == MSXXCard2FaService.getFaCheckItemPath) {
            return <String, dynamic>{
              'faCheckId': 'fa_check_mock_000000000000000099',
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
              'faResultId': 'fa_res_mock_00000000000000000099',
            };
          }
          return null;
        },
      );
      // 注册全局 MSXXcardController 使详情页子 Tab 控制器共享无网络测试仓库
      Get.put(MSXXcardController(repository: repo));

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardTransactionDetailsPage(
            cardNo: 'CARD_TEST_0001',
            cardNumber: '400011******8471',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 初始状态：卡号、有效期与 CVV 均为掩码显示
      expect(find.text('400011 ****** 8471'), findsOneWidget);
      expect(find.text('**/**'), findsOneWidget);
      expect(find.text('***'), findsOneWidget);
      expect(find.text('Zhang San'), findsOneWidget);

      // 2. 点击 CVV 旁边的眼睛图标唤起谷歌验证码弹窗
      await tester.tap(find.byKey(const Key('xcard_detail_cvv_eye_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('查看敏感信息'), findsOneWidget);
      await tester.enterText(
          find.byKey(const Key('xcard_verify_pinput')), '654321');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // 3. 验证请求入参正确且弹窗关闭后，详情页立即重绘显示明文卡号、有效期与 CVV，持卡人不被空串覆盖
      expect(capturedPrivacyReq, <String, dynamic>{
        'cardNo': 'CARD_TEST_0001',
        'cardNumber': '400011******8471',
        'twoFACode': 'fa_res_mock_00000000000000000099',
      });
      expect(find.text('查看敏感信息'), findsNothing);
      expect(find.text('4000 1111 2222 8471'), findsOneWidget);
      expect(find.text('03/2031'), findsOneWidget);
      expect(find.text('123'), findsOneWidget);
      expect(find.text('400011 ****** 8471'), findsNothing);
      expect(find.text('**/**'), findsNothing);
      expect(find.text('***'), findsNothing);
      expect(find.text('Zhang San'), findsOneWidget);

      // 4. 再次点击眼睛图标应立即恢复卡号、有效期与 CVV 的掩码展示
      await tester.tap(find.byKey(const Key('xcard_detail_cvv_eye_btn')));
      await tester.pumpAndSettle();

      expect(find.text('400011 ****** 8471'), findsOneWidget);
      expect(find.text('**/**'), findsOneWidget);
      expect(find.text('***'), findsOneWidget);
      expect(find.text('4000 1111 2222 8471'), findsNothing);
      expect(find.text('03/2031'), findsNothing);
      expect(find.text('123'), findsNothing);
    });

    testWidgets('首页卡片轮播点击眼睛验证通过后，卡号、EXP 与 CVV 三项同步明文显示并支持点击恢复掩码',
        (tester) async {
      final repo = MSXXCardRepository(
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          if (path == MSXXCard2FaService.getFaCheckItemPath) {
            return <String, dynamic>{
              'faCheckId': 'fa_check_mock_000000000000000100',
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
              'faResultId': 'fa_res_mock_00000000000000000100',
            };
          }
          return null;
        },
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/list') {
            return <String, dynamic>{
              'list': <dynamic>[
                <String, dynamic>{
                  'id': 1,
                  'level': 'level_silver',
                  'card_no': 'CARD_NO_1210',
                  'cardNumber': '400011******1210',
                  'status': 'normal',
                  'isValidActivation': 1,
                  'amount': '272.00',
                },
              ],
            };
          }
          if (path == '/api/xcard/card/privacy') {
            return <String, dynamic>{
              'cardNumber': '4000111122221210',
              'cvv': '456',
              'expireDate': '08/2030',
            };
          }
          return null;
        },
      );

      final ctrl = Get.put(MSXXcardController(repository: repo));

      await tester.pumpWidget(
        buildXCardTestApp(MSXXCardShowCardsWidget(controller: ctrl)),
      );
      await tester.pumpAndSettle();

      // 初始掩码展示
      expect(find.text('400011 ****** 1210'), findsOneWidget);
      expect(find.text('***'), findsOneWidget);
      expect(find.text('**/**'), findsOneWidget);

      // 点击眼睛输入谷歌验证码确认
      await tester.tap(find.byKey(const Key('xcard_show_card_eye_btn_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(
          find.byKey(const Key('xcard_verify_pinput')), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // 卡号、CVV、EXP 三项同步切换为明文
      expect(find.text('4000 1111 2222 1210'), findsOneWidget);
      expect(find.text('456'), findsOneWidget);
      expect(find.text('08/2030'), findsOneWidget);

      // 再次点击眼睛恢复掩码
      await tester.tap(find.byKey(const Key('xcard_show_card_eye_btn_0')));
      await tester.pumpAndSettle();

      expect(find.text('400011 ****** 1210'), findsOneWidget);
      expect(find.text('***'), findsOneWidget);
      expect(find.text('**/**'), findsOneWidget);
    });
  });

  group('MSXXCardShowCardsWidget - 顶部卡组件全状态、菜单与敏感信息弹窗五语国际化回归测试', () {
    // 校验顶部卡组件在简中、繁中、英、日、韩五种语言下：
    // 1. pending / processing / wait_process / 未知状态统一映射为「绑定中 / Binding」多语言词条，不再出现硬编码 Processing；
    // 2. normal（含 isValidActivation == 1 与 null）和 blocked 全量对齐 Web 五语词条；
    // 3. 冻结、解冻、注销、开卡失败、激活中、未激活等全部状态在五种语言下均返回对应本地化文案。
    testWidgets('五种语言下全部卡片状态徽章均正确本地化，无硬编码 Processing 残留', (tester) async {
      const locales = <Locale>[
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
        Locale('en'),
        Locale('ja'),
        Locale('ko'),
      ];

      const expectedByLocale = <String, Map<String, String>>{
        'zh_CN': {
          'pending': '绑定中',
          'processing': '绑定中',
          'wait_process': '绑定中',
          'unknown_status': '绑定中',
          'normal_valid': '已激活',
          'normal_plain': '已激活',
          'normal_zero': '已激活',
          'blocked': '渠道冻结',
          'un_activated': '待激活',
          'freeze': '已冻结',
          'freezing': '冻结中',
          'unfreezing': '解冻中',
          'canceling': '注销中',
          'cancel': '已注销',
          'fail': '开卡失败',
          'activated_pending': '激活中',
        },
        'zh_TW': {
          'pending': '綁定中',
          'processing': '綁定中',
          'wait_process': '綁定中',
          'unknown_status': '綁定中',
          'normal_valid': '已啟用',
          'normal_plain': '已啟用',
          'normal_zero': '已啟用',
          'blocked': '渠道凍結',
          'un_activated': '待激活',
          'freeze': '已凍結',
          'freezing': '凍結中',
          'unfreezing': '解凍中',
          'canceling': '註銷中',
          'cancel': '已註銷',
          'fail': '開卡失敗',
          'activated_pending': '激活中',
        },
        'en': {
          'pending': 'Binding',
          'processing': 'Binding',
          'wait_process': 'Binding',
          'unknown_status': 'Binding',
          'normal_valid': 'Activated',
          'normal_plain': 'Activated',
          'normal_zero': 'Activated',
          'blocked': 'blocked',
          'un_activated': 'To Be Activated',
          'freeze': 'Frozen',
          'freezing': 'Freezing',
          'unfreezing': 'Unfreezing',
          'canceling': 'Cancelling',
          'cancel': 'Cancelled',
          'fail': 'Card Opening Failed',
          'activated_pending': 'Activating',
        },
        'ja': {
          'pending': 'バインド中',
          'processing': 'バインド中',
          'wait_process': 'バインド中',
          'unknown_status': 'バインド中',
          'normal_valid': '有効化済み',
          'normal_plain': '有効化済み',
          'normal_zero': '有効化済み',
          'blocked': 'チャネル凍結',
          'un_activated': '有効化待ち',
          'freeze': '凍結済み',
          'freezing': '凍結中',
          'unfreezing': '解凍中',
          'canceling': '解約中',
          'cancel': '解約済み',
          'fail': 'カード発行失敗',
          'activated_pending': '有効化中',
        },
        'ko': {
          'pending': '연결 중',
          'processing': '연결 중',
          'wait_process': '연결 중',
          'unknown_status': '연결 중',
          'normal_valid': '활성화됨',
          'normal_plain': '활성화됨',
          'normal_zero': '활성화됨',
          'blocked': '채널 동결',
          'un_activated': '활성화 대기',
          'freeze': '동결됨',
          'freezing': '동결 중',
          'unfreezing': '해제 중',
          'canceling': '해지 중',
          'cancel': '해지됨',
          'fail': '카드 발급 실패',
          'activated_pending': '활성화 중',
        },
      };

      const statusCases = <Map<String, dynamic>>[
        {'caseKey': 'pending', 'status': 'pending', 'isValidActivation': null},
        {
          'caseKey': 'processing',
          'status': 'processing',
          'isValidActivation': null,
        },
        {
          'caseKey': 'wait_process',
          'status': 'wait_process',
          'isValidActivation': null,
        },
        {
          'caseKey': 'unknown_status',
          'status': 'unexpected_future_state',
          'isValidActivation': null,
        },
        {
          'caseKey': 'normal_valid',
          'status': 'normal',
          'isValidActivation': 1,
        },
        {
          'caseKey': 'normal_plain',
          'status': 'normal',
          'isValidActivation': null,
        },
        {
          'caseKey': 'normal_zero',
          'status': 'normal',
          'isValidActivation': 0,
        },
        {'caseKey': 'blocked', 'status': 'blocked', 'isValidActivation': null},
        {
          'caseKey': 'un_activated',
          'status': 'un_activated',
          'isValidActivation': 0,
        },
        {'caseKey': 'freeze', 'status': 'freeze', 'isValidActivation': null},
        {
          'caseKey': 'freezing',
          'status': 'freezing',
          'isValidActivation': null,
        },
        {
          'caseKey': 'unfreezing',
          'status': 'unfreezing',
          'isValidActivation': null,
        },
        {
          'caseKey': 'canceling',
          'status': 'canceling',
          'isValidActivation': null,
        },
        {'caseKey': 'cancel', 'status': 'cancel', 'isValidActivation': null},
        {'caseKey': 'fail', 'status': 'fail', 'isValidActivation': null},
        {
          'caseKey': 'activated_pending',
          'status': 'activated_pending',
          'isValidActivation': null,
        },
      ];

      final fakeRepo = FakeXCardRepository()..customCardList = <dynamic>[];
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));
      // 先完成控制器 onInit 的异步首轮拉取，避免微任务后续回写空列表覆盖测试构造的卡片状态
      await tester.pumpAndSettle();

      for (final locale in locales) {
        final localeKey = locale.countryCode != null
            ? '${locale.languageCode}_${locale.countryCode}'
            : locale.languageCode;
        final expectedMap = expectedByLocale[localeKey]!;

        for (final item in statusCases) {
          ctrl.cardList.assignAll([
            <String, dynamic>{
              'id': 1,
              'level': 'level_silver',
              'card_no': 'CARD_NO_I18N',
              'cardNumber': '409636******1210',
              'status': item['status'],
              'isValidActivation': item['isValidActivation'],
              'amount': '100.00',
            },
          ]);

          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
            ),
          );
          await tester.pumpAndSettle();

          final badgeFinder = find.byKey(const Key('xcard_status_badge_0'));
          expect(badgeFinder, findsOneWidget);
          expect(find.text('Processing'), findsNothing);
          final expectedText = expectedMap[item['caseKey'] as String]!;
          final textFinder = find.descendant(
            of: badgeFinder,
            matching: find.text(expectedText),
          );
          expect(
            textFinder,
            findsOneWidget,
            reason:
                'Locale=$localeKey case=${item['caseKey']} expected "$expectedText"',
          );

          // 校验浅色模式下四档状态配色（绿 / 红 / 灰 / 橙）与 Web 状态分类完全一致
          final statusStr = item['status'] as String;
          const redSet = {'un_activated', 'freeze', 'blocked', 'fail'};
          final Color expectedLightBg = statusStr == 'normal'
              ? const Color(0xFFF0FDF4)
              : redSet.contains(statusStr)
                  ? const Color(0xFFFEF2F2)
                  : statusStr == 'cancel'
                      ? const Color(0xFFF2F4F6)
                      : const Color(0xFFFFFAEB);
          final Color expectedTextColor = statusStr == 'normal'
              ? const Color(0xFF22C55E)
              : redSet.contains(statusStr)
                  ? const Color(0xFFEF4444)
                  : statusStr == 'cancel'
                      ? const Color(0xFF87909F)
                      : const Color(0xFFFDB022);

          final badgeContainer = tester.widget<Container>(badgeFinder);
          expect(
            (badgeContainer.decoration as BoxDecoration).color,
            expectedLightBg,
            reason: 'Light bg mismatch for status=$statusStr',
          );
          final statusTextWidget = tester.widget<Text>(textFinder);
          expect(
            statusTextWidget.style?.color,
            expectedTextColor,
            reason: 'Text color mismatch for status=$statusStr',
          );
        }
      }

      // 补充校验深色模式下四档状态（normal 绿 / freeze 红 / cancel 灰 / pending 橙）的背景色与文字色
      const darkColorCases = <Map<String, dynamic>>[
        {
          'status': 'normal',
          'text': '已激活',
          'bg': Color(0xFF022B1B),
          'fg': Color(0xFF22C55E),
        },
        {
          'status': 'freeze',
          'text': '已冻结',
          'bg': Color(0xFF381015),
          'fg': Color(0xFFEF4444),
        },
        {
          'status': 'blocked',
          'text': '渠道冻结',
          'bg': Color(0xFF381015),
          'fg': Color(0xFFEF4444),
        },
        {
          'status': 'fail',
          'text': '开卡失败',
          'bg': Color(0xFF381015),
          'fg': Color(0xFFEF4444),
        },
        {
          'status': 'cancel',
          'text': '已注销',
          'bg': Color(0xFF33373D),
          'fg': Color(0xFF87909F),
        },
        {
          'status': 'pending',
          'text': '绑定中',
          'bg': Color(0xFF361B06),
          'fg': Color(0xFFFDB022),
        },
      ];

      for (final darkCase in darkColorCases) {
        ctrl.cardList.assignAll([
          <String, dynamic>{
            'id': 1,
            'level': 'level_silver',
            'card_no': 'CARD_NO_DARK',
            'cardNumber': '409636******1210',
            'status': darkCase['status'],
            'isValidActivation': null,
            'amount': '100.00',
          },
        ]);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
          ),
        );
        await tester.pumpAndSettle();

        final badgeFinder = find.byKey(const Key('xcard_status_badge_0'));
        final badgeContainer = tester.widget<Container>(badgeFinder);
        expect(
          (badgeContainer.decoration as BoxDecoration).color,
          darkCase['bg'] as Color,
          reason: 'Dark bg mismatch for status=${darkCase['status']}',
        );
        final textWidget = tester.widget<Text>(
          find.descendant(
            of: badgeFinder,
            matching: find.text(darkCase['text'] as String),
          ),
        );
        expect(
          textWidget.style?.color,
          darkCase['fg'] as Color,
          reason: 'Dark fg mismatch for status=${darkCase['status']}',
        );
      }
    });

    // 校验顶部卡组件右上角更多操作菜单与底部眼睛图标触发的 2FA 弹窗在非中文环境下已消除全部硬编码中文，
    // 同时校验补齐的 38 个 xcard_* ARB 关键词条及未激活横幅词条在繁中、日文、韩文下均正常加载。
    testWidgets('英文与日文下顶部卡更多菜单、查看敏感信息弹窗及补齐的 xcard_* ARB 词条均正确本地化',
        (tester) async {
      final fakeRepo = FakeXCardRepository()
        ..customCardList = <dynamic>[
          <String, dynamic>{
            'id': 1,
            'level': 'level_gold',
            'card_no': 'CARD_NO_MENU',
            'cardNumber': '409636******5678',
            'status': 'normal',
            'isValidActivation': 1,
            'amount': '500.00',
          },
        ];
      final ctrl = Get.put(MSXXcardController(repository: fakeRepo));

      // 1. 英文环境下校验更多菜单四项文案与查看敏感信息弹窗
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      expect(find.text('Balance Recharge'), findsOneWidget);
      expect(find.text('Freeze'), findsOneWidget);
      expect(find.text('Transaction Details'), findsOneWidget);
      expect(find.text('Payment Settings'), findsOneWidget);
      expect(find.text('余额充值'), findsNothing);

      // 点击空白区域关闭菜单后打开敏感信息 2FA 弹窗
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('xcard_show_card_eye_btn_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('View Sensitive Information'), findsOneWidget);
      expect(
        find.text(
            'Please enter Google verification code to view card number and CVV.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('xcard_verify_close_btn')));
      await tester.pumpAndSettle();

      // 2. 日文环境下校验更多菜单四项文案（含支付设置不再回退英文）与敏感信息弹窗
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: MSXXCardShowCardsWidget(controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      expect(find.text('残高チャージ'), findsOneWidget);
      expect(find.text('凍結'), findsOneWidget);
      expect(find.text('取引詳細'), findsOneWidget);
      expect(find.text('支払い設定'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('xcard_show_card_eye_btn_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('機密情報の確認'), findsOneWidget);
      expect(
        find.text('カード番号とCVVを確認するにはGoogle認証コードを入力してください。'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('xcard_verify_close_btn')));
      await tester.pumpAndSettle();

      // 3. 逐语种加载并立即断言（Lt 基于全局 Intl.defaultLocale 单例，需按语种顺序逐个校验）
      final tw = await Lt.delegate.load(const Locale('zh', 'TW'));
      expect(tw.xcard_account_balance, '資金帳戶餘額');
      expect(tw.xcard_auth_transactions, '卡授權交易');
      expect(tw.xcard_transaction_records, '卡交易記錄');
      expect(tw.xcard_transfer, '全球速匯');

      final ja = await Lt.delegate.load(const Locale('ja'));
      expect(ja.xcard_account_balance, '資金口座残高');
      expect(ja.xcard_auth_transactions, 'カード認証取引');
      expect(ja.xcard_transaction_records, 'カード取引記録');
      expect(ja.xcard_card_not_activated, 'このカードは有効化されていません');
      expect(ja.xcard_activate_now, '有効化');

      final ko = await Lt.delegate.load(const Locale('ko'));
      expect(ko.xcard_account_balance, '자금 계좌 잔액');
      expect(ko.xcard_auth_transactions, '카드 인증 거래');
      expect(ko.xcard_transaction_records, '카드 거래 기록');
      expect(ko.xcard_card_not_activated, '이 카드는 활성화되지 않았습니다');
      expect(ko.xcard_activate_now, '지금 활성화');
    });
  });
}
