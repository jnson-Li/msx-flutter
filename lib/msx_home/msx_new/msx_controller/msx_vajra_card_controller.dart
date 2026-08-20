import 'package:flutter/foundation.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_two_fa_result_obs.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_vajra_view.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';

/// 资产卡片控制器
class MSXVajraCardController extends GetxController
    with MSXAppInfoEventObserver {
  final RxList<MSXHomeVajraViewItem> customVajras =
      <MSXHomeVajraViewItem>[].obs;
  final _repository = MSXHomeRepository();
  bool? _isLogin;
  List<MSXHomeVajraModel>? _cacheDatas = null;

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
    if (!MSXUserInfoManager().isLogin()) return;
    final value = await _repository.getVajraDistrictCustomizeList();
    if (value != null) {
      var datas = value.toList();
      // if (_cacheDatas != null) {
      //   final isEqual = listEqualsSafe(_cacheDatas, datas);
      //   _cacheDatas = datas;
      //   if (isEqual) return;
      // }
      _cacheDatas = datas;
      textMaxLineCount = -1;
      dealVajraDara(datas,context);
    }
  }

  void updataVajraData(List<MSXHomeVajraModel> datas, BuildContext context) {
    _cacheDatas = datas; // 更新缓存数据
    dealVajraDara(datas,context);
    textMaxLineCount = -1;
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
    if (_isLogin == null) {
      _isLogin = MSXUserInfoManager().isLogin();
    }

    // 金刚区点击埋点
    _trackVajraClick(item);

    if (item.link == 'vajra/more') {
      context.push(MSXRouterManifest.vajraEditPath);
    } else {
      if (item.isNeedLogin == 1 && !_isLogin!) {
        pushToLogin();
      } else {
        pushTo(context, uri: item.link);
      }
    }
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
            item.icon = isDark ? originalData.nightIcon : originalData.dayIcon;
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
