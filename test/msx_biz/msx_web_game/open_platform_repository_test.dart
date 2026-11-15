import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';

import 'web_game_test_support.dart';

const _transfer = MSXTransferRequest(
  type: 'deposit',
  appId: 'app1',
  openId: 'o1',
  outOrderNo: 'n1',
  amount: '10.50',
  asset: 'USDT',
);

void main() {
  group('应用详情', () {
    test('成功解析并对 appId 做 URL 编码，请求携带设备头', () async {
      final adapter = FakeHttpAdapter([
        FakeResponse.json(200, {
          'appId': 'a/b',
          'name': 'Quant',
          'iconUrl': 'https://i.com/1.png',
          'extraInfo': {'webAuthDomain': 'a.com'},
        }),
      ]);
      final info = await buildFakeRepository(adapter).fetchAppDetail('a/b');
      expect(info.name, 'Quant');
      expect(info.extraInfo?['webAuthDomain'], 'a.com');
      expect(
          adapter.requests.single.url, 'https://api.test/open-api/apps/a%2Fb');
      expect(adapter.requests.single.headers['my-stonks-lang'], 'en');
    });

    test('缺少字段、非 2xx 和网络失败分别抛出对应错误', () async {
      final missing = buildFakeRepository(FakeHttpAdapter([
        FakeResponse.json(200, {'appId': 'a'})
      ]));
      expect(
          missing.fetchAppDetail('a'),
          throwsA(isA<MSXOpenPlatformError>()
              .having((e) => e.statusCode, 'status', 500)));

      final http = buildFakeRepository(FakeHttpAdapter([
        FakeResponse.json(404, {'message': 'app not found'})
      ]));
      expect(
          http.fetchAppDetail('a'),
          throwsA(isA<MSXOpenPlatformError>()
              .having((e) => e.statusCode, 'status', 404)
              .having((e) => e.message, 'message', 'app not found')));

      final noBody =
          buildFakeRepository(FakeHttpAdapter([const FakeResponse(502, '')]));
      expect(
          noBody.fetchAppDetail('a'),
          throwsA(isA<MSXOpenPlatformError>()
              .having((e) => e.message, 'message', 'HTTP 502')));

      final network = buildFakeRepository(FakeHttpAdapter([
        DioException(
            requestOptions: RequestOptions(),
            type: DioExceptionType.connectionTimeout),
      ]));
      expect(
          network.fetchAppDetail('a'),
          throwsA(isA<MSXOpenPlatformError>()
              .having((e) => e.statusCode, 'status', 0)));
    });
  });

  group('授权', () {
    test('换取授权码，请求体包含 session，空 redirectUri 不提交', () async {
      final adapter = FakeHttpAdapter([
        FakeResponse.json(200, {'code': 'c1', 'autoLogin': true}),
      ]);
      final result = await buildFakeRepository(adapter).fetchAuthorizeCode(
          appId: 'app1', session: 's-token', redirectUri: '');
      expect(result.code, 'c1');
      expect(result.autoLogin, isTrue);
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.url, 'https://api.test/open-api/oauth/authorize');
      expect(request.body, {'appId': 'app1', 'session': 's-token'});
    });

    test('响应缺少 code 时抛错', () async {
      final repo =
          buildFakeRepository(FakeHttpAdapter([FakeResponse.json(200, {})]));
      expect(repo.fetchAuthorizeCode(appId: 'a', session: 's'),
          throwsA(isA<MSXOpenPlatformError>()));
    });

    test('隐私协议状态与同意走各自路径并校验字段类型', () async {
      final adapter = FakeHttpAdapter([
        FakeResponse.json(200, {
          'appId': 'app1',
          'enabled': true,
          'agreed': false,
          'title': 'T',
          'content': 'C'
        }),
        FakeResponse.json(
            200, {'appId': 'app1', 'enabled': true, 'agreed': true}),
        FakeResponse.json(
            200, {'appId': 'app1', 'enabled': 'yes', 'agreed': true}),
      ]);
      final repo = buildFakeRepository(adapter);
      final status =
          await repo.fetchPrivacyAgreementStatus(appId: 'app1', session: 's');
      expect(status.agreed, isFalse);
      expect(status.content, 'C');
      final agreed =
          await repo.agreePrivacyAgreement(appId: 'app1', session: 's');
      expect(agreed.agreed, isTrue);
      expect(adapter.requests[0].url,
          endsWith('/apps/app1/privacy-agreement/status'));
      expect(adapter.requests[1].url,
          endsWith('/apps/app1/privacy-agreement/agree'));
      expect(repo.fetchPrivacyAgreementStatus(appId: 'app1', session: 's'),
          throwsA(isA<MSXOpenPlatformError>()));
    });
  });

  group('资金划转', () {
    test('预检解析 2FA 要求，金额以原始字符串提交', () async {
      final adapter = FakeHttpAdapter([
        FakeResponse.json(200, {
          'coreBalance': '100.00',
          'canConfirm': true,
          'securityVerification': {
            'required': true,
            'verificationType': 'totp_2fa'
          },
        }),
      ]);
      final precheck = await buildFakeRepository(adapter)
          .fetchTransferPrecheck(_transfer, session: 's');
      expect(precheck.canConfirm, isTrue);
      expect(precheck.securityVerification.required, isTrue);
      expect(precheck.securityVerification.verificationType, 'totp_2fa');
      expect(adapter.requests.single.body?['amount'], '10.50');
      expect(
          adapter.requests.single.url, endsWith('/transfer/native/precheck'));
    });

    test('预检响应格式异常抛错', () async {
      final repo = buildFakeRepository(FakeHttpAdapter([
        FakeResponse.json(200, {'coreBalance': 1, 'canConfirm': 'x'})
      ]));
      expect(repo.fetchTransferPrecheck(_transfer, session: 's'),
          throwsA(isA<MSXOpenPlatformError>()));
    });

    test('确认划转：有验证码时附带 totp_2fa，结果规范化 direction 与 auditStatus', () async {
      final adapter = FakeHttpAdapter([
        FakeResponse.json(200, {
          'appId': 'app1',
          'openId': 'o1',
          'outOrderNo': 'n1',
          'amount': '10.50',
          'asset': 'USDT',
          'direction': 1,
          'status': 1,
          'auditStatus': 'weird',
          'orderId': 9,
        }),
        FakeResponse.json(200, {
          'appId': 'app1',
          'openId': 'o1',
          'outOrderNo': 'n1',
          'amount': '10.50',
          'asset': 'USDT',
          'direction': 2,
          'status': 2,
          'failReason': 'no money',
          'auditStatus': 'wait',
        }),
      ]);
      final repo = buildFakeRepository(adapter);
      final first = await repo.confirmTransfer(_transfer,
          session: 's', verificationCode: '123456');
      expect(first.type, 'deposit');
      expect(first.auditStatus, '');
      expect(first.orderId, '9');
      expect(adapter.requests[0].body?['verificationType'], 'totp_2fa');
      expect(adapter.requests[0].body?['verificationCode'], '123456');

      final second = await repo.confirmTransfer(_transfer, session: 's');
      expect(second.type, 'withdraw');
      expect(second.status, 2);
      expect(second.failReason, 'no money');
      expect(second.auditStatus, 'wait');
      expect(
          adapter.requests[1].body!.containsKey('verificationCode'), isFalse);
    });

    test('确认结果缺字段或服务端拒绝时抛出错误并带服务端文案', () async {
      final incomplete = buildFakeRepository(FakeHttpAdapter([
        FakeResponse.json(200, {'appId': 'a'})
      ]));
      expect(incomplete.confirmTransfer(_transfer, session: 's'),
          throwsA(isA<MSXOpenPlatformError>()));
      final rejected = buildFakeRepository(FakeHttpAdapter([
        FakeResponse.json(400, {'message': '余额不足'})
      ]));
      expect(
          rejected.confirmTransfer(_transfer, session: 's'),
          throwsA(isA<MSXOpenPlatformError>()
              .having((e) => e.message, 'message', '余额不足')));
    });
  });
}
