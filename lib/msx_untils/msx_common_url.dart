// import 'package:frame/common/common_export.dart';
// import 'package:frame/constants/environment_const.dart';
// import 'package:shared_data/service/config_service.dart';

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// 使用系统默认方式打开链接。
Future<void> msxLaunchUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  } catch (error) {
    debugPrint('[URL] 打开链接失败: ${error.runtimeType}');
  }
}

class MSXCommonlH5Url {
  MSXCommonlH5Url._();

  /// BD 后台
  static const bdWeb = 'bd/backend';

  /// 福利中心
  static const wealCenterUrl = 'benefit-center?hidNav=true';

  /// Pre-IPO
  static const preIPOUrl = 'preipo?hidNav=true';

  ///福利中心使用卷
  static const wealCenterUseUrl =
      'activity/coupon?hidNav=true&page=weal&status=0';

  /// 算力补贴url
  static const powerSubsidyUrl = 'futures/hash-rate?hidNav=false';

  /// 福利中心
  static const rateDiscount = 'rate';

  ///充值引导
  static const DEPOSIT_GUIDE = '/deposit-guide?hidNav=false';

  /// about US
  static const about = '/about';

}
