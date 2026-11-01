import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_freeze_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

/// 可编程冻卡与仓储契约测试桩：隔离网络层，模拟解包响应、业务错误及列表刷新
class FreezeTestXCardRepository extends MSXXCardRepository {
  String? last2FaVerifiedCode;

  FreezeTestXCardRepository({super.postHandler})
      : super(
          getHandler: ({required String path, Map<String, dynamic>? queryParameters}) async => null,
        );

  @override
  Future<MSXXCard2FaExchangeResult> exchangeGoogle2FaCode(
    String googleCode, {
    String? faBizType,
  }) {
    return MSXXCard2FaService(
      getHandler: ({required String path, Map<String, dynamic>? queryParameters}) async {
        if (path == MSXXCard2FaService.getFaCheckItemPath) {
          return <String, dynamic>{
            'faCheckId': 'fa_check_mock_000000000000000003',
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
          last2FaVerifiedCode = queryParameters?['code']?.toString();
          return true;
        }
        if (path == MSXXCard2FaService.getFaResultV2Path) {
          return <String, dynamic>{
            'faResultId': 'fa_res_test_00000000000000$last2FaVerifiedCode',
          };
        }
        return null;
      },
    ).exchangeGoogleCode(googleCode, faBizType: faBizType);
  }

  Future<dynamic> Function(Map<String, dynamic> data)? onCardFreeze;
  Future<dynamic> Function(Map<String, dynamic> data)? onGetCardListV2;

  Map<String, dynamic>? lastFreezeParams;
  int cardListFetchCount = 0;

  @override
  Future<dynamic> getCardListV2(Map<String, dynamic> data) async {
    cardListFetchCount++;
    if (onGetCardListV2 != null) {
      return onGetCardListV2!(data);
    }
    return <String, dynamic>{
      'list': <dynamic>[
        <String, dynamic>{
          'id': 1,
          'card_no': 'CARD_NO_1210',
          'cardNumber': '409636******1210',
          'status': 'freeze',
          'amount': '272',
        },
      ],
    };
  }

  @override
  Future<dynamic> cardFreeze(Map<String, dynamic> data) async {
    lastFreezeParams = data;
    if (onCardFreeze != null) {
      return onCardFreeze!(data);
    }
    return super.cardFreeze(data);
  }
}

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

  group('MSXXCardRepository - 统一写操作响应与异常脱敏契约测试', () {
    test('postHandler 解包返回 null 时由 _postMutation 归一化为 code == 0，异常结构严格失败',
        () async {
      final capturedPaths = <String>[];
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          capturedPaths.add(path);
          // 模拟 MSXDioWrapper 对 {"code": 0, "data": null} 解包返回 null
          return null;
        },
      );

      final freezeRes = await repo.submitCardFreeze(
        cardNo: 'CARD_1',
        twoFACode: '123456',
      );
      final rechargeRes = await repo.submitRechargeOrder(
        cardNo: 'CARD_1',
        amt: '50',
        twoFACode: '123456',
      );

      expect(freezeRes.isSuccess, isTrue);
      expect(rechargeRes.isSuccess, isTrue);
      expect(capturedPaths, <String>[
        '/api/xcard/card/freeze',
        '/api/xcard/recharge/submit',
      ]);

      // 直接验证 parseActionResponse 对异常返回值的严格拒绝策略
      expect(MSXXCardRepository.parseActionResponse(null).isSuccess, isFalse);
      expect(
        MSXXCardRepository.parseActionResponse(<String, dynamic>{}).isSuccess,
        isFalse,
      );
      expect(
        MSXXCardRepository.parseActionResponse(
          <String, dynamic>{'code': 200, 'msg': 'not zero'},
        ).isSuccess,
        isFalse,
      );
      final bizFail = MSXXCardRepository.parseActionResponse(
        <String, dynamic>{'code': 1005, 'msg': '谷歌验证码错误'},
      );
      expect(bizFail.isSuccess, isFalse);
      expect(bizFail.errorMessage, '谷歌验证码错误');
    });

    test('mapActionException 仅透出 jc3/jc4 业务错误文案，屏蔽通用异常与堆栈原文', () {
      final reqOpts = dio.RequestOptions(path: '/api/xcard/card/freeze');
      final jc3Err = MSXJCBizError.jc3(
        requestOptions: reqOpts,
        code: '1008',
        ma: const <dynamic>[],
        reason: '验证码已过期',
      );
      final otherErr = MSXJCBizError.other(
        requestOptions: reqOpts,
        code: '500',
        reason: 'DioResponse raw payload secret',
      );

      final mappedJc3 = MSXXCardRepository.mapActionException(jc3Err);
      expect(mappedJc3.isSuccess, isFalse);
      expect(mappedJc3.errorMessage, '验证码已过期');

      final mappedOther = MSXXCardRepository.mapActionException(otherErr);
      expect(mappedOther.isSuccess, isFalse);
      expect(mappedOther.errorMessage, isNull);

      final mappedGeneric = MSXXCardRepository.mapActionException(
        Exception('internal token=SECRET_123'),
      );
      expect(mappedGeneric.isSuccess, isFalse);
      expect(mappedGeneric.errorMessage, isNull);
    });
  });

  group('showXCardFreezeDialog - 冻卡二次确认、串行 2FA 刷新与解冻指引测试', () {
    testWidgets('空 cardNo 调用时直接拦截，不弹出确认面板且不发起接口请求', (tester) async {
      final repo = FreezeTestXCardRepository();

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_empty_freeze_btn'),
              onPressed: () => showXCardFreezeDialog(
                context,
                '   ',
                repository: repo,
              ),
              child: const Text('空卡号冻结'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_empty_freeze_btn')));
      await tester.pumpAndSettle();

      expect(find.text('卡片冻结提示'), findsNothing);
      expect(repo.lastFreezeParams, isNull);
    });

    testWidgets('正常态卡片点击“再想想”仅关闭确认弹窗，不唤起谷歌验证且不请求接口', (tester) async {
      final repo = FreezeTestXCardRepository(
        postHandler: (
                {required String path, Map<String, dynamic>? data}) async =>
            <String, dynamic>{'code': 0},
      );

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_freeze_btn'),
              onPressed: () => showXCardFreezeDialog(
                context,
                'CARD_NO_1210',
                repository: repo,
              ),
              child: const Text('冻结'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_freeze_btn')));
      await tester.pumpAndSettle();

      expect(find.text('卡片冻结提示'), findsOneWidget);
      expect(find.text('再想想'), findsOneWidget);
      expect(find.text('继续冻结'), findsOneWidget);

      await tester.tap(find.text('再想想'));
      await tester.pumpAndSettle();

      expect(find.text('卡片冻结提示'), findsNothing);
      expect(find.byType(MSXXCardVerifyDialog), findsNothing);
      expect(repo.lastFreezeParams, isNull);
    });

    testWidgets('正常态卡片点击“继续冻结”串行打开谷歌验证弹窗，提交成功后触发 onSuccess 并刷新全局卡列表',
        (tester) async {
      final repo = FreezeTestXCardRepository(
        postHandler:
            ({required String path, Map<String, dynamic>? data}) async => null,
      );
      final globalCardCtrl = Get.put(MSXXcardController(repository: repo));
      final initialFetchCount = repo.cardListFetchCount;
      bool detailRefreshCalled = false;

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_freeze_btn'),
              onPressed: () => showXCardFreezeDialog(
                context,
                'CARD_NO_1210',
                repository: repo,
                onSuccess: () {
                  detailRefreshCalled = true;
                },
              ),
              child: const Text('冻结'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_freeze_btn')));
      await tester.pumpAndSettle();

      // 点击“继续冻结”，验证已关闭确认弹窗且在外层有效 context 上弹出了谷歌验证弹窗
      await tester.tap(find.text('继续冻结'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(MSXXCardVerifyDialog), findsOneWidget);
      expect(find.text('请输入谷歌验证码以冻结卡片。'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('xcard_verify_pinput')),
        '654321',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(repo.last2FaVerifiedCode, '654321');
      expect(repo.lastFreezeParams, <String, dynamic>{
        'cardNo': 'CARD_NO_1210',
        'twoFACode': 'fa_res_test_00000000000000654321',
      });
      expect(detailRefreshCalled, isTrue);
      expect(repo.cardListFetchCount, greaterThan(initialFetchCount));
      expect(globalCardCtrl.cardList.first['status'], 'freeze');
      expect(find.byType(MSXXCardVerifyDialog), findsNothing);
    });

    testWidgets('冻卡接口返回非 0 业务错误码时保留验证弹窗并展示后端错误文案，不触发成功刷新', (tester) async {
      final repo = FreezeTestXCardRepository()
        ..onCardFreeze = (_) async => <String, dynamic>{
              'code': 1009,
              'msg': '谷歌验证码错误',
            };
      bool onSuccessCalled = false;

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_freeze_btn'),
              onPressed: () => showXCardFreezeDialog(
                context,
                'CARD_NO_1210',
                repository: repo,
                onSuccess: () => onSuccessCalled = true,
              ),
              child: const Text('冻结'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_freeze_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续冻结'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.enterText(
        find.byKey(const Key('xcard_verify_pinput')),
        '111222',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_verify_confirm_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(onSuccessCalled, isFalse);
      expect(find.byType(MSXXCardVerifyDialog), findsOneWidget);
      expect(find.text('谷歌验证码错误'), findsOneWidget);
    });

    testWidgets('已冻结状态（cardStatus: freeze）展示联系在线客服申请解冻说明面板，不调用冻卡接口',
        (tester) async {
      final repo = FreezeTestXCardRepository();

      await tester.pumpWidget(
        _buildHostApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_unfreeze_btn'),
              onPressed: () => showXCardFreezeDialog(
                context,
                'CARD_NO_1210',
                cardStatus: 'freeze',
                repository: repo,
              ),
              child: const Text('联系客服解冻'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_unfreeze_btn')));
      await tester.pumpAndSettle();

      expect(find.text('卡片解冻提示'), findsOneWidget);
      expect(
        find.text('当前卡片已处于冻结状态，暂不支持自助解冻。如需恢复使用，请联系在线客服申请解冻。'),
        findsOneWidget,
      );
      expect(find.text('我知道了'), findsOneWidget);

      await tester.tap(find.text('我知道了'));
      await tester.pumpAndSettle();
      expect(find.text('卡片解冻提示'), findsNothing);
      expect(repo.lastFreezeParams, isNull);
    });
  });
}
