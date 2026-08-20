import 'package:msx/msx_common/logger.dart';

class MSXNativeEventNames {
  /// app host
  static const EVENT_APP_HOST = "EVENT_APP_HOST";
  
  /// App 是否在更新提示中
  static const EVENT_APP_UPDATING = "EVENT_BUS_APP_UPDATING";

  /// App 是否在审核中
  static const EVENT_APP_AUDITING = "EVENT_BUS_APP_AUDITING";

  /// 用户登录状态改变
  static const EVENT_BUS_APP_USER_LOGIN_STATUS =
      "EVENT_BUS_APP_USER_LOGIN_STATUS";

  /// 用户登录状态改变
  static const GreenUpRedDownModeChangeEvent = "GreenUpRedDownModeChangeEvent";
  /// 改变状态栏样式（页面级临时覆盖，会设置 isLightStatus）
  static const StatusBarStyleEvent = "StatusBarStyleEvent";

  /// Flutter 主题切换时通知 iOS 原生同步 MsxUI.theme 与状态栏
  /// params: {"themeMode": "light" | "dark"}
  static const ThemeChangeEvent = "ThemeChangeEvent";


  static const LOGIN = "LOGIN";

  // appLinks 邀请码
  static const EVENT_APPLINKS_INVITE_CODE = "EVENT_APPLINKS_INVITE_CODE";

  ///pushtoken发送
  static const EVENT_PUSH_TOKEN_CODE = "EVENT_PUSH_TOKEN_CODE";

  /// 应用进入前台(iOS)
  static const EVENT_APP_ENTER_FOREGROUND = "EVENT_APP_ENTER_FOREGROUND";

}

class MSXAppUpdateEvent {
  Map<String?, String?>? eventParams;

  MSXAppUpdateEvent({this.eventParams});
}

class MSXAppAuditEvent {
  Map<String?, String?>? eventParams;

  MSXAppAuditEvent({this.eventParams});
}

class MSXAppInviteCodeEvent {
  final String inviteCode;
  MSXAppInviteCodeEvent({required this.inviteCode});
}

class MSXAppPushCodeEvent {
  final String pushCode;
  MSXAppPushCodeEvent({required this.pushCode});
}

class MSXAppEnterForegroundEvent {
  MSXAppEnterForegroundEvent();
}