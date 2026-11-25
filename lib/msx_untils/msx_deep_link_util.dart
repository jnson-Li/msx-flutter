import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'package:msx/msx_Routers.dart';

void setMethodCallHandler(BuildContext context){
  const MethodChannel('deeplink_channel').setMethodCallHandler((call) async{
    if (call.method == 'handleDeepLink') {
      var args = call.arguments;
      // 导航到指定页面
      MSXRouterManifest.goAuthPage(context, clientId: args["clientId"], redirectUri: args["redirectUri"], responseType:  args["responseType"], scope:  args["scope"]);
    }
  },
  );
}
