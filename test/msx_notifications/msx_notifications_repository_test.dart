import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

// 捕获 Repository 传给请求层的错误回调，不访问网络或触发登录导航。
class _FakeRequest implements MSXRequest {
  ApiErrorHandler? errorHandler;
  String? path;
  Map<String, dynamic>? bodyData;
  Map<String, dynamic>? query;
  Map<String, dynamic>? requestHeaders;
  dynamic Function(Response<dynamic>)? responseDecoder;
  Response<dynamic>? rawResponse;
  dynamic result = <dynamic>[];
  Object? failure;

  @override
  Future<dynamic> get({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
    dynamic Function(Response<dynamic>)? responseDecoder,
    ResponseType? responseType,
  }) async {
    this.path = path;
    query = queryParameters;
    errorHandler = apiErrorHandler;
    if (failure != null) throw failure!;
    return result;
  }

  @override
  Future<dynamic> post({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    FormData? formData,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) async {
    this.path = path;
    query = queryParameters;
    errorHandler = apiErrorHandler;
    if (failure != null) throw failure!;
    return result;
  }

  @override
  Future<dynamic> postJson({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    FormData? formData,
    CancelToken? cancelToken,
    String? topDomain,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
    dynamic Function(Response<dynamic>)? responseDecoder,
  }) async {
    this.path = path;
    bodyData = data;
    query = queryParameters;
    requestHeaders = headers;
    errorHandler = apiErrorHandler;
    this.responseDecoder = responseDecoder;
    if (failure != null) throw failure!;
    if (rawResponse != null && responseDecoder != null) {
      return responseDecoder(rawResponse!);
    }
    return result;
  }

  @override
  Future<dynamic> put({
    required String path,
    String? routeTemplate,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    ApiErrorHandler? apiErrorHandler,
    bool showNetError = false,
    bool isBehaviorTracker = false,
  }) async {
    this.path = path;
    query = queryParameters;
    errorHandler = apiErrorHandler;
    if (failure != null) throw failure!;
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // 两种构建模式都覆盖业务错误和鉴权边界；true 表示拦截统一 Toast。
  for (final isDebug in [true, false]) {
    group('isDebugMode=$isDebug', () {
      late _FakeRequest request;
      late MSXNotificationsRepository repository;

      setUp(() {
        request = _FakeRequest();
        repository = MSXNotificationsRepository.forTesting(
          request,
          isDebugMode: isDebug,
        );
      });

      test('business errors are silent only outside Debug', () async {
        await repository.getUserLetterGroup();
        for (final type in MSXJCErrorType.values) {
          final error = MSXJCBizError(
            requestOptions: RequestOptions(path: request.path!),
            mc: '',
            code: 'test',
            type: type,
            message: 'test error',
            ma: [],
          );
          expect(
            request.errorHandler!(error),
            !isDebug && type != MSXJCErrorType.unauthorized,
            reason: 'error type: $type',
          );
        }
      });

      test('preserves path, tag and successful model conversion', () async {
        request.result = [
          {'name': 'notice', 'unreadNum': 2},
        ];
        final groups = await repository.getUserLetterGroup(tag: 'COPY_TRADING');
        expect(request.path, '/ex/message/private/user-letter/group');
        expect(request.query, {'tag': 'COPY_TRADING'});
        expect(groups!.single.name, 'notice');
        expect(groups.single.unreadNum, 2);
      });

      test('preserves empty and null results', () async {
        expect(await repository.getUserLetterGroup(), isEmpty);
        expect(request.query, {'tag': null});
        request.result = null;
        expect(await repository.getUserLetterGroup(), isNull);
      });

      test('errors still propagate to the caller', () async {
        final error = StateError('request failed');
        request.failure = error;
        await expectLater(
            repository.getUserLetterGroup(), throwsA(same(error)));
      });

      test('returns null and skips network request when feature is disabled', () async {
        final disabledRepo = MSXNotificationsRepository.forTesting(
          request,
          isDebugMode: isDebug,
          isFeatureEnabled: false,
        );
        final result = await disabledRepo.getUserLetterGroup();
        expect(result, isNull);
        expect(request.path, isNull);
      });
    });
  }

  test('user-letter/group feature flag is enabled by default', () {
    expect(MSXNotificationsRepository.isUserLetterGroupEnabled, isTrue);
  });

  test('getUserLetterList passes typeCode and pageIndex when provided', () async {
    final request = _FakeRequest()..result = {'unreadNum': 0, 'total': 1, 'list': []};
    final repository = MSXNotificationsRepository.forTesting(request, isDebugMode: false);
    await repository.getUserLetterList(typeCode: 'XCARD', pageIndex: 2);
    expect(request.path, '/ex/message/private/user-letter/list');
    expect(request.query?['typeCode'], 'XCARD');
    expect(request.query?['pageIndex'], 2);
  });

  test('reportUserLetterClick posts groupCode', () async {
    final request = _FakeRequest()..result = true;
    final repository = MSXNotificationsRepository.forTesting(request, isDebugMode: false);
    final ok = await repository.reportUserLetterClick(groupCode: 'GRP-1');
    expect(ok, isTrue);
    expect(request.path, '/ex/message/private/user-letter/click/report');
    expect(request.query, {'groupCode': 'GRP-1'});
  });

  test('getUserLetterDetail fetches detail by id', () async {
    final request = _FakeRequest()
      ..result = {
        'id': 'unique-42',
        'title': 'Detail Title',
        'subtitle': 'Detail Sub',
        'content': '<p>Hello <b>MSX</b></p>',
      };
    final repository = MSXNotificationsRepository.forTesting(request, isDebugMode: false);
    final detail = await repository.getUserLetterDetail(id: 'unique-42');
    expect(request.path, '/ex/message/private/user-letter/detail');
    expect(request.query, {'id': 'unique-42'});
    expect(detail?.title, 'Detail Title');
    expect(detail?.subtitle, 'Detail Sub');
    expect(detail?.content, '<p>Hello <b>MSX</b></p>');
  });

  test('userLetterReadBatch joins non-empty ids with comma and skips empty list',
      () async {
    final request = _FakeRequest()..result = {'status': true};
    final repository =
        MSXNotificationsRepository.forTesting(request, isDebugMode: false);

    expect(await repository.userLetterReadBatch([]), isTrue);
    expect(request.path, isNull);

    final ok = await repository.userLetterReadBatch([' 101 ', '', '102']);
    expect(ok, isTrue);
    expect(request.path, '/ex/message/private/user-letter/read');
    expect(request.query, {'userLetterId': '101,102'});
  });

  group('submitActivitySignup', () {
    test('sends POST JSON without source header and isolates error handler',
        () async {
      final request = _FakeRequest()
        ..rawResponse = Response<dynamic>(
          requestOptions: RequestOptions(
              path: '/api/v1/help-center/article/activity-signup'),
          statusCode: 200,
          data: {
            'code': 0,
            'success': true,
            'data': {'success': true},
          },
        );
      final repository =
          MSXNotificationsRepository.forTesting(request, isDebugMode: true);

      final res = await repository.submitActivitySignup(
        uniqueId: '7523709018646505472',
        lang: 'cn',
      );

      expect(res.success, isTrue);
      expect(request.path, '/api/v1/help-center/article/activity-signup');
      expect(request.bodyData, {
        'uniqueId': '7523709018646505472',
        'lang': 'cn',
      });
      expect(request.requestHeaders, isNull);
      for (final type in MSXJCErrorType.values) {
        final error = MSXJCBizError(
          requestOptions: RequestOptions(path: request.path!),
          mc: '',
          code: '500',
          type: type,
          message: 'err',
          ma: const [],
        );
        expect(
          request.errorHandler!(error),
          type != MSXJCErrorType.unauthorized,
          reason: 'error type: $type',
        );
      }
    });

    test('decodeActivitySignupResponse evaluates code and success strictly',
        () {
      Response<dynamic> buildResponse(int statusCode, dynamic data) =>
          Response<dynamic>(
            requestOptions: RequestOptions(
                path: '/api/v1/help-center/article/activity-signup'),
            statusCode: statusCode,
            data: data,
          );

      expect(
        MSXNotificationsRepository.decodeActivitySignupResponse(
          buildResponse(200, {'code': 0}),
        ).success,
        isTrue,
      );
      expect(
        MSXNotificationsRepository.decodeActivitySignupResponse(
          buildResponse(200, '{"code":0,"data":{"success":true}}'),
        ).success,
        isTrue,
      );

      final topFalse = MSXNotificationsRepository.decodeActivitySignupResponse(
        buildResponse(200, {
          'code': 0,
          'success': false,
          'data': {'message': 'top false'},
        }),
      );
      expect(topFalse.success, isFalse);
      expect(topFalse.message, 'top false');

      final dataFalse = MSXNotificationsRepository.decodeActivitySignupResponse(
        buildResponse(200, {
          'code': 0,
          'data': {'success': false, 'message': '活动已结束'},
        }),
      );
      expect(dataFalse.success, isFalse);
      expect(dataFalse.message, '活动已结束');

      final code200 = MSXNotificationsRepository.decodeActivitySignupResponse(
        buildResponse(200, {
          'code': 200,
          'data': {'success': true, 'message': '  活动未开始  '},
        }),
      );
      expect(code200.success, isFalse);
      expect(code200.message, '活动未开始');

      final blankMsg = MSXNotificationsRepository.decodeActivitySignupResponse(
        buildResponse(200, {
          'code': 500,
          'data': {'message': '   '},
        }),
      );
      expect(blankMsg.success, isFalse);
      expect(blankMsg.message, isNull);

      for (final unauth in [
        buildResponse(401, {}),
        buildResponse(302, {}),
        buildResponse(200, {'code': 401}),
      ]) {
        expect(
          () => MSXNotificationsRepository.decodeActivitySignupResponse(unauth),
          throwsA(
            isA<MSXJCBizError>().having(
                (e) => e.type, 'type', MSXJCErrorType.unauthorized),
          ),
        );
      }
    });

    test('captures non-401 DioException message and rethrows unauthorized',
        () async {
      final request = _FakeRequest()
        ..failure = DioException(
          requestOptions: RequestOptions(
              path: '/api/v1/help-center/article/activity-signup'),
          response: Response<dynamic>(
            requestOptions: RequestOptions(
                path: '/api/v1/help-center/article/activity-signup'),
            statusCode: 400,
            data: {
              'data': {'message': '重复报名'},
            },
          ),
          type: DioExceptionType.badResponse,
        );
      final repository =
          MSXNotificationsRepository.forTesting(request, isDebugMode: false);

      final res = await repository.submitActivitySignup(
        uniqueId: '123',
        lang: 'cn',
      );
      expect(res.success, isFalse);
      expect(res.message, '重复报名');

      request.failure = MSXJCBizError.unauthorized(
        requestOptions:
            RequestOptions(path: '/api/v1/help-center/article/activity-signup'),
        code: '401',
        reason: 'unauthorized',
      );
      await expectLater(
        repository.submitActivitySignup(uniqueId: '123', lang: 'cn'),
        throwsA(
          isA<MSXJCBizError>()
              .having((e) => e.type, 'type', MSXJCErrorType.unauthorized),
        ),
      );
    });
  });
}
