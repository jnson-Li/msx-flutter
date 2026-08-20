import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';

class MSXNotificationsRepository {
  /// 站内信分组
  Future<List<MSXUserLetterGroupModel>?> getUserLetterGroup({String? tag}) async {
    final result = await MSXRequest().get(
        path: '/ex/message/private/user-letter/group',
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
