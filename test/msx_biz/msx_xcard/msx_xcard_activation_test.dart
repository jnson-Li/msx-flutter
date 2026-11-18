import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_activation_bottom_sheet.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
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

  testWidgets('认证拒绝后不打开三步激活弹窗', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(buildXCardTestApp(Builder(builder: (value) {
      context = value;
      return const SizedBox();
    })));
    await tester.pumpAndSettle();
    var success = false;
    await showXCardActivationBottomSheet(context,
        cardNumber: 'fixture', cardNo: 'fixture',
        onSuccess: () => success = true,
        kycBenefitCheck: (_) async => false);
    await tester.pumpAndSettle();
    expect(find.byType(MSXXCardActivationBottomSheet), findsNothing);
    expect(success, isFalse);
  });

  group('MSXXCardActivationBottomSheet - 实体卡激活三步弹窗测试', () {
    testWidgets('三步流程：输入卡号 -> 设置 PIN -> 邮箱验证，文案、按钮状态与提交参数对齐设计稿',
        (tester) async {
      final fakeRepo = FakeXCardRepository();
      bool activationSuccessCalled = false;

      await tester.pumpWidget(
        buildXCardTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_activation_btn'),
              onPressed: () {
                showXCardActivationBottomSheet(
                  context,
                  kycBenefitCheck: (_) async => true,
                  cardNumber: '493724******0056',
                  cardNo: 'CARD_NO_0056',
                  repository: fakeRepo,
                  onSuccess: () {
                    activationSuccessCalled = true;
                  },
                );
              },
              child: const Text('打开激活弹窗'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_activation_btn')));
      await tester.pumpAndSettle();

      // 1. 验证第一步（输入卡号）：对齐 Web `ActivationPop.jsx`，自动回填掩码卡号且禁用手动输入，可直接点击“下一步”
      expect(find.text('立即激活'), findsOneWidget);
      expect(
          find.byKey(const Key('xcard_activation_close_btn')), findsOneWidget);
      expect(find.text('输入卡号'), findsOneWidget);
      expect(find.text('设置 PIN'), findsOneWidget);
      expect(find.text('邮箱验证'), findsOneWidget);
      expect(find.text('请确认实体卡背面信息，并输入卡号以激活卡片。'), findsOneWidget);
      expect(find.text('卡号'), findsOneWidget);
      expect(find.text('请输入卡号'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      final cardField =
          find.byKey(const Key('xcard_activation_card_number_field'));
      final cardTextField = tester.widget<TextField>(cardField);
      expect(cardTextField.controller?.text, '493724******0056');
      expect(cardTextField.enabled, isFalse);
      expect(cardTextField.readOnly, isTrue);

      // 无需手动输入卡号，直接点击“下一步”即可进入第二步（设置 PIN）
      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 2. 验证第二步（设置 PIN）：说明文案、6 位明文输入框、ATM 四位数提示及“上一步”/“下一步”按钮
      expect(find.text('这是您的银行卡 PIN 码，请记住。'), findsOneWidget);
      expect(find.text('如果 ATM 仅支持四位数，请输入前四位。'), findsOneWidget);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);

      // 输入合法 6 位 PIN 码（852963）并点击“下一步”
      await tester.enterText(
          find.byKey(const Key('xcard_activation_pin_pinput')), '852963');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 3. 验证第三步（邮箱验证）：邮件激活链接提示、“请输入8位激活码”标签、“请输入激活码”占位及“上一步”/“完成”按钮
      expect(find.text('请通过邮件中的激活链接进行确认'), findsOneWidget);
      expect(find.text('请输入8位激活码'), findsOneWidget);
      expect(find.text('请输入激活码'), findsOneWidget);
      expect(find.text('上一步'), findsOneWidget);
      expect(find.text('完成'), findsOneWidget);

      // 输入 8 位小写激活码自动转为大写，点击“完成”触发 cardActive 提交
      await tester.enterText(
          find.byKey(const Key('xcard_activation_code_field')), 'ab12cd34');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final codeTextField = tester.widget<TextField>(
          find.byKey(const Key('xcard_activation_code_field')));
      expect(codeTextField.controller?.text, 'AB12CD34');

      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(fakeRepo.lastCardActiveParams, {
        'cardNo': 'CARD_NO_0056',
        'pin': '852963',
        'activeCode': 'AB12CD34',
      });
      expect(activationSuccessCalled, isTrue);
    });

    test('submitCardActivation 兼容 MSXDioWrapper 解包返回 null、布尔值与内层 Map，并正确映射业务异常',
        () async {
      final capturedPaths = <String>[];
      final mockDio = dio.Dio()
        ..interceptors.add(
          dio.InterceptorsWrapper(
            onRequest: (options, handler) {
              capturedPaths.add(options.uri.path);
              // 模拟后端 /api/v1/xcard/card/active 激活成功返回 {"code": 0, "msg": "success", "data": null}
              handler.resolve(
                dio.Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: <String, dynamic>{
                    'code': 0,
                    'msg': 'success',
                    'data': null,
                  },
                ),
              );
            },
          ),
        );
      addTearDown(mockDio.close);

      final realWrapperRepo = MSXXCardRepository(
        request: MSXRequest.forTesting(mockDio, host: 'qa.msxzcun.click'),
      );
      final nullDataRes = await realWrapperRepo.submitCardActivation(
        cardNo: 'CARD_NO_0056',
        pin: '852963',
        activeCode: 'TESTCD01',
      );
      expect(nullDataRes.isSuccess, isTrue);
      expect(capturedPaths, <String>['/api/v1/xcard/card/active']);

      // 解包层返回布尔值或无 code 的内层数据对象时同样归一化为成功
      final boolPayloadRepo = MSXXCardRepository(
        postHandler:
            ({required String path, Map<String, dynamic>? data}) async => true,
      );
      final boolRes = await boolPayloadRepo.submitCardActivation(
        cardNo: 'CARD_NO_0056',
        pin: '852963',
        activeCode: 'TESTCD01',
      );
      expect(boolRes.isSuccess, isTrue);
      expect(boolRes.data, isTrue);

      // 服务端抛出 jc3 业务错误时应判定为失败并提取脱敏业务提示
      final bizErrRepo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          throw MSXJCBizError.jc3(
            requestOptions: dio.RequestOptions(path: path),
            code: '1009',
            ma: const <dynamic>[],
            reason: '激活码错误或已失效',
          );
        },
      );
      final failRes = await bizErrRepo.submitCardActivation(
        cardNo: 'CARD_NO_0056',
        pin: '852963',
        activeCode: 'WRONGCOD',
      );
      expect(failRes.isSuccess, isFalse);
      expect(failRes.errorCode, '1009');
      expect(failRes.errorMessage, '激活码错误或已失效');
    });

    testWidgets(
        '回归：激活失败时保留弹窗可重试；当后端返回 {"code": 0, "data": null} 被解包为 null 时应判定激活成功、触发刷新并关闭弹窗',
        (tester) async {
      bool shouldFailFirst = true;
      Map<String, dynamic>? submittedPayload;
      String? requestedPath;

      // 使用无网络 postHandler 第一轮模拟业务报错、第二轮委托真实 MSXDioWrapper 解包 {"code": 0, "data": null}
      final mockDio = dio.Dio()
        ..interceptors.add(
          dio.InterceptorsWrapper(
            onRequest: (options, handler) {
              requestedPath = options.uri.path;
              if (options.data is Map) {
                submittedPayload =
                    Map<String, dynamic>.from(options.data as Map);
              }
              handler.resolve(
                dio.Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: <String, dynamic>{
                    'code': 0,
                    'msg': 'success',
                    'data': null,
                  },
                ),
              );
            },
          ),
        );
      addTearDown(mockDio.close);

      final testRequest =
          MSXRequest.forTesting(mockDio, host: 'qa.msxzcun.click');
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (shouldFailFirst) {
            throw MSXJCBizError.jc3(
              requestOptions: dio.RequestOptions(path: path),
              code: '1009',
              ma: const <dynamic>[],
              reason: '激活码无效',
            );
          }
          return testRequest.post(path: path, data: data);
        },
      );

      int refreshCount = 0;

      await tester.pumpWidget(
        buildXCardTestApp(
          Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_activation_reg_btn'),
              onPressed: () {
                showXCardActivationBottomSheet(
                  context,
                  kycBenefitCheck: (_) async => true,
                  cardNumber: '493724******0056',
                  cardNo: 'CARD_NO_0056',
                  repository: repo,
                  onSuccess: () {
                    refreshCount++;
                  },
                );
              },
              child: const Text('打开激活弹窗'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_activation_reg_btn')));
      await tester.pumpAndSettle();

      // 第一步已自动填好卡号，直接点击“下一步” -> 第二步输入 PIN（Pinput 含光标闪烁动画，使用固定时长 pump）-> 进入第三步
      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.enterText(
        find.byKey(const Key('xcard_activation_pin_pinput')),
        '852963',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 第一次输入错误激活码提交：不应触发 onSuccess，且弹窗保持停留在第三步允许修正重试
      await tester.enterText(
        find.byKey(const Key('xcard_activation_code_field')),
        'WRONGCOD',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(refreshCount, 0);
      expect(
          find.byKey(const Key('xcard_activation_code_field')), findsOneWidget);

      // 第二次切换为正确激活码提交（经 MSXDioWrapper 解包 {"code": 0, "data": null} 返回 null）：
      // 应判定激活成功、触发 onSuccess 刷新卡片状态并关闭弹窗
      shouldFailFirst = false;
      await tester.enterText(
        find.byKey(const Key('xcard_activation_code_field')),
        'TESTCD02',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(requestedPath, '/api/v1/xcard/card/active');
      expect(submittedPayload, <String, dynamic>{
        'cardNo': 'CARD_NO_0056',
        'pin': '852963',
        'activeCode': 'TESTCD02',
      });
      expect(refreshCount, 1);
      expect(find.text('立即激活'), findsNothing);
    });

    testWidgets(
        '第一步卡号回填边界：完整 16 位数字自动按 4 位空格分组，cardNumber 为空时兼容掩码 cardNo 且始终允许直接下一步',
        (tester) async {
      final fakeRepo = FakeXCardRepository();

      await tester.pumpWidget(
        buildXCardTestApp(
          Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  key: const Key('open_full_digits_btn'),
                  onPressed: () {
                    showXCardActivationBottomSheet(
                      context,
                      kycBenefitCheck: (_) async => true,
                      cardNumber: '4937241234560056',
                      cardNo: 'CARD_NO_0056',
                      repository: fakeRepo,
                      onSuccess: () {},
                    );
                  },
                  child: const Text('打开纯数字卡号'),
                ),
                ElevatedButton(
                  key: const Key('open_fallback_cardno_btn'),
                  onPressed: () {
                    showXCardActivationBottomSheet(
                      context,
                      kycBenefitCheck: (_) async => true,
                      cardNumber: '',
                      cardNo: '493724 **** 0056',
                      repository: fakeRepo,
                      onSuccess: () {},
                    );
                  },
                  child: const Text('打开掩码 cardNo 回退'),
                ),
                ElevatedButton(
                  key: const Key('open_empty_cardnumber_btn'),
                  onPressed: () {
                    showXCardActivationBottomSheet(
                      context,
                      kycBenefitCheck: (_) async => true,
                      cardNumber: '',
                      cardNo: 'CARD_NO_0056',
                      repository: fakeRepo,
                      onSuccess: () {},
                    );
                  },
                  child: const Text('打开空卡号'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 完整 16 位纯数字卡号自动按 4 位空格格式化且只读
      await tester.tap(find.byKey(const Key('open_full_digits_btn')));
      await tester.pumpAndSettle();
      var field = tester.widget<TextField>(
        find.byKey(const Key('xcard_activation_card_number_field')),
      );
      expect(field.controller?.text, '4937 2412 3456 0056');
      expect(field.enabled, isFalse);
      await tester.tap(find.byKey(const Key('xcard_activation_close_btn')));
      await tester.pumpAndSettle();

      // 2. cardNumber 为空且 cardNo 为掩码卡号格式时回退展示 cardNo
      await tester.tap(find.byKey(const Key('open_fallback_cardno_btn')));
      await tester.pumpAndSettle();
      field = tester.widget<TextField>(
        find.byKey(const Key('xcard_activation_card_number_field')),
      );
      expect(field.controller?.text, '493724 **** 0056');
      await tester.tap(find.byKey(const Key('xcard_activation_close_btn')));
      await tester.pumpAndSettle();

      // 3. cardNumber 为空且 cardNo 为内部非数字标识时不回填内部 ID，仍可直接点击“下一步”进入设置 PIN（对齐 Web `canProceed`）
      await tester.tap(find.byKey(const Key('open_empty_cardnumber_btn')));
      await tester.pumpAndSettle();
      field = tester.widget<TextField>(
        find.byKey(const Key('xcard_activation_card_number_field')),
      );
      expect(field.controller?.text, '');
      await tester.tap(find.byKey(const Key('xcard_activation_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('这是您的银行卡 PIN 码，请记住。'), findsOneWidget);
    });
  });
}
