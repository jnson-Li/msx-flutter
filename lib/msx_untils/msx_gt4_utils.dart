import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:gt4_flutter_plugin/gt4_enum.dart';
import 'package:gt4_flutter_plugin/gt4_flutter_plugin.dart';
import 'package:gt4_flutter_plugin/gt4_session_configuration.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

class MSXGt4Utils {
  MSXGt4Utils._internal();

  static final MSXGt4Utils _singleton = MSXGt4Utils._internal();

  factory MSXGt4Utils() => _singleton;

  String get _getCaptchaUrl => '/ex/app/public/captcha/apply';

  String get _validate2 => '/ex/app/public/captcha/validateV2';

  Gt4FlutterPlugin? captcha;

  Completer<String?>? tabAnimateToCompleter;

  Future<void> init() async {
    final result = await getCaptchaApply();
    if (result.enabled == true) {
      captcha = getCaptcha(result.sdkKey);
    }
  }

  void verify(ValueChanged<String?> success) async {
    MSXLoading.show();
    final result = await getCaptchaApply();
    MSXLoading.dismiss();
    if (result.enabled == true) {
      captcha = getCaptcha(result.sdkKey);
    } else {
      captcha = null;
    }
    if (captcha != null) {
      captcha?.verify();
      captcha?.addEventHandler(onResult: (map) async{
        String status = map["status"];
        if (status == '1') {
          MSXLoading.show();

          var sendMap = Map<String ,dynamic>();
          for (var entry in map["result"].entries) {
            sendMap[entry.key] = entry.value;
          }

          final validateModel = await validated2(sendMap);
          MSXLoading.dismiss();
          if(validateModel?.passed == true){
            success.call(validateModel?.certificate);
          }else{
            success.call(null);
          }
        }
      });
    } else {
      success.call(null);
    }
  }

  void close() {
    captcha?.close();
  }

  Future<MSXCaptchaModel> getCaptchaApply() async {
    final resultJson =
    await MSXRequest().get(path: _getCaptchaUrl, queryParameters: {'type': 2});
    if (resultJson != null) {
      return MSXCaptchaModel.fromJson(resultJson);
    }
    return MSXCaptchaModel(code: '', enabled: false, sdkKey: '');
  }


  //调整极验 验证接口
  Future<MSXAnalyzeModel?> validated2(Map<String,dynamic> data) async {
    final resultJson = await MSXRequest().post(
        path: _validate2,
        queryParameters: {'type':2},
        data: data);
    if(resultJson !=null){
      return MSXAnalyzeModel.fromJson(resultJson);
    }
    return null;
  }


  Gt4FlutterPlugin getCaptcha(String sdkKey) {
    var config = GT4SessionConfiguration();
    config.language = MSXAppInfoManager().getCaptchaLang();
    config.canceledOnTouchOutside = true;
    config.additionalParameter = {
      'apiServers': ['gcaptcha4.geetest.com']
    };
    config.userInterfaceStyle = MSXAppInfoManager().appInfo?.themeMode == "dark"
        ? GTC4UserInterfaceStyle.dark
        : GTC4UserInterfaceStyle.light;
    config.protocol = MSXAppInfoManager().getSchemeCaptcha();
    return Gt4FlutterPlugin(sdkKey, config);
  }
}

class MSXCaptchaModel {
  String code = '';
  String sdkKey = '';
  bool enabled = false;

  MSXCaptchaModel(
      {required this.code, required this.enabled, required this.sdkKey});

  MSXCaptchaModel.fromJson(Map<String, dynamic> json) {
    code = json['code'] ?? '';
    sdkKey = json['sdkKey'] ?? '';
    enabled = json['enabled'];
  }
}

class MSXAnalyzeModel {
  String? certificate;
  bool? passed;

  MSXAnalyzeModel.fromJson(Map<String, dynamic> json) {
    certificate = json['certificate'];
    passed = json['passed'];
  }
}
