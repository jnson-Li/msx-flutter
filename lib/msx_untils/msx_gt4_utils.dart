import 'dart:async';
import 'dart:convert';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_captcha_diagnostics.dart';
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
    // 配置请求与返回使用固定标签关联；返回只展示开关及字段元数据，不输出 Key 或认证凭证。
    logger.i('[Auth captcha apply] request: GET $_getCaptchaUrl?type=2');
    final dynamic resultJson;
    try {
      resultJson = await MSXRequest().get(path: _getCaptchaUrl, queryParameters: {'type': 2});
      logger.i('[Auth captcha apply] response: ${jsonEncode(msxCaptchaResponseForLog(resultJson))}');
    } catch (error) {
      logger.w('[Auth captcha apply] request failed: ${error.runtimeType}');
      rethrow;
    }
    if (resultJson != null) {
      return MSXCaptchaModel.fromJson(resultJson);
    }
    return MSXCaptchaModel(code: '', enabled: false, sdkKey: '', available: false);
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
  // 空响应与后端明确关闭验证必须区分，登录流程不能把网络异常当成放行。
  bool available = true;

  MSXCaptchaModel(
      {required this.code, required this.enabled, required this.sdkKey, this.available = true});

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
