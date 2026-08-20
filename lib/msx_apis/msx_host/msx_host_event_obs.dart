// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_events/msx_theme_event_bus.dart';

import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
class MSXHostEventBusEmitter {
  void onReceivedHost(String eventName, Map<String?, String?>? params) {
    switch (eventName) {
      case MSXNativeEventNames.EVENT_APP_UPDATING:
        eventBus.fire(MSXAppUpdateEvent());
        break;
      case MSXNativeEventNames.EVENT_APP_AUDITING:
        // eventBus.fire(MSXAppAuditEvent(eventParams: params));
        break;
      case MSXNativeEventNames.EVENT_BUS_APP_USER_LOGIN_STATUS:
        final isLogin = params?["isLogin"]?.toBool();
        final toLoginPage = params?["toLoginPage"]?.toBool();
        if (isLogin != null) {
          eventBus.fire(MSXUserLoginStatusEvent(isLogin: isLogin,toLoginPage:toLoginPage));
        }
        break;
      case MSXNativeEventNames.GreenUpRedDownModeChangeEvent:
        eventBus.fire(MSXGreenUpRedDownModeChange(
            isGreenUpRedDown: params?["isGreenUpRedDown"]?.toBool() ?? true));
        break;
      case MSXNativeEventNames.EVENT_APPLINKS_INVITE_CODE:
        eventBus.fire(MSXAppInviteCodeEvent(inviteCode: params?["inviteCode"] ?? ""));
        break;
      case MSXNativeEventNames.EVENT_PUSH_TOKEN_CODE:
        eventBus.fire(MSXAppPushCodeEvent(pushCode: params?["pushCode"] ?? ""));
        break;
      case MSXNativeEventNames.EVENT_APP_ENTER_FOREGROUND:
        eventBus.fire(MSXAppEnterForegroundEvent());
        break;
    }
  }
}
