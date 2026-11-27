import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

// 捕获 Repository 传给请求层的错误回调，不访问网络或触发登录导航。
class _FakeRequest implements MSXRequest {
  ApiErrorHandler? errorHandler;
  String? path;
  Map<String, dynamic>? query;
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
}
