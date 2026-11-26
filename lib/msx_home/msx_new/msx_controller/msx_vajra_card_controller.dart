import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'dart:async';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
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
  MSXVajraCardController({
    Future<List<MSXHomeVajraModel>?> Function()? loadCustomVajras,
  }) : _loadCustomVajras = loadCustomVajras ??
            MSXHomeRepository().getVajraDistrictCustomizeList;

  final Future<List<MSXHomeVajraModel>?> Function() _loadCustomVajras;
  List<MSXHomeVajraModel>? _cacheDatas;
  int? _cacheSession;
  Locale? _renderLocale;
  String? _renderTheme;
  Future<void>? _refresh;
  BuildContext? _refreshContext;
  int _revision = 0;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginSubscription;

  int? get _currentSession => MSXUserInfoManager().isLogin()
      ? MSXUserInfoCase().sessionGeneration
      : null;

  void _resetForSession(int? session) {
    _revision++;
    _refresh = null;
    _refreshContext = null;
    _cacheSession = session;
    _cacheDatas = null;
    _renderLocale = null;
    _renderTheme = null;
    textMaxLineCount = -1;
    customVajras.clear();
    isLoaded.value = session == null;
  }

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
    _loginSubscription = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      final session = event.isLogin ? _currentSession : null;
      if (_cacheSession != session) _resetForSession(session);
    });
  }

  @override
  void onClose() {
    // 移除观察者
    _revision++;
    _refresh = null;
    _refreshContext = null;
    _loginSubscription?.cancel();
    MSXHostAppRepository().removeAppInfoObserver(this);
    super.onClose();
  }

  /// 主题变化时刷新 icon
  @override
  void appInfoChanged(MSXAppInfo appInfo) {
    // 主题模式发生变化时，刷新所有卡片的 icon
    _refreshIconsForThemeChange();
  }

  /// 已有内容保持可见；同一登录会话中的重叠刷新只发出一次请求。
  Future<void> loadCustomVajra(BuildContext context) {
    final session = _currentSession;
    if (_cacheSession != session) _resetForSession(session);
    if (session == null || isClosed) {
      isLoaded.value = true;
      return Future.value();
    }
    // 组件可能在请求中途重建，后续结果使用最近一次调用的有效 context。
    _refreshContext = context;
    if (_refresh != null) return _refresh!;
    final revision = ++_revision;
    _refresh = _loadCustomVajra(session, revision).whenComplete(() {
      if (_revision == revision) {
        _refresh = null;
        _refreshContext = null;
      }
    });
    return _refresh!;
  }

  Future<void> _loadCustomVajra(int session, int revision) async {
    // 覆盖请求返回后的模型应用，再由首页观察器等待绘制帧。
    final performanceTask =
        MSXSentryHomePerformance.instance.beginData('home_vajra');
    if (_cacheDatas == null) isLoaded.value = false;
    try {
      final datas = await _loadCustomVajras();
      if (isClosed || revision != _revision || _currentSession != session) return;
      final context = _refreshContext;
      if (datas != null && context != null && context.mounted) {
        _applyVajraData(datas, context);
      }
    } catch (error) {
      performanceTask?.finish(outcome: 'error');
      // 刷新失败保留当前会话旧内容，异常类型足够定位此处，不输出响应数据。
      logger.w('加载自定义金刚区失败，保留已有内容（${error.runtimeType}）');
    } finally {
      performanceTask?.finish();
      if (!isClosed && revision == _revision && _currentSession == session) {
        isLoaded.value = true;
      }
    }
  }

  void _applyVajraData(List<MSXHomeVajraModel> datas, BuildContext context) {
    final locale = Localizations.localeOf(context);
    final theme = MSXAppInfoManager().appInfo?.themeMode;
    if (_renderLocale == locale && _renderTheme == theme &&
        listEqualsSafe(_cacheDatas, datas)) {
      return;
    }
    _cacheDatas = List.of(datas);
    _renderLocale = locale;
    _renderTheme = theme;
    textMaxLineCount = -1;
    dealVajraDara(datas, context);
  }

  void updataVajraData(List<MSXHomeVajraModel> datas, BuildContext context) {
    final session = _currentSession;
    if (_cacheSession != session) _resetForSession(session);
    if (session == null || isClosed || !context.mounted) return;
    // 编辑保存的新配置优先于此前尚未完成的刷新。
    _revision++;
    _refresh = null;
    _refreshContext = null;
    _applyVajraData(datas, context);
    isLoaded.value = true;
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
