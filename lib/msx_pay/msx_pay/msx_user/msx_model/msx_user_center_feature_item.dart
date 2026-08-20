import 'package:flutter/material.dart';

/// 用户中心功能 ID
enum MSXUserCenterFeatureId {
  // 转入
  receive, // 收款
  fiatDeposit, // 法币入金
  c2cBuy, // C2C购买
  quickBuy, // 快捷买币

  // 转出
  transfer, // 转账
  globalTransfer, // 全球速汇
  c2cSell, // C2C出售
  quickSell, // 快捷卖币

  // 其他
  redPacket, // 红包
  financial, // 理财
  orderRecord, // 订单记录
}

/// 用户中心功能项
class MSXUserCenterFeatureItem {
  final String iconPath;
  final String label;
  final MSXUserCenterFeatureId id;
  final Widget? badge;
  final String? Function(BuildContext context)? i18nNameBuilder;

  MSXUserCenterFeatureItem({
    required this.iconPath,
    required this.label,
    required this.id,
    this.i18nNameBuilder,
    this.badge,
  });
}
