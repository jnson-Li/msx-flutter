import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_status.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/logger.dart' as app_logging;
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_services/msx_rwa_futures_account_access.dart';

import 'support/msx_account_status_http_fixture.dart';

class _MemoryOutput extends LogOutput {
  final messages = <String>[];
  @override
  void output(OutputEvent event) =>
      messages.add(event.origin.message.toString());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _MemoryOutput output;
  // 捕获生产 GET 的实际错误日志，不改公共日志实现或将解析错误吞成未知状态。
  setUp(() async {
    output = _MemoryOutput();
    final previous = app_logging.logger;
    final logger = Logger(
        filter: ProductionFilter(), printer: SimplePrinter(), output: output);
    await logger.init;
    app_logging.logger = logger;
    addTearDown(() async {
      app_logging.logger = previous;
      await logger.close();
    });
  });

  final safeError = isA<FormatException>()
      .having((e) => e.message, 'safe context',
          'Invalid futures account status JSON')
      .having((e) => e.source, 'no response source', isNull)
      .having((e) => e.offset, 'no source offset', isNull);
  const malformed = '{"token":"fixture-private-token",'
      '"email":"fixture-person@example.invalid",broken';

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    test('${market.name} 两种仓库入口的解析错误及 GET 日志不携带原始响应', () async {
      final client = accountStatusClient(malformed);
      final repository = MSXFuturesAccountRepository(market,
          account: () => 'fixture-session', client: client);
      await expectLater(repository.isOpen(), throwsA(safeError));
      await expectLater(
          MSXFuturesRepository(type: market).isOpenFutures(request: client),
          throwsA(safeError));
      final logs = output.messages.join('\n');
      expect(logs, contains('Invalid futures account status JSON'));
      expect(logs, contains('FormatException'));
      expect(logs, isNot(contains('fixture-private-token')));
      expect(logs, isNot(contains('fixture-person@example.invalid')));
      expect(logs, isNot(contains(malformed)));
    });

    test('${market.name} 解析失败保留旧状态、不弹开户窗并向调用方报告安全异常', () async {
      for (final previous in <bool?>[null, false, true]) {
        var opened = previous;
        var dialogs = 0;
        final errors = <Object>[];
        final repository = MSXFuturesAccountRepository(market,
            account: () => 'fixture-session',
            client: accountStatusClient(malformed));
        final access = MSXRwaFuturesAccountAccess(
          currentAccount: () => 'fixture-session',
          isActive: () => true,
          requestLogin: () => fail('already logged in'),
          loadIsOpen: repository.isOpen,
          showOpening: () async {
            dialogs++;
            return true;
          },
          updateOpenState: (value) => opened = value,
          onError: errors.add,
        );
        expect(await access.ensure(), isFalse);
        expect(opened, previous);
        expect(dialogs, 0);
        expect(errors, hasLength(1));
        expect(errors.single, safeError);
      }
    });
  }

  test('HTTP 200 解析失败安全抛出，权限和服务端失败保留原业务错误类型', () {
    expect(
        () => decodeFuturesAccountStatusResponse(Response<dynamic>(
            requestOptions: RequestOptions(path: '/account/info'),
            statusCode: 200,
            data: malformed)),
        throwsA(safeError));
    for (final status in [401, 500]) {
      final body = {'code': status, 'msg': 'fixture failure'};
      expect(
          () => decodeFuturesAccountStatusResponse(Response<dynamic>(
              requestOptions: RequestOptions(path: '/account/info'),
              statusCode: status,
              data: body)),
          throwsA(isA<MSXJCBizError>()
              .having((e) => e.code, 'original code', '$status')
              .having((e) => e.responseBody, 'original body', same(body))));
    }
  });

  test('普通 GET 的自定义解析器仍抛原异常，不被开户专用处理改变', () async {
    const original =
        FormatException('Generic decoder failed', 'fixture-benign-source', 1);
    final client = accountStatusClient({});
    await expectLater(
        client.get(
            path: '/public/config', responseDecoder: (_) => throw original),
        throwsA(same(original)));
    expect(original.source, 'fixture-benign-source');
    expect(output.messages.join(), contains('Generic decoder failed'));
  });

  test('有效响应后仍处理新一次查询，不缓存安全解析异常', () async {
    var calls = 0;
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        handler.resolve(Response<dynamic>(
            requestOptions: options,
            statusCode: 200,
            data: calls++ == 0
                ? malformed
                : {
                    'code': 200,
                    'data': {'open': true}
                  }));
      }));
    addTearDown(() => dio.close());
    final repository = MSXFuturesAccountRepository(
        MSXKlineMarketType.rwaFutures,
        account: () => 'fixture-session',
        client: MSXRequest.forTesting(dio, host: 'fixture.invalid'));
    await expectLater(repository.isOpen(), throwsA(safeError));
    expect(await repository.isOpen(), isTrue);
    expect(calls, 2);
  });
}
