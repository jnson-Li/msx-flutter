import 'dart:async';

import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_security_center/msx_state/msx_security_level_state.dart';

/// 常驻首页服务持有会话内等级缓存，登录/资料变更由状态本身监听。
/// 不阻塞首页初始化；退出时状态清空快照，服务销毁时释放订阅。
class MSXHomeSecurityPreloadService extends GetxService {
  MSXHomeSecurityPreloadService({MSXSecurityLevelState? state})
      : _state = state ?? MSXSecurityLevelState.instance;

  final MSXSecurityLevelState _state;

  @override
  void onInit() {
    super.onInit();
    _state.attach();
    unawaited(_state.refreshIfNeeded());
  }

  @override
  void onClose() {
    _state.detach();
    super.onClose();
  }
}
