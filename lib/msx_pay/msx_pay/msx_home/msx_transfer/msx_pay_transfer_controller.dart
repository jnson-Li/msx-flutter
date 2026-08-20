import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';

import 'package:msx/main.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

class MSXPayTransferController extends GetxController {
  // 选项索引，0-邮箱，1-手机号，2-ID
  var selectedIndex = 0.obs;
  var accountErrorText = ''.obs;
  MSXUserInfoModel? userInfo;

  var inputText = ''.obs;

  void selectIndex(int index) {
    selectedIndex.value = index;
    inputText.value = '';
  }

  void setInput(String text) {
    inputText.value = text;
  }

  bool validate() {
    return inputText.value.trim().isNotEmpty;
  }

  //network
  final String userURL = "/ex/user/";

  Future<MSXUserInfoModel?> checkUserInfo(
      String? countryCode, String name, ApiErrorHandler? handle) async {
    String url = '${userURL}user/check/checkUserInfo';
    Map<String, String> param = {};
    if (countryCode != null) {
      param['countryCode'] = countryCode;
    }
    param['name'] = name;

    MSXLoading.show();
    final json = await MSXRequest()
        .get(path: url, queryParameters: param, apiErrorHandler: handle);
    MSXLoading.dismiss();
    return MSXUserInfoModel.fromJson(json);

    // return json['userId'];
  }

  void handleAccountError(MSXJCBizError e) async {
    List<String> ma = e.ma.map((e) => e.toString()).toList();
    final context = Global.navigatorKey.currentContext;
    if(context != null && context.mounted){
      var value = MSXLocalizationUtils.getString(context,e.mc,args: ma);
      accountErrorText.value = value;
    }
  }
}
