import 'dart:convert';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';


import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_apply_request.dart';

class MSXCardPrefs {

  /// 存储jucard信息
  static void setApplyInfo(Map info)  {

    String ss = '';
    try {
      ss = jsonEncode(info);
    } catch (e) {
      logger.e("$e");
    }
    MSXMMKVUtil.setString('apply_jucard_info', ss);
  }
  static void clearApplyInfo()  {

    String ss = '';
    MSXMMKVUtil.setString('apply_jucard_info', ss);
  }

  ///获取jucard信息
  static MSXCardApplyReeqeust? getApplyInfo()  {

    var jsonData = MSXMMKVUtil.getString('apply_jucard_info');
    MSXCardApplyReeqeust? version = jsonData != null
        ? MSXCardApplyReeqeust.fromJson(jsonDecode(jsonData))
        : null;
    return version;
  }


}
