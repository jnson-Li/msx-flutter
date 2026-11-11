import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

/// 请求可能已到服务端，或底层错误无法确认发送阶段时，提示核对订单。
bool msxOrderOutcomeIsUnknown(Object? error) {
  if (error is TimeoutException) return true;
  if (error is! DioException) return false;
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
      return false;
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return true;
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode;
      return status != null && status >= 500 && status < 600;
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      final cause = error.error;
      if (cause is TimeoutException) return true;
      if (cause is HttpException) {
        return cause.message.toLowerCase().startsWith('connection closed');
      }
      if (cause is! SocketException) return false;
      // 拒绝及 DNS 失败发生在发送前。裸 SocketException 的超时无法判断是建连还是读取，
      // 因此保守提示核对订单，避免用户在请求可能已发送时重复提交。
      const refusedCodes = {61, 111, 10061};
      final code = cause.osError?.errorCode;
      final message =
          '${cause.message} ${cause.osError?.message ?? ''}'.toLowerCase();
      if (refusedCodes.contains(code) ||
          message.contains('connection refused') ||
          message.contains('failed host lookup') ||
          message.contains('dns lookup')) {
        return false;
      }
      const uncertainCodes = {
        32,
        52,
        53,
        54,
        60,
        102,
        103,
        104,
        110,
        10052,
        10053,
        10054,
        10060,
      };
      return uncertainCodes.contains(code) ||
          message.contains('connection reset') ||
          message.contains('network reset') ||
          message.contains('connection aborted') ||
          message.contains('broken pipe') ||
          message.contains('timed out') ||
          message.contains('etimedout') ||
          message.contains('enetreset');
    case DioExceptionType.cancel:
    case DioExceptionType.badCertificate:
      return false;
  }
}
