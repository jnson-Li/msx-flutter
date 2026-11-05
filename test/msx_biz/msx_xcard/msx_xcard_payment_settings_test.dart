import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_pay_setting_page.dart';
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

  group('MSXXCardPaySettingPage & MSXXCardPaySettingBottomSheet - 支付设置页面与弹窗测试',
      () {
    testWidgets('支付设置页面加载免密支付额度，并支持修改 Xcard 支付密码三步流程', (tester) async {
      final fakeRepo = FakeXCardRepository();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardPaySettingPage(
            cardNo: 'CARD_NO_1210',
            repository: fakeRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 校验页面加载了 getNoPinLimitInfo 并展示当前免密额度 $150
      expect(fakeRepo.lastGetNoPinLimitInfoParams, {'cardNo': 'CARD_NO_1210'});
      expect(find.text('支付设置'), findsOneWidget);
      expect(find.text('Xcard支付密码'), findsOneWidget);
      expect(find.text('修改'), findsOneWidget);
      expect(find.text('免密支付额度'), findsOneWidget);
      expect(find.text('\$150'), findsOneWidget);

      // 点击“Xcard支付密码”行，打开三步修改 PIN 码弹窗
      await tester.tap(find.byKey(const Key('xcard_pay_setting_pin_row')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 自动触发发送 OTP（codeType: xcard_pin）
      expect(fakeRepo.lastChangeCardPinOtpParams, {
        'cardNo': 'CARD_NO_1210',
        'codeType': 'xcard_pin',
      });
      expect(find.text('修改Xcard支付密码'), findsOneWidget);
      expect(find.text('邮箱验证'), findsOneWidget);
      expect(find.text('输入新Xcard支付密码'), findsOneWidget);
      expect(find.text('再次确认新Xcard支付密码'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('输入新Xcard支付密码')).maxLines,
        2,
      );
      expect(
        tester.widget<Text>(find.text('再次确认新Xcard支付密码')).maxLines,
        2,
      );
      expect(find.text('请输入邮件收到的验证码'), findsOneWidget);

      // 第一步：输入 6 位邮箱验证码并点击“下一步”
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_otp_pinput')), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 第二步：输入简单重复密码（111111）点击“下一步”应提示不允许连续相同数字
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_new_pin_pinput')), '111111');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // 校验仍然停留在第 2 步且显示错误提示
      expect(find.text('修改您的银行卡Xcard支付密码'), findsOneWidget);

      // 输入合规新密码（852963）进入第三步
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_new_pin_pinput')), '852963');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 第三步：输入不一致确认密码（852960）提示“两次Xcard支付密码输入不一致”
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_confirm_pin_pinput')),
          '852960');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('两次Xcard支付密码输入不一致'), findsOneWidget);

      // 输入一致确认密码（852963）并点击“完成”，提交 changeCardPin
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_confirm_pin_pinput')),
          '852963');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(fakeRepo.lastChangeCardPinParams, {
        'cardNo': 'CARD_NO_1210',
        'pin': '852963',
        'emailCode': '123456',
      });
    });

    testWidgets('点击免密支付额度行支持两步修改免密额度流程并实时更新页面额度展示', (tester) async {
      final fakeRepo = FakeXCardRepository();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardPaySettingPage(
            cardNo: 'CARD_NO_1210',
            repository: fakeRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 点击“免密支付额度”行，打开两步设置免密额度弹窗
      await tester.tap(find.byKey(const Key('xcard_pay_setting_limit_row')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(fakeRepo.lastChangeCardPinOtpParams, {
        'cardNo': 'CARD_NO_1210',
        'codeType': 'no_auth_amount',
      });
      expect(find.text('设置免密支付额度'), findsOneWidget);
      expect(find.text('请输入邮件收到的验证码'), findsOneWidget);

      // 第一步：输入 6 位邮箱验证码并点击“下一步”
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_otp_pinput')), '654321');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 第二步：展示额度范围标签（设置免密支付额度：$0 - $2000），输入超范围金额（3000）提示“输入金额超出范围”
      expect(find.text('设置免密支付额度：\$0 - \$2000'), findsOneWidget);
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_limit_field')), '3000');
      await tester.pump();
      expect(find.text('输入金额超出范围'), findsOneWidget);

      // 输入合规金额（500）并点击“完成”，提交 setNoPinLimit 并更新页面展示为 $500
      await tester.enterText(
          find.byKey(const Key('xcard_pay_setting_limit_field')), '500');
      await tester.pump();
      await tester.tap(find.byKey(const Key('xcard_pay_setting_right_btn')));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastSetNoPinLimitParams, {
        'cardNo': 'CARD_NO_1210',
        'noPinPaymentAmount': '500',
        'emailCode': '654321',
      });
      expect(find.text('\$500'), findsOneWidget);
    });
  });

  // 验证 XCard 及相关接口统一使用 App 原本的 baseHost 域名，不再分流至测试域名
  group('MSXRequest - XCard 接口域名回归测试', () {
    test('XCard、内部转账、跟单及支付接口均统一使用 App 原本的 baseHost 域名', () async {
      final requestedUris = <Uri>[];
      final mockDio = dio.Dio()
        ..interceptors.add(
          dio.InterceptorsWrapper(
            onRequest: (options, handler) {
              requestedUris.add(options.uri);
              handler.resolve(
                dio.Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'rc': 0,
                    'result': {'ok': true},
                  },
                ),
              );
            },
          ),
        );

      const appHost = 'test.msxzcun.click';
      final request = MSXRequest.forTesting(mockDio, host: appHost);

      await request.post(path: '/api/xcard/card/v2/list', data: {});
      await request.post(path: '/api/xcard/gt/availableCurrencies', data: {});
      await request.post(path: '/api/int_trf/fundTransfer', data: {});
      await request
          .post(path: '/copy-api/v1/trader/account/fund-transfer', data: {});
      await request.get(path: '/ex/spot/payment/public/channels');

      expect(requestedUris.length, 5);
      for (final uri in requestedUris) {
        expect(uri.host, appHost);
        expect(uri.host.contains('test9529'), isFalse);
      }
      expect(requestedUris[0].path, '/api/v1/xcard/card/v2/list');
      expect(requestedUris[1].path, '/api/v1/xcard/gt/availableCurrencies');
      expect(requestedUris[2].path, '/api/v1/int_trf/fundTransfer');
      expect(
          requestedUris[3].path, '/copy-api/v1/trader/account/fund-transfer');
      expect(requestedUris[4].path, '/ex/spot/payment/public/channels');

      mockDio.close();
    });
  });
}
