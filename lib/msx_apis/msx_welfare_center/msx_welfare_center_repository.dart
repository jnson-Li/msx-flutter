import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_future_coupon_badge_model.dart';

class MSXWelfareCenterRepository {
  /// 福利中心
  final String _welfare = '/ex/act/welfare/';

  /// 福利中心——卡券列表
  String get _myWelfareUserCoupon => '${_welfare}user-coupon';

  /// 福利中心——卡券总数
  String get _myWelfareUserCouponCount => '${_welfare}user-coupon/count';

  /// 福利中心——我的任务
  String get _myWelfareUserTask => '${_welfare}user-task/';

  /// 福利中心——卡券任务
  String get _myWelfareCouponTask => '${_welfare}coupon-task/';

  /// 福利中心——兑换卡券
  String get _myWelfareCouponExchange => '${_welfare}use-bonus/';

  /// 福利中心——合约角标提醒
  String get _myWelfareUserCouponBadge => '${_welfare}user-coupon-badge';

  /// 我的福利
  /// 获取 [type] 类型，状态为 [status] 的卡券
  Future<MSXWelfareCenterCouponPaging?> welfareUserCoupon(
      {MSXWelfareCenterCouponStatus? status,
      MSXWelfareCenterCouponType? type,
      String? id,
      String direction = 'NEXT',
      int limit = 10}) async {
    var query = {
      'couponType': type?.value,
      'userCouponStatus': status?.value,
      'direction': direction,
      'limit': limit
    };
    if (!id.isNullOrBlank) {
      query['fromId'] = id;
    }

    final result = await MSXRequest()
        .get(path: _myWelfareUserCoupon, queryParameters: query);
    return result != null ? MSXWelfareCenterCouponPaging.fromJson(result) : null;
  }

  /// 卡券总数
  Future<List<MSXWelfareCenterCouponCountModel>?> welfareUserCouponCount() async {
    final result =
        await MSXRequest().get(path: _myWelfareUserCouponCount);
    if (result is List) {
      return result
          .map((e) => MSXWelfareCenterCouponCountModel.fromJson(e))
          .toList();
    }
    return null;
  }

  /// 我的任务
  Future<List<MSXWelfareCenterCouponTaskModel>?> welfareUserTask(
      MSXWelfareCenterTaskStatus userTaskStatus) async {
    final result = await MSXRequest()
        .get(path: '$_myWelfareUserTask${userTaskStatus.value}');
    if (result is List) {
      return result
          .map((e) => MSXWelfareCenterCouponTaskModel.fromJson(e))
          .toList();
    }
    return null;
  }

  /// 卡券任务
  Future<MSXWelfareCenterCouponTaskModel?> welfareCouponTask(
      String couponDistributeRecordId) async {
    final result = await MSXRequest()
        .get(path: '$_myWelfareCouponTask$couponDistributeRecordId');
    return result != null
        ? MSXWelfareCenterCouponTaskModel.fromJson(result)
        : null;
  }

  /// 合约体验金券兑换
  Future<String?> welfareCouponExchange(
      String couponDistributeRecordId) async {
      final result = await MSXRequest()
        .post(path: '$_myWelfareCouponExchange$couponDistributeRecordId',apiErrorHandler: (error) => true);
      return result != null ? "" : null;
  }

  /// 移除旧合约体验金
  Future<bool?> welfareCouponReplace(
      String couponDistributeRecordId) async {
    final result = await MSXRequest()
        .post(
          path: '$_myWelfareCouponExchange$couponDistributeRecordId?replace=true',apiErrorHandler: (error) => true,
        );
    return result;
  }

  /// 获取合约角标提醒数据
  Future<MSXFutureCouponBadgeModel?> getUserCouponBadge() async {
    final result = await MSXRequest().get(path: _myWelfareUserCouponBadge);
    if (result != null && result is Map<String, dynamic>) {
      return MSXFutureCouponBadgeModel.fromJson(result);
    }
    return null;
  }
}
