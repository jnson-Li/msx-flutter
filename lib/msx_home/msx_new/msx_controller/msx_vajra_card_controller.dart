import 'package:flutter/foundation.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_h5_lang_util.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

/// 金刚区点击后的处理方式
enum MSXVajraTapAction {
  /// 进入金刚区编辑页（“更多”按钮）
  openEdit,

  /// 需要登录但当前未登录，跳转登录
  requireLogin,

  /// 按金刚区链接跳转
  openLink,
}

/// 资产卡片控制器
class MSXVajraCardController extends GetxController
    with MSXAppInfoEventObserver {
  final RxList<MSXHomeVajraViewItem> customVajras =
      <MSXHomeVajraViewItem>[].obs;
  final RxBool isLoaded = false.obs;
  final _repository = MSXHomeRepository();
  List<MSXHomeVajraModel>? _cacheDatas;

  List<MSXHomeVajraViewItem>? items = [];
  final MSXHomeVajraShowType type = MSXHomeVajraShowType.show;
  List<MSXHomeVajraViewItem>? customItems = [];
  int textMaxLineCount = -1;

  // final MSXVajraSelectedCallback? onSelected;

  @override
  void onInit() {
    super.onInit();
    // 注册为 MSXAppInfo 观察者，监听主题变化
    MSXHostAppRepository().addAppInfoObserver(this);
  }

  @override
  void onClose() {
    // 移除观察者
    MSXHostAppRepository().removeAppInfoObserver(this);
    super.onClose();
  }

  /// 主题变化时刷新 icon
  @override
  void appInfoChanged(MSXAppInfo appInfo) {
    // 主题模式发生变化时，刷新所有卡片的 icon
    _refreshIconsForThemeChange();
  }

  Future<void> loadCustomVajra(BuildContext context) async {
    isLoaded.value = false;
    customVajras.clear();
    if (!MSXUserInfoManager().isLogin()) {
      isLoaded.value = true;
      return;
    }
    List<MSXHomeVajraModel>? datas;
    try {
      datas = await _repository.getVajraDistrictCustomizeList();
    } catch (error) {
      logger.w('加载自定义金刚区失败，尝试使用全部金刚区', error: error);
    }
    
    // if (datas == null || datas.isEmpty) {
    //   try {
    //     final sections = await _repository.getVajraDistrictList();
    //     datas = sections
    //         ?.expand((section) => section.sonList ?? const <MSXHomeVajraModel>[])
    //         // 首页只有 5 个固定展示位，公共列表按权重优先展示前 5 个。
    //         .toList()
    //       ?..sort((a, b) => (a.weights ?? 999).compareTo(b.weights ?? 999));
    //     datas = datas
    //         ?.take(5)
    //         .toList();
    //   } catch (error) {
    //     logger.w('加载全部金刚区失败', error: error);
    //   }
    // }
    if (datas != null) {
      // if (_cacheDatas != null) {
      //   final isEqual = listEqualsSafe(_cacheDatas, datas);
      //   _cacheDatas = datas;
      //   if (isEqual) return;
      // }
      _cacheDatas = datas;
      textMaxLineCount = -1;
      dealVajraDara(datas,context);
    }
    // 两个接口都没有可展示数据时，首页应隐藏模块而不是继续显示 Skeleton。
    isLoaded.value = true;
  }

  void updataVajraData(List<MSXHomeVajraModel> datas, BuildContext context) {
    _cacheDatas = datas; // 更新缓存数据
    dealVajraDara(datas,context);
    textMaxLineCount = -1;
    isLoaded.value = true;
    update();
  }

  void dealVajraDara(List<MSXHomeVajraModel> datas,BuildContext context){
    if (datas.length > 5) {
      customVajras.value = 
          datas
              .take(4)
              .map((e) => MSXHomeVajraViewItem.fromVajra(e))
              .toList() +
          [
            MSXHomeVajraViewItem(
                isNeedLogin: 0,
                link: 'vajra/more',
                name: context.l10n().flutter_more),
          ];
    } else {
      customVajras.value = 
          datas.map((e) => MSXHomeVajraViewItem.fromVajra(e)).toList();
    }
  }

  void handleItemTap(BuildContext context, item, state) {
    // 金刚区点击埋点
    _trackVajraClick(item);

    switch (resolveTapAction(item)) {
      case MSXVajraTapAction.openEdit:
        context.push(MSXRouterManifest.vajraEditPath);
        break;
      case MSXVajraTapAction.requireLogin:
        pushToLogin();
        break;
      case MSXVajraTapAction.openLink:
        // 本站 H5 链接的多语言对齐 App 当前语言（缺少则补、不一致则改），其他链接原样跳转
        pushTo(context, uri: ensureH5Lang(item.link));
        break;
    }
  }

  /// 计算金刚区点击的处理方式。
  /// 控制器为永久注册，登录态必须在每次点击时实时读取，不能缓存：
  /// 否则未登录点击后再登录仍会被拦截去登录，退出登录后又会绕过登录拦截。
  MSXVajraTapAction resolveTapAction(MSXHomeVajraViewItem item) {
    if (item.link == 'vajra/more') {
      return MSXVajraTapAction.openEdit;
    }
    if (item.isNeedLogin == 1 && !MSXUserInfoManager().isLogin()) {
      return MSXVajraTapAction.requireLogin;
    }
    return MSXVajraTapAction.openLink;
  }

  /// 金刚区点击埋点
  void _trackVajraClick(MSXHomeVajraViewItem item) {
    // 跳过"更多"按钮的埋点
    if (item.link == 'vajra/more') {
      MSXHomeEventsTracker.trackFunctionIconClick(
        objText: 'More',
      );
      return;
    }

    // 发送点击埋点
    MSXHomeEventsTracker.trackFunctionIconClick(
      objText: item.name ?? '',
    );
  }

  /// 刷新所有卡片的 icon 以适配当前主题
  void _refreshIconsForThemeChange() {
    if (_cacheDatas != null) {
      // 根据当前主题更新现有卡片的 icon
      final currentThemeMode = MSXAppInfoManager().appInfo?.themeMode;
      final isDark = currentThemeMode == 'dark';

      // 更新现有卡片的 icon，而不是重新创建整个列表
      for (int i = 0; i < customVajras.length; i++) {
        final item = customVajras[i];
        if (item.link != 'vajra/more' && _cacheDatas != null) {
          // 找到对应的原始数据
          final originalData =
              _cacheDatas!.firstWhereOrNull((e) => e.id == item.id);
          if (originalData != null) {
            // 根据当前主题更新 icon
            final preferredIcon = isDark ? originalData.nightIcon : originalData.dayIcon;
            final fallbackIcon = isDark ? originalData.dayIcon : originalData.nightIcon;
            item.icon = preferredIcon?.trim().isNotEmpty == true ? preferredIcon : fallbackIcon;
          }
        }
      }

      // 强制更新 UI
      update();
    }
  }

  /// 列表比较，判断是否需要刷新
  bool listEqualsSafe(List<MSXHomeVajraModel>? a, List<MSXHomeVajraModel>? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return listEquals(a, b);
  }

  int calculateLineCount({
    required String text,
    required double maxWidth,
    required TextStyle style,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: null,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);

    final lineHeight = style.fontSize! * (style.height ?? 1.0);
    return (tp.size.height / lineHeight).ceil();
  }
}
