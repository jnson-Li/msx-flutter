import 'package:msx/msx_untils/msx_mmkv_util.dart';


///用户中心的相关变量sp的存储
class MSXUserCenterPrefs {
  ///设置用户用户名是否显示还是半隐藏
  static void setUserNameVisible(
      {required bool isVisible}) async {
    
     MSXMMKVUtil.setBool('userNameVisible', isVisible);
  }

  ///获取用户用户名是否显示还是半隐藏
  static Future<bool> getUserNameVisible() async {
    
    return MSXMMKVUtil.getBool('userNameVisible') ?? true;
  }
  
  ///设置安全提示是否显示
  static void setSecurityTipVisible({required bool isVisible}) async {
    
     MSXMMKVUtil.setBool(
       'securityTipVisible', isVisible,
     );
  }

  ///获取安全提示是否显示
  static Future<bool> getSecurityTipVisible() async {
    
    return await MSXMMKVUtil.getBoolAsync('securityTipVisible') ?? true;
  }

}
