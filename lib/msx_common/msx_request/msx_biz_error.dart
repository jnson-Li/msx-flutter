import 'package:dio/dio.dart';

enum MSXJCErrorType {
  // 未授权
  unauthorized,

  jc3,

  jc4,

  other,
}

class MSXJCBizError implements Exception {
  final RequestOptions requestOptions;

  final response;

  final dynamic responseBody;

  final String code;

  final MSXJCErrorType type;

  final String message;

  final List<dynamic> ma;

  final String mc;

  // INSERT_YOUR_CODE
  Map<String, dynamic> toMap() {
    try {
      return {
        'responseBody': responseBody,
        'code': code,
        'type': type.toString(),
        'message': message,
        'ma': ma,
        'mc': mc,
      };
    } catch (e) {}
    return {};
  }

  MSXJCBizError(
      {required this.requestOptions,
      required this.mc,
      this.response,
      required this.code,
      required this.type,
      required this.message,
      required this.ma,
      this.responseBody});

  factory MSXJCBizError.unauthorized({
    required RequestOptions requestOptions,
    required String code,
    required String reason,
    dynamic responseBody,
  }) =>
      MSXJCBizError(
          type: MSXJCErrorType.unauthorized,
          message: reason,
          code: code,
          requestOptions: requestOptions,
          response: null,
          responseBody: responseBody,
          ma: List.empty(),
          mc: "");

  factory MSXJCBizError.jc3({
    required RequestOptions requestOptions,
    required String code,
    required List<dynamic> ma,
    required String reason,
    dynamic responseBody,
  }) =>
      MSXJCBizError(
          type: MSXJCErrorType.jc3,
          code: code,
          message: reason,
          requestOptions: requestOptions,
          response: null,
          responseBody: responseBody,
          ma: ma,
          mc: reason);

  factory MSXJCBizError.jc4(
          {required RequestOptions requestOptions,
          required String code,
          required String mc,
          dynamic response,
          dynamic responseBody,
          required List<dynamic> ma}) =>
      MSXJCBizError(
          type: MSXJCErrorType.jc4,
          code: code,
          message: mc,
          requestOptions: requestOptions,
          response: response,
          responseBody: responseBody,
          ma: ma,
          mc: mc);

  factory MSXJCBizError.other(
          {required RequestOptions requestOptions, required String code, required String reason}) =>
      MSXJCBizError(
          type: MSXJCErrorType.other,
          code: code,
          message: reason,
          requestOptions: requestOptions,
          response: null,
          ma: [],
          mc: "");
}
