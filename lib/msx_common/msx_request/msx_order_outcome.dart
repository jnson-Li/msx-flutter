import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

/// 只在请求可能已到服务端时提示用户核对订单。
bool msxOrderOutcomeIsUnknown(Object? error) {
  if (error is TimeoutException) return true;
  if (error is! DioException) return false;
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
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
      // EOF、连接重置和断管可能发生在请求已发送之后。
      const disconnectCodes = {32, 53, 54, 103, 104, 10053, 10054};
      return cause is SocketException &&
          disconnectCodes.contains(cause.osError?.errorCode);
    case DioExceptionType.cancel:
    case DioExceptionType.badCertificate:
      return false;
  }
}
