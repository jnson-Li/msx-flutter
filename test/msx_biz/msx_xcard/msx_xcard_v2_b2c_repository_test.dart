import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

void main() {
  group('MSXXCardRepository V2 & B2C 接口契约测试', () {
    test('xcardCardV2CreatedCheck 与 xcardCardV2B2cAuth 转发正确路径与参数', () async {
      final calls = <Map<String, dynamic>>[];
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          calls.add({'path': path, 'data': data});
          if (path == '/api/xcard/card/v2/created-check') {
            return {'isInputEmail': true, 'reason': '邮箱已被使用'};
          }
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            return {'status': 'none', 'needAuth': true, 'reason': ''};
          }
          return null;
        },
      );

      final checkRes = await repo.xcardCardV2CreatedCheck({
        'cardNumber': '8172121225629191',
      });
      final authRes = await repo.xcardCardV2B2cAuth({
        'cardNumber': '8172121225629191',
      });

      expect(calls.length, 2);
      expect(calls[0]['path'], '/api/xcard/card/v2/created-check');
      expect(calls[0]['data'], {'cardNumber': '8172121225629191'});
      expect(checkRes['isInputEmail'], isTrue);
      expect(checkRes['reason'], '邮箱已被使用');

      expect(calls[1]['path'], '/api/xcard/card/v2/b2c-auth-status');
      expect(calls[1]['data'], {'cardNumber': '8172121225629191'});
      expect(authRes['status'], 'none');
      expect(authRes['needAuth'], isTrue);
    });

    test('getXcardNationalityList 与 getXcardTownList 请求路径及默认参数正确', () async {
      final calls = <Map<String, dynamic>>[];
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          calls.add({'path': path, 'data': data});
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['SG', 'JP', 'HK'];
          }
          if (path == '/api/xcard/card/v2/region-options') {
            return [
              {
                'code': 'SG-01',
                'name': 'Central Singapore',
                'country': 'SG',
                'parentCode': '0',
                'children': [],
              },
            ];
          }
          return null;
        },
      );

      final nationalities = await repo.getXcardNationalityList();
      final towns = await repo.getXcardTownList({
        'cardNumber': '8172121225629191',
      });

      expect(calls[0]['path'], '/api/xcard/card/v2/nationality-list');
      expect(calls[0]['data'], isEmpty);
      expect(nationalities, ['SG', 'JP', 'HK']);

      expect(calls[1]['path'], '/api/xcard/card/v2/region-options');
      expect(calls[1]['data'], {'cardNumber': '8172121225629191'});
      expect((towns as List).single['country'], 'SG');
    });

    test('xcardCardV2Created、bindStart、changeEmail 与 holderResubmit 契约验证',
        () async {
      final calls = <Map<String, dynamic>>[];
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          calls.add({'path': path, 'data': data});
          return {'code': 0, 'data': true};
        },
      );

      await repo.xcardCardV2Created({
        'cardNumber': '8172121225629191',
        'email': 'user@example.com',
      });
      await repo.xcardCardV2BindStart({'cardNo': 'c_100', 'id': 12});
      await repo.xcardCardV2ChangeEmail({'newEmail': 'next@example.com'});
      await repo.xcardCardV2HolderResubmit({
        'cardNumber': '8172121225629191',
        'obverse': 'https://s3/front.jpg',
      });

      expect(
        calls.map((e) => e['path']).toList(),
        [
          '/api/xcard/card/v2/created',
          '/api/xcard/card/v2/bind-start',
          '/api/xcard/card/v2/change-email',
          '/api/xcard/card/v2/holder-resubmit',
        ],
      );
      expect(calls[1]['data'], {'cardNo': 'c_100', 'id': 12});
      expect(calls[2]['data'], {'newEmail': 'next@example.com'});
    });

    test('mapActionException 正确提取 jc3 业务错误并屏蔽非业务异常细节', () {
      final bizErr = MSXJCBizError(
        requestOptions: RequestOptions(path: '/api/xcard/card/v2/created'),
        mc: '4001',
        ma: const [],
        code: '4001',
        message: '暂不支持开卡',
        type: MSXJCErrorType.jc3,
      );
      final mapped = MSXXCardRepository.mapActionException(bizErr);
      expect(mapped.isSuccess, isFalse);
      expect(mapped.errorCode, '4001');
      expect(mapped.errorMessage, '暂不支持开卡');

      final rawErr = StateError('internal secret stack');
      final rawMapped = MSXXCardRepository.mapActionException(rawErr);
      expect(rawMapped.isSuccess, isFalse);
      expect(rawMapped.errorMessage, isNull);
    });

    test('仅注入无网络 getHandler 且未传 request/postHandler 时对称拦截 POST 不穿透真实网络',
        () async {
      final repo = MSXXCardRepository(
        getHandler: (
                {required String path,
                Map<String, dynamic>? queryParameters}) async =>
            null,
      );

      final b2cRes = await repo.xcardCardV2B2cAuth({
        'cardNumber': '8172121225629191',
      });
      final bindRes = await repo.xcardCardV2BindStart({'cardNo': 'c_100'});

      expect(b2cRes, isNull);
      expect(bindRes, isNull);
    });
  });
}
