import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';

/// 合约角标提醒数据模型
class MSXFutureCouponBadgeModel {
  /// 卡券发放记录ID
  String? couponDistributeRecordId;

  /// 卡券ID
  int? couponId;

  /// 卡券类型
  MSXWelfareCenterCouponType? couponType;

  /// 支持的交易对列表
  List<String>? symbols;

  MSXFutureCouponBadgeModel({
    this.couponDistributeRecordId,
    this.couponId,
    this.couponType,
    this.symbols,
  });

  MSXFutureCouponBadgeModel.fromJson(Map<String, dynamic> json) {
    couponDistributeRecordId = json['couponDistributeRecordId'];
    couponId = json['couponId'];
    couponType = MSXWelfareCenterCouponType.fromString(json['couponType']);
    if (json['symbols'] != null) {
      symbols = <String>[];
      json['symbols'].forEach((v) {
        symbols!.add(v.toString());
      },
      );
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['couponDistributeRecordId'] = couponDistributeRecordId;
    data['couponId'] = couponId;
    data['couponType'] = couponType?.value;
    data['symbols'] = symbols;
    return data;
  }

  /// 是否有角标提醒
  bool get hasBadge => couponDistributeRecordId != null && couponId != null;
}

