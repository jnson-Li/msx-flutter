import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_model/msx_home_ad_util.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_widget/msx_ad/msx_home_ad_dialog.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// 首页广告管理服务
class MSXHomeAdService extends GetxController {
  final MSXHomeRepository _repository = MSXHomeRepository();
  
  /// 浮窗广告
  final Rx<MSXHomeAppFloatAd?> floatAd = Rx<MSXHomeAppFloatAd?>(null);
  
  /// 是否隐藏浮窗广告
  final RxBool isHideFloatAd = false.obs;
  
  /// 全屏广告列表
  final RxList<MSXHomeAdModel> homeAdList = <MSXHomeAdModel>[].obs;

  bool isInit = false;

  @override
  void onInit() {
    super.onInit();
    // 首页弹窗与右下角悬浮球已统一迁移至新平台站内资源位模块（MSXResourceTabHost），此处停用旧版广告自动拉取避免双弹窗冲突
    isInit = true;
  }

  /// 加载浮窗广告
  Future<void> loadFloatAd() async {
    try {
      final value = await _repository.getAppFloatAd();
      floatAd.value = value;
      logger.d('MSXHomeAdService: 浮窗广告加载成功');
    } catch (e) {
      logger.e('MSXHomeAdService: 浮窗广告加载失败: $e');
    }
  }

  /// 加载全屏广告
  Future<void> loadHomeAdList() async {
    try {
      final value = await _repository.getHomeAdList();
      if (value != null) {
        homeAdList.assignAll(value);
        logger.d('MSXHomeAdService: 全屏广告加载成功，共 ${value.length} 个');
      }
    } catch (e) {
      logger.e('MSXHomeAdService: 全屏广告加载失败: $e');
    } finally {
      isInit = true;
    }
  }

  /// 显示全屏广告
  Future<void> showHomeAd() async {
    try {
      if (!isInit) {
        //如果没有就2秒以后再试
        Future.delayed(const Duration(seconds: 2)).then((_) {
          showHomeAd();
        });
        return;
      }

      if (homeAdList.isNotEmpty) {
        final availableAds = await MSXHomeAdUtil().getAvailableAdV2(ads: homeAdList);
        if (availableAds.isNotEmpty) {
          // 这里需要调用显示广告的方法
          BuildContext? context = Global.navigatorKey.currentState?.context;
          context?.let((self) {
            showAdDialogV2(context, ads: availableAds);
          });
          logger.d('MSXHomeAdService: 显示全屏广告，可用广告数: ${availableAds.length}');
        }
      }
    } catch (e) {
      logger.e('MSXHomeAdService: 显示全屏广告失败: $e');
    }
  }

  /// 设置浮窗广告隐藏状态
  void setFloatAdHidden(bool hidden) {
    isHideFloatAd.value = hidden;
    logger.d('MSXHomeAdService: 浮窗广告隐藏状态设置为: $hidden');
  }

  /// 刷新广告数据
  Future<void> refreshAds() async {
    await Future.wait([
      loadFloatAd(),
      loadHomeAdList(),
    ]);
  }
}
