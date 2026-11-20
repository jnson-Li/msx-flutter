import 'package:flutter/foundation.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

/// 划转入口登录校验：未登录触发 [onNeedLogin] 并返回 false，已登录返回 true。
/// [isLogin] / [onNeedLogin] 可供单测注入；生产路径传入 [MSXUserInfoManager.isLogin] 与 [pushToLogin]。
bool msxEnsureTransferLogin({
  bool Function()? isLogin,
  VoidCallback? onNeedLogin,
}) {
  final loggedIn = (isLogin ?? () => MSXUserInfoManager().isLogin())();
  if (!loggedIn) {
    onNeedLogin?.call();
    return false;
  }
  return true;
}
