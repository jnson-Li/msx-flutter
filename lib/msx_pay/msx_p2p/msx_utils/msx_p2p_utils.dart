import 'dart:io';

import 'package:msx/msx_common/msx_toast.dart';
import 'package:path/path.dart' as path;

import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_apis/web_socket/p2p_chat_socket_manager.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';

class MSXP2pTemporaryVariables {
  MSXP2pTemporaryVariables._internal();

  static final MSXP2pTemporaryVariables _singleton =
      MSXP2pTemporaryVariables._internal();

  factory MSXP2pTemporaryVariables() => _singleton;

  bool limitThirdParty = false;

  String? amountScreenValue; //筛选的金额值
  MSXP2pTradeTypeModel? p2pTradeTypeScreenValue; //筛选的支付方式

  void setLimitThirdParty({required bool mLimitThirdParty}) {
    limitThirdParty = mLimitThirdParty;
  }

  void setAmountScreenValue(String? mAmountScreenValue) {
    amountScreenValue = mAmountScreenValue;
  }

  void setP2pTradeTypeScreenValue(MSXP2pTradeTypeModel? mP2pTradeTypeScreenValue) {
    p2pTradeTypeScreenValue = mP2pTradeTypeScreenValue;
  }
  //c2c重新进入不保留缓存
  void clearData(){
    amountScreenValue=null;
    p2pTradeTypeScreenValue=null;
  }

  Future<P2pMessageType?> checkFileType(String filePath) async {
    String extension = path.extension(filePath).toLowerCase();
    if (extension == '.jpg' || extension == '.jpeg' || extension == '.png') {
      return P2pMessageType.image;
    } else if (extension == '.mp4' || extension == '.mov' || extension == '.avi' ||
        extension == '.mkv' || extension == '.wmv' || extension == '.flv') {
      return P2pMessageType.video;
    } else {
      final context = Global.navigatorKey.currentContext;
      if(context != null && context.mounted){
        var value = MSXLocalizationUtils.getString(context,'APP_1026');
        XCMToast.warning(value);
      }
      return null;
    }
  }

  ///判断文件大小
  double getFileLength({File? file}){
    if(file == null){
      return 0;
    }
    int fileSizeInBytes = file.lengthSync();
    double fileSizeInKB = fileSizeInBytes / 1024 / 1024;
    return fileSizeInKB;
  }
}
