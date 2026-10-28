import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_page.dart';

/// 卡券中心页面路由。
class MSXCouponCenterRouters {
  // 卡券中心对内统一路径 /coupon-center，对外深链由 MSXUriRouter 分发，旧深链 /card-center 已下线
  static const couponCenterPath = '/coupon-center';

  static final routersList = [
    GoRoute(
      path: couponCenterPath,
      builder: (context, state) => const MSXCouponCenterPage(),
    ),
  ];

  static void open(BuildContext context) {
    context.push(couponCenterPath);
  }
}
