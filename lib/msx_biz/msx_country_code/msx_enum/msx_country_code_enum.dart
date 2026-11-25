import 'package:dartx/dartx.dart';

/// 业务类型
enum MSXUserBehavior {
  /// 获取全部国家
  all('All'),

  /// jumio初级认证获取国家
  // jumioKyc('JUMIO_KYC'),

  /// 手机号注册或手机号换绑或者手机号认证获取国家
  mobile('MOBILE'),

  /// 邮箱注册获取没有被限制注册的国家
  reg('REG'),

  /// jc初级认证获取国家
  jcKyc('JC_KYC'),

  /// kyc页面获取国家
  kycAuth('KYC_AUTH'),

  /// jucard页面
  juCard('JUCARD');

  final String value;

  const MSXUserBehavior(this.value);

  static MSXUserBehavior? fromString(dynamic value) =>
      MSXUserBehavior.values.firstOrNullWhere(
        (element) => element.value == value,
      );
}
