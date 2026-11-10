import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_order_outcome.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_order_request.dart';

void main() {
  test('阶段不明的 Socket 超时及连接重置提示核对订单，拒绝连接与 DNS 失败除外', () {
    for (final type in [DioExceptionType.connectionError, DioExceptionType.unknown]) {
      bool unknown(SocketException cause) => msxOrderOutcomeIsUnknown(
        DioException(requestOptions: RequestOptions(), type: type, error: cause),
      );
      for (final code in [60, 110, 52, 102, 10052, 10060]) {
        expect(unknown(SocketException('socket error', osError: OSError('', code))), isTrue);
      }
      expect(unknown(const SocketException('Connection reset by peer')), isTrue);
      expect(unknown(const SocketException('Operation timed out')), isTrue);
      expect(unknown(const SocketException('Failed host lookup')), isFalse);
      expect(unknown(const SocketException('socket error', osError: OSError('', 111))), isFalse);
    }
  });

  test('超时、连接中断和网关错误的订单结果未知', () {
    final options = RequestOptions(path: '/order');
    for (final type in [
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.transformTimeout,
    ]) {
      expect(msxOrderOutcomeIsUnknown(
        DioException(requestOptions: options, type: type),
      ), isTrue);
    }
    expect(msxOrderOutcomeIsUnknown(TimeoutException('fixture')), isTrue);
    for (final status in [400, 429, 500, 502, 504]) {
      expect(
        msxOrderOutcomeIsUnknown(DioException.badResponse(
          statusCode: status,
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: status),
        )),
        status >= 500,
      );
    }
    expect(msxOrderOutcomeIsUnknown(StateError('invalid arguments')), isFalse);
  });

  test('取消和发送前连接错误不触发订单核对提示', () {
    final options = RequestOptions(path: '/order');
    bool unknown(DioExceptionType type, [Object? error]) =>
        msxOrderOutcomeIsUnknown(
          DioException(requestOptions: options, type: type, error: error),
        );
    expect(unknown(DioExceptionType.connectionTimeout,
        const SocketException('Operation timed out', osError: OSError('', 110))), isFalse);
    expect(unknown(DioExceptionType.cancel), isFalse);
    expect(unknown(DioExceptionType.badCertificate), isFalse);
    expect(unknown(DioExceptionType.unknown, StateError('serialization')), isFalse);
    expect(unknown(DioExceptionType.connectionError,
        const SocketException('DNS lookup failed')), isFalse);
    expect(unknown(DioExceptionType.connectionError,
        const SocketException('Connection refused', osError: OSError('', 61))), isFalse);
    expect(unknown(DioExceptionType.connectionError,
        const SocketException('Connection reset', osError: OSError('', 54))), isTrue);
    expect(unknown(DioExceptionType.unknown,
        const HttpException('Connection closed before full header was received')), isTrue);
  });

  test('成功后先关闭 loading，再交给调用方处理结果，只提交一次', () async {
    final events = <String>[];
    final result = await runFuturesOrderRequest(
      showLoading: () => events.add('show'),
      dismissLoading: () => events.add('dismiss'),
      request: () async {
        events.add('request');
        return true;
      },
    );
    events.add('result');
    expect(result, isTrue);
    expect(events, ['show', 'request', 'dismiss', 'result']);
  });

  test('方法调用前参数求值同步抛错，也关闭 loading 并保留原异常', () async {
    final events = <String>[];
    final failure = StateError('parameter evaluation failed');
    var submitted = false;
    bool readArgument() => throw failure;
    Future<bool> submit(bool argument) async {
      submitted = true;
      return argument;
    }

    await expectLater(
      runFuturesOrderRequest(
        showLoading: () => events.add('show'),
        dismissLoading: () => events.add('dismiss'),
        request: () => submit(readArgument()),
      ),
      throwsA(same(failure)),
    );
    expect(submitted, isFalse);
    expect(events, ['show', 'dismiss']);
  });

  test('异步请求失败关闭 loading、保留异常且不重试', () async {
    final failure = StateError('request failed');
    var requests = 0;
    var dismissals = 0;
    await expectLater(
      runFuturesOrderRequest<bool>(
        showLoading: () {},
        dismissLoading: () => dismissals++,
        request: () {
          requests++;
          return Future.error(failure);
        },
      ),
      throwsA(same(failure)),
    );
    expect(requests, 1);
    expect(dismissals, 1);
  });
}
