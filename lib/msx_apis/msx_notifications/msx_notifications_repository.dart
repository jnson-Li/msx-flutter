import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';

class MSXNotificationsRepository {
  /// 后端尚未开启 /ex/message/private/user-letter/group 功能，默认关闭以避免持续报错。
  static const bool isUserLetterGroupEnabled = false;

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
  Future<MSXUserLetterListModel?> getUserLetterList(
      {String? tag, int? type, String? since, int pageSize = 10, int? transactionType}) async {
    final result = await MSXRequest().get(
        path: '/ex/message/private/user-letter/list',
        queryParameters: {
          'tag': tag,
          'type': type,
          'since': since,
          'transactionType': transactionType,
          'pageSize': pageSize
        });
    return result == null ? null : MSXUserLetterListModel.fromMap(result);
  }

  /// 设置已读
  Future<bool?> userLetterRead({String? userLetterId}) async {
    final result = await MSXRequest().put(
        path: '/ex/message/private/user-letter/read',
        queryParameters: {'userLetterId': userLetterId});
    return result == null ? null : result['status'];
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
