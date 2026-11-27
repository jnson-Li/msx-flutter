import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';

class MSXNotificationsRepository {
  /// 控制 /ex/message/private/user-letter/group 站内信分组接口开关。
  static const bool isUserLetterGroupEnabled = true;

  final MSXRequest Function() _request;
  final bool _isDebugMode;
  final bool _isFeatureEnabled;

  MSXNotificationsRepository({bool isFeatureEnabled = isUserLetterGroupEnabled})
      : _request = MSXRequest.new,
        _isDebugMode = kDebugMode,
        _isFeatureEnabled = isFeatureEnabled;

  /// 注入请求和构建模式，离线验证分组接口的提示策略。
  @visibleForTesting
  MSXNotificationsRepository.forTesting(MSXRequest request,
      {required bool isDebugMode, bool isFeatureEnabled = true})
      : _request = (() => request),
        _isDebugMode = isDebugMode,
        _isFeatureEnabled = isFeatureEnabled;

  /// 站内信分组
  Future<List<MSXUserLetterGroupModel>?> getUserLetterGroup({String? tag}) async {
    // 后端功能未开启时阻断网络请求，直接返回 null 避免持续 502/异常报错
    if (!_isFeatureEnabled) {
      return null;
    }
    final result = await _request().get(
        path: '/ex/message/private/user-letter/group',
        // 非 Debug 拦截普通业务错误提示；登录失效仍由统一鉴权处理。
        apiErrorHandler: (error) =>
            !_isDebugMode && error.type != MSXJCErrorType.unauthorized,
        queryParameters: {'tag': tag});
    if (result is List) {
      return result
          .mapNotNull((element) => MSXUserLetterGroupModel.fromMap(element))
          .toList();
    } else {
      return null;
    }
  }

  /// 站内信列表 [tag] 默认nil 请求普通消息，“COPY_TRADING” 请求跟单提醒
  /// transactionType 1-现货，2-合约
  /// 新分类使用 [typeCode]，重要公告（typeCode=4）使用 [pageIndex] 分页。
  Future<MSXUserLetterListModel?> getUserLetterList({
    String? tag,
    int? type,
    String? typeCode,
    String? since,
    int? pageIndex,
    int pageSize = 10,
    int? transactionType,
  }) async {
    final result = await _request().get(
        path: '/ex/message/private/user-letter/list',
        queryParameters: {
          'tag': tag,
          'type': type,
          if (typeCode != null && typeCode.isNotEmpty) 'typeCode': typeCode,
          'since': since,
          if (pageIndex != null) 'pageIndex': pageIndex,
          'transactionType': transactionType,
          'pageSize': pageSize
        });
    return result == null ? null : MSXUserLetterListModel.fromMap(result);
  }

  /// 站内信详情（重要公告传列表项的 id / uniqueId）
  Future<MSXUserLetterModel?> getUserLetterDetail({required String id}) async {
    final result = await _request().get(
        path: '/ex/message/private/user-letter/detail',
        queryParameters: {'id': id});
    return result is Map<String, dynamic>
        ? MSXUserLetterModel.fromMap(result)
        : null;
  }

  /// 站内信点击跳转上报
  Future<bool?> reportUserLetterClick({required String groupCode}) async {
    final result = await _request().post(
        path: '/ex/message/private/user-letter/click/report',
        queryParameters: {'groupCode': groupCode});
    return result is bool ? result : null;
  }

  static Map<dynamic, dynamic>? _decodeJsonMap(dynamic raw) {
    if (raw is Map) return raw;
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        return decoded is Map ? decoded : null;
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  static String? _extractDataMessageFromMap(Map<dynamic, dynamic>? body) {
    final data = body?['data'];
    if (data is! Map) return null;
    final message = data['message'];
    if (message is! String) return null;
    final trimmed = message.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _extractDataMessage(dynamic raw) =>
      _extractDataMessageFromMap(_decodeJsonMap(raw));

  /// 解析站内信活动报名响应；仅 `code == 0` 且 `success` 与 `data.success` 均不为 `false` 时视为成功。
  static MSXActivitySignupResult decodeActivitySignupResponse(
    Response<dynamic> response,
  ) {
    if (response.statusCode == 401 || response.statusCode == 302) {
      throw MSXJCBizError.unauthorized(
        requestOptions: response.requestOptions,
        code: response.statusCode.toString(),
        responseBody: response.data,
        reason: 'unauthorized',
      );
    }
    if (response.statusCode != 200) {
      throw MSXJCBizError.other(
        requestOptions: response.requestOptions,
        code: response.statusCode?.toString() ?? 'unknown',
        response: response,
        responseBody: response.data,
        reason: 'activity signup failed',
      );
    }
    final body = _decodeJsonMap(response.data);
    if (body == null) {
      return const MSXActivitySignupResult(success: false);
    }
    if (body['code'] == 401 || body['code'] == '401') {
      throw MSXJCBizError.unauthorized(
        requestOptions: response.requestOptions,
        code: '401',
        responseBody: response.data,
        reason: 'unauthorized',
      );
    }
    final data = body['data'];
    final message = _extractDataMessageFromMap(body);
    final isSuccess = body['code'] == 0 &&
        body['success'] != false &&
        !(data is Map && data['success'] == false);
    if (isSuccess) {
      return const MSXActivitySignupResult(success: true);
    }
    return MSXActivitySignupResult(success: false, message: message);
  }

  /// 站内信活动报名；默认不传 `source` 请求头，复用登录态与 `lang`/`my-stonks-lang`。
  Future<MSXActivitySignupResult> submitActivitySignup({
    required String uniqueId,
    required String lang,
  }) async {
    try {
      final result = await _request().postJson(
        path: '/api/v1/help-center/article/activity-signup',
        data: {
          'uniqueId': uniqueId,
          'lang': lang,
        },
        responseDecoder: decodeActivitySignupResponse,
        // 业务失败由站内信详情页统一按 data.message / 兜底文案提示，401 仍交统一鉴权处理。
        apiErrorHandler: (error) => error.type != MSXJCErrorType.unauthorized,
      );
      if (result is MSXActivitySignupResult) {
        return result;
      }
      return const MSXActivitySignupResult(success: false);
    } on MSXJCBizError catch (error) {
      if (error.type == MSXJCErrorType.unauthorized) rethrow;
      return MSXActivitySignupResult(
        success: false,
        message: _extractDataMessage(error.responseBody),
      );
    } on DioException catch (error) {
      return MSXActivitySignupResult(
        success: false,
        message: _extractDataMessage(error.response?.data),
      );
    } catch (error) {
      logger.w('Notification activity signup failed: ${error.runtimeType}');
      return const MSXActivitySignupResult(success: false);
    }
  }

  /// 设置已读（接口支持单个或英文逗号分隔的多个 userLetterId；不传表示全部已读）
  Future<bool?> userLetterRead({String? userLetterId}) async {
    final result = await _request().put(
        path: '/ex/message/private/user-letter/read',
        queryParameters: {'userLetterId': userLetterId});
    return result == null ? null : result['status'];
  }

  /// 批量设置已读：PUT /ex/message/private/user-letter/read 的 userLetterId 支持英文逗号分隔多个 ID。
  /// 空列表直接返回 true，不会触发无参全部已读接口。
  Future<bool?> userLetterReadBatch(List<String> userLetterIds) async {
    final ids = userLetterIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList();
    if (ids.isEmpty) return true;
    return userLetterRead(userLetterId: ids.join(','));
  }

  /// 热门活动 [pushPage] 推送页面 [1:现货; 2:合约]
  Future<List<MSXUserLetterModel>?> getLetterNoticeList(
      {int? pushPage,}) async {
    final result = await MSXRequest().get(
        path: '/ex/message/public/letter-notice/list',
        queryParameters: {
          'pushPage': pushPage,
          'filterRead': true
        });
    if (result is List) {
      return result
          .mapNotNull((element) => MSXUserLetterModel.fromMap(element))
          .toList();
    } else {
      return null;
    }
  }
}
