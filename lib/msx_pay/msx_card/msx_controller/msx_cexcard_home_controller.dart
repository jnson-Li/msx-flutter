import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

/// JuCard 首页状态控制器
///
/// 管理卡片申请状态：
/// - 0: 未申请
/// - 1: 申请中
/// - 2: 申请被拒绝
/// - 3: 卡片申请成功
class MSXCardHomeController extends GetxController {
  /// 卡片申请状态
  final applyState = 0.obs;

  /// 是否正在加载
  final isLoading = false.obs;

  /// 是否已初始化
  final isInitialized = false.obs;

  @override
  void onInit() {
    super.onInit();
    // 自动初始化（由父页面 MSXPayMainPage 调用 Get.put 时触发）
    initCardState();
  }

  /// 初始化加载卡片状态
  Future<void> initCardState() async {
    // 防止重复初始化
    if (isInitialized.value) return;

    // 未登录用户直接设置为未申请状态
    if (!MSXUserInfoManager().isLogin()) {
      applyState.value = 0;
      isInitialized.value = true;
      return;
    }

    // 加载卡片状态
    await loadCardState();
  }

  /// 加载卡片状态（从服务器获取）
  Future<void> loadCardState() async {
    // 未登录用户直接返回
    if (!MSXUserInfoManager().isLogin()) {
      applyState.value = 0;
      return;
    }

    try {
      isLoading.value = true;

      // 请求服务器获取卡片申请状态
      final state = await MSXCardRepository()
          .requestIsApplyMSXCard(MSXUserInfoManager().userId ?? '');

      applyState.value = state;
      isInitialized.value = true;
    } catch (error) {
      // 错误处理
    } finally {
      isLoading.value = false;
    }
  }

  /// 刷新卡片状态（不显示 loading）
  Future<void> refreshCardState() async {
    if (!MSXUserInfoManager().isLogin()) return;
    await loadCardState();
  }
}