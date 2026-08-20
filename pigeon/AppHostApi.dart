import 'package:pigeon/pigeon.dart';

@FlutterApi()
abstract class FlutterAppInfoApi {
  ///风控toke
  void emitRiskToken(String? riskToken);
}

@HostApi()
abstract class HostAppInfoApi {

  // bool? navigatePdfView(String? hostUUID, String? uri, String? title);

  bool? flutterRouteUpdated(String? action, String? hostUUID, String? uri, bool canPop);

  /// 注册通行密钥
  @async
  String passkeysRegister(String authOptions);

  /// 通行密钥2fa返回 这里貌似是ios 特有的
  @async
  String passkeysVerify(String authOptions);

  /// 获取本地认证类型 0:未知 1:指纹 2:面容
  @async
  int? getLocalAuthType();

  /// 开始本地认证
  // @async
  // bool? startLocalAuth();

  /// 获取用户通知权限
  @async
  bool? notificationPermissionsAccepted();

  /// 设置app旋转（即横屏），[allowedRotation]为`true`时横屏，为`false`时竖屏
  bool? setApplicationRotation(bool allowedRotation);

  /// 发送事件名为[event]，参数为[params]的通知
  bool? sendNotification(String event, Map<String, String> params);

  /// 让 App 进入后台程序 只支持 Android 这个也不能删
  bool? moveTaskToBackGround();

  /// app 是否在审核中 仅用于 iOS
  bool? appIsAuditing();
  /// android端谷歌市场升级实现
  void androidGooglePlayUpdate(String downloadLink);

  /// 跳转手机设置页面（用于开启生物识别）
  void toSystemSettingPage();
  /// flutter布局加载成功
  void flutterLoaded();
}
