import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';

import 'package:msx/msx_biz/msx_user_center/msx_model/msx_user_vip_info_model.dart';

/// 用户 VIP 信息管理类
class MSXUserVipInfoManager {
  // 单例实例
  static final MSXUserVipInfoManager _instance = MSXUserVipInfoManager._internal();

  // 工厂构造函数
  factory MSXUserVipInfoManager() => _instance;

  // 私有构造函数
  MSXUserVipInfoManager._internal();

  MSXUserVipInfoModel? vipInfo;

  // 获取用户 VIP 信息
  Future<MSXUserVipInfoModel?> fetchUserVipInfo() async {
    vipInfo = await MSXUserCenterRepository().getUserVipInfo();
    return vipInfo;
  }
}