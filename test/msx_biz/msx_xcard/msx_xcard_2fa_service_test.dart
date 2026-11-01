import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_details_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_purpose_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

/// 构建带完整多语言代理的测试宿主应用
Widget _buildHostApp(Widget child) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('MSXFaBizType & MSXXCard2FaService - 统一安全中心 faBizType=21 换票协议测试', () {
    test('MSXFaBizType.xcard 业务类型码固定为 21 且支持 fromString 反解', () {
      expect(MSXFaBizType.xcard.value, '21');
      expect(MSXFaBizType.fromString('21'), MSXFaBizType.xcard);
      expect(MSXFaBizType.xcard.codeType, isNull);
      expect(MSXFaBizType.xcard.isReset, isFalse);
      expect(MSXFaBizType.xcard.isResetFlow, isFalse);
    });

    test(
        '标准三步协议：getFaCheckItem?faBizType=21 -> checkSendCode -> getFaResultV2 换取 32 位凭证',
        () async {
      final callLog = <Map<String, dynamic>>[];

      final service = MSXXCard2FaService(
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          callLog.add(<String, dynamic>{
            'path': path,
            'query': Map<String, dynamic>.from(queryParameters ?? const {}),
          });

          if (path == '/ex/user/user/fa/getFaCheckItem') {
            // 还原真实后端报文结构（兼容 code: 200 信封与解包 data）
            return <String, dynamic>{
              'code': 200,
              'msg': 'Success.',
              'data': <String, dynamic>{
                'faResultId': null,
                'faCheckId': 'fa_check_session_test_0000000001',
                'faLastEnable': false,
                'faType': 2,
                'faItems': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'validateItemType': 2,
                    'priority': 1,
                    'msgType': 'USER_2011',
                    'hasVerification': null,
                  },
                ],
              },
            };
          }
          if (path == '/ex/user/user/fa/checkSendCode') {
            return true;
          }
          if (path == '/ex/user/user/fa/getFaResultV2') {
            return <String, dynamic>{
              'faResultId': 'fa_result_ticket_test_0000000001',
            };
          }
          return null;
        },
      );

      final res = await service.exchangeGoogleCode('654321');

      expect(res.isSuccess, isTrue);
      expect(res.faResultId, 'fa_result_ticket_test_0000000001');
      expect(callLog, <Map<String, dynamic>>[
        <String, dynamic>{
          'path': '/ex/user/user/fa/getFaCheckItem',
          'query': <String, dynamic>{'faBizType': '21'},
        },
        <String, dynamic>{
          'path': '/ex/user/user/fa/checkSendCode',
          'query': <String, dynamic>{
            'faCheckId': 'fa_check_session_test_0000000001',
            'codeType': 'USER_2011',
            'code': '654321',
            'validateItemType': 2,
          },
        },
        <String, dynamic>{
          'path': '/ex/user/user/fa/getFaResultV2',
          'query': <String, dynamic>{
            'faBizType': '21',
            'faCheckId': 'fa_check_session_test_0000000001',
          },
        },
      ]);
    });

    test('checkSendCode 返回 false 或抛出业务异常时阻断 getFaResultV2 调用', () async {
      final calledPaths = <String>[];
      bool throwBizError = false;

      final service = MSXXCard2FaService(
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          calledPaths.add(path);
          if (path == MSXXCard2FaService.getFaCheckItemPath) {
            return <String, dynamic>{
              'faCheckId': 'fa_check_session_test_0000000002',
              'faType': 2,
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
            if (throwBizError) {
              throw MSXJCBizError(
                requestOptions: RequestOptions(
                  path: MSXXCard2FaService.checkSendCodePath,
                ),
                type: MSXJCErrorType.jc3,
                code: '400102',
                message: '谷歌验证码校验失败',
                ma: const <dynamic>[],
                mc: '400102',
              );
            }
            return false;
          }
          return null;
        },
      );

      final invalidRes = await service.exchangeGoogleCode('111111');
      expect(invalidRes.isSuccess, isFalse);
      expect(invalidRes.isCodeInvalid, isTrue);
      expect(
        calledPaths.contains(MSXXCard2FaService.getFaResultV2Path),
        isFalse,
      );

      calledPaths.clear();
      throwBizError = true;
      final errorRes = await service.exchangeGoogleCode('222222');
      expect(errorRes.isSuccess, isFalse);
      expect(errorRes.errorCode, '400102');
      expect(errorRes.errorMessage, '谷歌验证码校验失败');
      expect(
        calledPaths.contains(MSXXCard2FaService.getFaResultV2Path),
        isFalse,
      );
    });

    test('非 6 位数字输入本地直接拦截，getFaCheckItem 未含 GA 项时返回 requiresBindGoogle',
        () async {
      int networkCount = 0;
      final service = MSXXCard2FaService(
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          networkCount++;
          return <String, dynamic>{
            'faCheckId': 'fa_check_session_test_0000000003',
            'faType': 2,
            'faItems': <Map<String, dynamic>>[
              <String, dynamic>{
                'validateItemType': 0,
                'priority': 1,
                'msgType': 'USER_2006',
              },
            ],
          };
        },
      );

      final badFormat = await service.exchangeGoogleCode('12ab56');
      expect(badFormat.isSuccess, isFalse);
      expect(badFormat.isCodeInvalid, isTrue);
      expect(networkCount, 0);

      final unboundRes = await service.exchangeGoogleCode('123456');
      expect(unboundRes.isSuccess, isFalse);
      expect(unboundRes.requiresBindGoogle, isTrue);
      expect(networkCount, 1);
    });

    test('faLastEnable 为 true 且携带有效 faResultId 时直接复用免验凭证', () async {
      final calledPaths = <String>[];
      final service = MSXXCard2FaService(
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          calledPaths.add(path);
          return <String, dynamic>{
            'faLastEnable': true,
            'faResultId': 'fa_result_exempt_test_0000000009',
          };
        },
      );

      final res = await service.exchangeGoogleCode('123456');
      expect(res.isSuccess, isTrue);
      expect(res.faResultId, 'fa_result_exempt_test_0000000009');
      expect(calledPaths, <String>[MSXXCard2FaService.getFaCheckItemPath]);
    });
  });

  group('卡片隐私查询 (card/privacy) 与底部谷歌弹窗联合链路回归测试', () {
    testWidgets(
        'MSXXCardVerifyDialog + verifyCardPrivacy：错误码原地报红不调隐私接口，重试正确码后以 32 位 faResultId 请求 /api/xcard/card/privacy',
        (tester) async {
      Map<String, dynamic>? capturedPrivacyBody;
      int privacyCallCount = 0;

      final repo = MSXXCardRepository(
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          if (path == MSXXCard2FaService.getFaCheckItemPath) {
            expect(queryParameters?['faBizType'], '21');
            return <String, dynamic>{
              'faCheckId': 'fa_check_privacy_000000000000001',
              'faType': 2,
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
            return queryParameters?['code'] == '888666';
          }
          if (path == MSXXCard2FaService.getFaResultV2Path) {
            return <String, dynamic>{
              'faResultId': 'fa_res_privacy_00000000000888666',
            };
          }
          return null;
        },
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/privacy') {
            privacyCallCount++;
            capturedPrivacyBody = data;
            return <String, dynamic>{
              'cardNumber': '4096360000008463',
              'cvv': '918',
              'expireDate': '09/29',
            };
          }
          return null;
        },
      );

      final cardCtrl = MSXXcardController(
        repository: repo,
        isLoggedIn: () => true,
      );

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_privacy_verify_btn'),
              onPressed: () {
                final dialogKey = GlobalKey<MSXXCardVerifyDialogState>();
                showXCardVerifyDialog(
                  context,
                  dialogKey: dialogKey,
                  title: '查看敏感信息',
                  subtitle: '请输入谷歌验证码以查看卡号和CVV。',
                  isGoogleBound: true,
                  repository: cardCtrl.repository,
                  onConfirm: (code) async {
                    final err = await cardCtrl.verifyCardPrivacy(
                      cardNo: 'WD20260921210191453932751257669',
                      cardNumber: '409636******8463',
                      twoFACode: code,
                    );
                    if (err == null) {
                      dialogKey.currentState?.closeDialog();
                    } else {
                      dialogKey.currentState?.showErrorMsg(err);
                    }
                  },
                );
              },
              child: const Text('查看卡号'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_privacy_verify_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MSXXCardVerifyDialog), findsOneWidget);

      // 1. 先输入错误的 6 位验证码：弹窗原地提示错误，且绝不调用 /api/xcard/card/privacy
      await tester.enterText(
        find.byKey(const Key('xcard_verify_pinput')),
        '000111',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(privacyCallCount, 0);
      expect(find.byType(MSXXCardVerifyDialog), findsOneWidget);
      expect(find.text('验证码无效，请检查后重试'), findsOneWidget);

      // 2. 重试输入正确的 6 位验证码：成功换取 32 位 faResultId 并提交至 /api/xcard/card/privacy
      await tester.enterText(
        find.byKey(const Key('xcard_verify_pinput')),
        '888666',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(privacyCallCount, 1);
      expect(capturedPrivacyBody, <String, dynamic>{
        'cardNo': 'WD20260921210191453932751257669',
        'cardNumber': '409636******8463',
        'twoFACode': 'fa_res_privacy_00000000000888666',
      });
      expect(cardCtrl.cardPrivacyInfo.value?['cvv'], '918');
      expect(find.byType(MSXXCardVerifyDialog), findsNothing);
    });

    test('交易记录与交易详情控制器的隐私查询均透传 faResultId 并对异常做脱敏处理', () async {
      final capturedRequests = <Map<String, dynamic>>[];
      bool throwRawException = false;

      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          expect(path, '/api/xcard/card/privacy');
          if (throwRawException) {
            throw StateError('internal_secret_payload_should_not_leak');
          }
          capturedRequests.add(Map<String, dynamic>.from(data ?? const {}));
          return <String, dynamic>{'cvv': '321', 'expireDate': '12/28'};
        },
      );

      final recordsCtrl =
          MSXXCardTransactionRecordsController(repository: repo);
      final detailsCtrl =
          MSXXCardTransactionDetailsController(repository: repo);

      final holderErr = await recordsCtrl.verifyHolderView(
        cardNo: 'CARD_REC_01',
        twoFACode: 'fa_res_holder_000000000000000001',
      );
      expect(holderErr, isNull);
      expect(recordsCtrl.holderVisible.value, isTrue);

      final detailErr = await detailsCtrl.verifyCardPrivacy(
        cardNo: 'CARD_DET_01',
        cardNumber: '409636******1210',
        twoFACode: 'fa_res_detail_000000000000000002',
      );
      expect(detailErr, isNull);
      expect(detailsCtrl.cardPrivacyInfo.value?['cvv'], '321');
      expect(capturedRequests.length, 2);
      expect(
        capturedRequests[0]['twoFACode'],
        'fa_res_holder_000000000000000001',
      );
      expect(
        capturedRequests[1]['twoFACode'],
        'fa_res_detail_000000000000000002',
      );

      // 底层抛出非业务异常时，不向 UI 暴露原始异常文本或潜在敏感负载
      throwRawException = true;
      final sanitizedErr = await detailsCtrl.verifyCardPrivacy(
        cardNo: 'CARD_DET_01',
        twoFACode: 'fa_res_detail_000000000000000003',
      );
      expect(sanitizedErr, isNotNull);
      expect(
        sanitizedErr!.contains('internal_secret_payload_should_not_leak'),
        isFalse,
      );
    });

    testWidgets('服务端预检返回未绑定 GA 时，XCard 与全球速汇底部弹窗均原地切换为绑定身份验证器引导视图',
        (tester) async {
      final unboundXCardRepo = MSXXCardRepository(
        getHandler: (
            {required String path,
            Map<String, dynamic>? queryParameters}) async {
          return <String, dynamic>{
            'faCheckId': 'fa_check_unbound_000000000000001',
            'faType': 2,
            'faItems': const <Map<String, dynamic>>[],
          };
        },
      );
      final unboundGtRepo = MSXGlobalTransferRepository(
        getHandler: ({
          required String path,
          Map<String, dynamic>? queryParameters,
          Map<String, dynamic>? headers,
        }) async {
          return <String, dynamic>{
            'faCheckId': 'fa_check_unbound_000000000000002',
            'faType': 2,
            'faItems': const <Map<String, dynamic>>[],
          };
        },
        postHandler: ({
          required String path,
          Map<String, dynamic>? data,
          Map<String, dynamic>? headers,
        }) async =>
            null,
      );

      String? receivedXCardToken;
      String? receivedGtToken;

      await tester.pumpWidget(
        _buildHostApp(
          Column(
            children: [
              ElevatedButton(
                key: const Key('open_xcard_sheet_btn'),
                onPressed: () {
                  showXCardVerifyDialog(
                    tester
                        .element(find.byKey(const Key('open_xcard_sheet_btn'))),
                    dialogKey: GlobalKey<MSXXCardVerifyDialogState>(),
                    title: '谷歌验证码',
                    subtitle: '请输入谷歌验证码',
                    isGoogleBound: true,
                    repository: unboundXCardRepo,
                    onConfirm: (token) => receivedXCardToken = token,
                  );
                },
                child: const Text('打开XCard弹窗'),
              ),
              ElevatedButton(
                key: const Key('open_gt_sheet_btn'),
                onPressed: () {
                  showGlobalTransferGoogleVerifySheet(
                    tester.element(find.byKey(const Key('open_gt_sheet_btn'))),
                    isGoogleBound: true,
                    repository: unboundGtRepo,
                    onConfirm: (token) => receivedGtToken = token,
                  );
                },
                child: const Text('打开速汇弹窗'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 验证 MSXXCardVerifyDialog 原地切换至绑定引导视图
      await tester.tap(find.byKey(const Key('open_xcard_sheet_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(
        find.byKey(const Key('xcard_verify_pinput')),
        '123456',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(receivedXCardToken, isNull);
      expect(find.text('设置身份验证器App'), findsOneWidget);
      await tester.tap(find.byKey(const Key('xcard_bind_2fa_cancel_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 2. 验证 MSXGlobalTransferGoogleVerifySheet 原地切换至绑定引导视图
      await tester.tap(find.byKey(const Key('open_gt_sheet_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final gtState = tester.state<MSXGlobalTransferGoogleVerifySheetState>(
        find.byType(MSXGlobalTransferGoogleVerifySheet),
      );
      gtState.fillCode('123456');
      await tester.pump();
      await tester.tap(find.byKey(const Key('google_2fa_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(receivedGtToken, isNull);
      expect(find.text('设置身份验证器App'), findsOneWidget);
    });
  });
}
