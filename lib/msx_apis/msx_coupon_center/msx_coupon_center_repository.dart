import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 卡券中心数据层，负责与后端 API 交互。
/// 所有网络请求不直接在 Widget 层调用，统一经由本 Repository。
class MSXCouponCenterRepository {
  // ── 接口路径 ──────────────────────────────────

  /// 卡券中心列表（分页）
  static const _listPath = '/api/v1/card-coupon/center/list';

  /// 激活卡券
  static const _activatePath = '/api/v1/card-coupon/center/activate';

  /// 卡券详情
  static const _detailPath = '/api/v1/card-coupon/center/detail';

  /// 卡券领取记录
  static const _recordsPath = '/api/v1/card-coupon/center/records';

  // ── 公开方法 ──────────────────────────────────

  /// 获取卡券列表（分页）
  ///
  /// [couponType] 对应 [MSXCouponType.value]，0 = 全部
  /// [status]   对应 [MSXCouponStatus.value]，0 = 全部
  /// [pageIndex] 从 0 开始
  /// [pageSize]  每页条数
  Future<MSXCouponPageResult?> getCouponList({
    int couponType = 0,
    int status = 0,
    int pageIndex = 0,
    int pageSize = 10,
  }) async {
    final result = await MSXRequest().post(
      path: _listPath,
      data: {
        'cardType': couponType,
        'status': status,
        'pageIndex': pageIndex,
        'pageSize': pageSize,
      },
    );
    if (result == null) return null;
    // result 是已解包的 data 层，需包装回 map 以统一解析
    return MSXCouponPageResult.fromJson({'data': result});
  }

  /// 激活卡券
  ///
  /// 成功返回 true，失败或接口异常返回 false
  Future<bool> activateCoupon(String rewardId) async {
    final result = await MSXRequest().post(
      path: _activatePath,
      data: {'rewardId': rewardId},
      apiErrorHandler: (error) => true, // 不弹全局错误，由业务层处理
    );
    return result != null;
  }

  /// 获取卡券详情
  Future<MSXCouponModel?> getCouponDetail(String rewardId) async {
    final result = await MSXRequest().post(
      path: _detailPath,
      data: {'rewardId': rewardId},
    );
    if (result == null || result is! Map<String, dynamic>) return null;
    return MSXCouponModel.fromJson(result);
  }

  /// 获取卡券领取记录（分页）
  ///
  /// [startAt] / [endAt] 为毫秒时间戳
  Future<MSXCouponPageResult?> getCouponRecords({
    int couponType = 0,
    int status = 0,
    required int startAt,
    required int endAt,
    int pageIndex = 0,
    int pageSize = 10,
  }) async {
    final result = await MSXRequest().post(
      path: _recordsPath,
      data: {
        'cardType': couponType,
        'status': status,
        'startAt': startAt,
        'endAt': endAt,
        'pageIndex': pageIndex,
        'pageSize': pageSize,
      },
    );
    if (result == null) return null;
    return MSXCouponPageResult.fromJson({'data': result});
  }
}
