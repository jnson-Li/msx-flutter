import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_future_coupon_badge_model.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_decimal.dart';

const _couponAmountKeys = {
  'distributeAmount',
  'currentValue',
  'thresholdValue',
  'deductionRatio',
  'balanceLowerLimit',
};
const _voucherAmountKeys = {
  'result',
  'data',
  'amount',
  'couponAmount',
  'coupon',
  'value',
};
final _jsonStringOrNumberField = RegExp(
  r'("(?:[^"\\]|\\.)*")(\s*:\s*)(-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?)(?=[\s,}\]])'
  r'|"(?:[^"\\]|\\.)*"',
);

// 卡券接口按原文接收。将指定字段的数字字面量保留为文本，其余 JSON 字段沿用原类型。
// 匹配时跳过完整的 JSON 字符串，避免修改字符串值内部的文本。
dynamic _decodeCouponResponse(Response<dynamic> response, Set<String> keys) {
  final rawBody = response.data;
  if (rawBody is String) {
    try {
      final json = rawBody.replaceAllMapped(_jsonStringOrNumberField, (match) {
        final key = match[1];
        if (key == null || !keys.contains(jsonDecode(key))) return match[0]!;
        return '$key${match[2]}"${match[3]}"';
      });
      response.data = jsonDecode(json);
    } on FormatException {
      throw const FormatException('无效的卡券接口响应');
    }
  }
  return MSXDioWrapper.responseWrapper(response);
}

class MSXCouponCenterRepository {
  /// 我的卡券(卡券中心)
  final String _welfare = '/ex/act/welfare/';

  /// 我的卡券(卡券中心)——卡券列表
  String get _myWelfareUserCoupon => '${_welfare}user-coupon';

  /// 我的卡券(卡券中心)——卡券总数
  String get _myWelfareUserCouponCount => '${_welfare}user-coupon/count';

  /// 我的卡券(卡券中心)——卡券任务
  String get _myWelfareCouponTask => '${_welfare}coupon-task/';

  /// 我的卡券(卡券中心)——兑换卡券
  String get _myWelfareCouponExchange => '${_welfare}use-bonus/';

  /// 我的卡券(卡券中心)——合约角标提醒
  String get _myWelfareUserCouponBadge => '${_welfare}user-coupon-badge';

  /// 我的卡券
  /// 按 [contractScope] 查询对应市场的体验金，省略时查询全部券种。
  Future<MSXCouponCenterCouponPaging?> welfareUserCoupon(
      {MSXCouponCenterCouponStatus? status,
      MSXCouponContractScope? contractScope,
      String? id,
      String direction = 'NEXT',
      int limit = 10}) async {
    var query = {
      if (contractScope != null) 'contractScope': contractScope.value,
      'userCouponStatus': status?.value,
      'direction': direction,
      'limit': limit
    };
    if (!id.isNullOrBlank) {
      query['fromId'] = id;
    }

    final result = await MSXRequest().get(
      path: _myWelfareUserCoupon,
      queryParameters: query,
      responseType: ResponseType.plain,
      responseDecoder: (response) =>
          _decodeCouponResponse(response, _couponAmountKeys),
    );
    return result != null ? MSXCouponCenterCouponPaging.fromJson(result) : null;
  }

  /// 两个合约交易页共用的待兑换体验金，用同一范围更新列表和页签数量。
  Future<List<MSXCouponCenterCouponModel>> welfareActiveFuturesTrialCoupons({
    required bool Function() isCurrent,
  }) async {
    final coupons = <MSXCouponCenterCouponModel>[];
    final seenCursors = <String>{};
    String? cursor;
    while (isCurrent()) {
      final result = await welfareUserCoupon(
        status: MSXCouponCenterCouponStatus.active,
        id: cursor,
        limit: 100,
      );
      if (!isCurrent()) return [];
      if (result == null && cursor != null) {
        throw StateError('Missing futures trial coupon page');
      }
      final items = result?.items ?? [];
      coupons.addAll(items
          .whereType<MSXCouponCenterCouponModel>()
          .where((coupon) => coupon.contractScope != null));
      // 接口游标取原始页尾，赠金或抵扣金恰好排在末尾时也能继续读下一页。
      final next = items.lastOrNull?.couponDistributeRecordId;
      if (result?.hasNext != true ||
          next == null ||
          next.isEmpty ||
          !seenCursors.add(next)) {
        break;
      }
      cursor = next;
    }
    return coupons;
  }

  /// 合约交易页卡券余额。兼容标量及不同版本的余额字段。
  Future<Decimal> welfareVoucherBalance({required bool isUsdMargined}) async {
    final pathSegment = isUsdMargined ? 'future-u' : 'future-b';
    final result = await MSXRequest().get(
      path: '/ex/$pathSegment/user/welfare/coupon',
      queryParameters: {'coin': 'usdt'},
      responseType: ResponseType.plain,
      responseDecoder: (response) =>
          _decodeCouponResponse(response, _voucherAmountKeys),
    );
    if (result is Map) {
      for (final key in ['amount', 'couponAmount', 'coupon', 'value', 'data']) {
        final amount = parseCouponDecimal(result[key]);
        if (amount != null) return amount;
      }
      return Decimal.zero;
    }
    return parseCouponDecimal(result) ?? Decimal.zero;
  }

  /// 卡券总数
  Future<List<MSXCouponCenterCouponCountModel>?> welfareUserCouponCount({
    MSXCouponContractScope? contractScope,
  }) async {
    final result = await MSXRequest().get(
      path: _myWelfareUserCouponCount,
      queryParameters: contractScope == null
          ? null
          : {'contractScope': contractScope.value},
    );
    if (result is List) {
      return result
          .map((e) => MSXCouponCenterCouponCountModel.fromJson(e))
          .toList();
    }
    return null;
  }

  /// 卡券任务
  Future<MSXCouponCenterCouponTaskModel?> welfareCouponTask(
      String couponDistributeRecordId) async {
    final result = await MSXRequest().get(
      path: '$_myWelfareCouponTask$couponDistributeRecordId',
      routeTemplate: '$_myWelfareCouponTask:recordId',
      responseType: ResponseType.plain,
      responseDecoder: (response) =>
          _decodeCouponResponse(response, _couponAmountKeys),
    );
    return result != null
        ? MSXCouponCenterCouponTaskModel.fromJson(result)
        : null;
  }

  /// 合约体验金券兑换
  Future<String?> welfareCouponExchange(
      String couponDistributeRecordId) async {
      final result = await MSXRequest()
        .post(
          path: '$_myWelfareCouponExchange$couponDistributeRecordId',
          routeTemplate: '$_myWelfareCouponExchange:recordId',
          apiErrorHandler: (error) => true);
      return result != null ? "" : null;
  }

  /// 移除旧合约体验金
  Future<bool?> welfareCouponReplace(
      String couponDistributeRecordId) async {
    final result = await MSXRequest()
        .post(
          path: '$_myWelfareCouponExchange$couponDistributeRecordId?replace=true',
          routeTemplate: '$_myWelfareCouponExchange:recordId',
          apiErrorHandler: (error) => true);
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
