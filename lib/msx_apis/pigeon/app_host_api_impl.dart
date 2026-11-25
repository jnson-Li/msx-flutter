
import '../../main.dart';

import '../../msx_untils/msx_image_download_util.dart';
import '../../msx_untils/msx_open_system_util.dart';
import '../../msx_untils/msx_share_util.dart';
import 'AppHostApi.dart';

///重写的方法，用flutter 实现的
class AppHostApiImpl extends HostAppInfoApi{


  Future<bool> downloadImg(String? imgBase64) async{
    final context = Global.navigatorKey.currentContext;
    if(imgBase64 == null || context == null){
      return false;
    }
    return MSXImageSaverService.saveBase64ImageResult(context:context,base64String:imgBase64);
  }


  Future<bool> shareSocial(int type, String? text, String? imgBase64, int? shareType) async{
    final context = Global.navigatorKey.currentContext;
    if(type == 2){
      if(imgBase64 == null || context == null){
        return false;
      }
      return MSXShareHelper.shareBase64Image(
        context: context,base64String:imgBase64,
      );
    }else if(type == 1){
      if(text == null || context == null){
        return false;
      }
      return MSXShareHelper.shareText(context: context,text);
    }
    return false;
  }


  Future<bool> openSystemNotificationSetting() {
    return MSXSystemSettingsUtil.openAppDetailsSettings();
  }


}