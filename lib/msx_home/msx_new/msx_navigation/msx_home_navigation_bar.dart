import 'dart:async';
import 'dart:io';
import 'package:msx/msx_widgets/msx_navigation_safe_area.dart';

import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_action_icons.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_controller.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_search_view.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_untils/msx_mmkv_prefrence.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

class MSXHomeNavigationBar extends StatefulWidget
    implements PreferredSizeWidget {
  static MSXHomeNavigationController? myController;

  const MSXHomeNavigationBar(
      {super.key,
      this.bgOpacity = 1,
      this.onUser,
      this.onSearch,
      this.onScan,
      this.onHelp,
      this.onNotice,
      this.onChangedModel,
      this.background,
      required this.currentModeType});

  /// 背景色
  final double bgOpacity;
  final Widget? background;

  /// 扫描
  final VoidCallback? onScan;

  /// 客服
  final VoidCallback? onHelp;

  /// 通知
  final VoidCallback? onNotice;

  /// 用户中心
  final VoidCallback? onUser;

  // /// 搜索
  final VoidCallback? onSearch;

  /// change Home Mode
  final VoidCallback? onChangedModel;

  final MSXHomeModeSelectionType currentModeType;

  @override
  State<MSXHomeNavigationBar> createState() => MSXHomeBarState();

  static double get navigationHeight => (Platform.isAndroid ? 50.0 : 44.0) + MSXNavigationSafeArea.cornerInsets.top;

  @override
  Size get preferredSize => Size.fromHeight(navigationHeight);
}

class MSXHomeBarState extends State<MSXHomeNavigationBar>
    with WidgetsBindingObserver {
  final MSXMMKVPreferences _mmkv = kGlobalRef.read(mmkvPreferenceProvider);
  late final MSXHomeNavigationController controller;
  StreamSubscription<dynamic>? _intercomUnreadSubscription;

  @override
  void initState() {
    super.initState();
    // 获取已初始化的控制器实例
    if (!Get.isRegistered<MSXHomeNavigationController>()) {
      controller = Get.put(MSXHomeNavigationController(), permanent: true);
    } else {
      controller = Get.find<MSXHomeNavigationController>();
    }
    controller.currentModeType.value = widget.currentModeType;
    MSXHomeNavigationBar.myController = controller;
    WidgetsBinding.instance.addObserver(this);
    // Native updates keep the custom launcher badge current while Messenger is open.
    _intercomUnreadSubscription =
        MSXIntercomService.instance.unreadCountStream.listen((count) {
      final parsedCount = int.tryParse(count.toString());
      if (parsedCount != null && parsedCount >= 0) {
        controller.intercomUnreadConversationCount.value = parsedCount;
      }
    }, onError: (Object error) {
      logger.e('Intercom unread count stream failed: ${error.runtimeType}');
    });
    _refreshIntercomUnreadCount();
  }

  // Keep the badge aligned with the active Intercom identity on entry and app resume.
  Future<void> _refreshIntercomUnreadCount() async {
    try {
      final language = await MSXLocalizationUtils().getCurrentLan();
      final userInfo = MSXUserInfoManager().getUserInfo();
      final count = await MSXIntercomService.instance.refreshUnreadCount(
        isLoggedIn: MSXUserInfoManager().isLogin(),
        userId: userInfo?.userId?.toString(),
        language: language,
      );
      if (mounted && count >= 0) {
        controller.intercomUnreadConversationCount.value = count;
      }
    } catch (error) {
      logger.e('Intercom unread count refresh failed: ${error.runtimeType}');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshIntercomUnreadCount();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _intercomUnreadSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var resultDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    final navH = Platform.isAndroid ? 50.0 : 44.0;
    return Semantics(
      container: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: resultDark
            ? MSXJCThemeData.overlayStyleDark
            : MSXJCThemeData.overlayStyleLight,
        child: Stack(fit: StackFit.expand, children: [
          if (widget.background != null) widget.background!,
          Material(
            color: resultDark
                ? const Color(0xFF070708)
                    .withValues(alpha: widget.bgOpacity) // 黑夜模式
                : context
                    .cvColors()
                    .bgFirst
                    .withValues(alpha: widget.bgOpacity), // 白天模式
            child: Semantics(
              explicitChildNodes: true,
              child: Column(
                children: [
                  MSXHomeNavigationLayout(
                    height: navH,
                    children: [
                      _buildUserIconWidget(context),
                      _buildSearchCard(context),
                      _buildTrailingWidgets(widget.onNotice),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildUserIconWidget(BuildContext context) {
    return MSXHomeAvatarButton(
      imageUrl: MSXUserInfoManager().getUserInfo()?.headImgUrl ?? '',
      onTap: widget.onUser,
    );
  }

  /// 搜索卡片
  Widget _buildSearchCard(BuildContext context) {
    void openSearch() {
      MSXHomeEventsTracker.trackSearchBoxClick(
        subTab: MSXHomeEventProperties.subTabExchange,
      );
      context.push(
        MSXWalletMainRouters.homeSearchPage(fromPageName: 'home_search'),
      );
    }

    return Expanded(
      child: MSXHomeSearchSlot(
        onTap: openSearch,
        child: MSXHomeSearchView(onTap: openSearch),
      ),
    );
  }

  Widget _buildExchangeModeWidget(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return InkWell(
      onTap: widget.onChangedModel,
      borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 100,
          maxWidth: screenWidth - 32 - 72 * 2,
        ),
        child: IntrinsicWidth(
          child: Container(
            height: 32,
            margin:
                const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
            padding: const EdgeInsets.only(
              left: MSXUIConstants.px_15 + 16,
              right: 16,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
              color: context.cvColors().bgSecond,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Obx(() => Text(
                        getHomeModeLabelText(
                          context,
                          controller.currentModeType.value,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst,
                          fontSize: 14,
                          height: 20 / 14,
                        ),
                      )),
                ),
                const SizedBox(width: 4),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxHomeNavigationDropdown,
                      noDark: true),
                  height: 24,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcIn,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrailingWidgets(VoidCallback? onNotice) {
    final navH = Platform.isAndroid ? 50.0 : 44.0;
    return SizedBox(
      width: 96,
      height: navH,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // 右侧图标顺序：客服在左，消息通知在右
          InkWell(
            onTap: () {
              //online customer service
              pushToIntercom();
              MSXEventsTrackUtil.track(futuresSupportClick);
            },
            child: SizedBox(
              height: 44,
              width: 44,
              child: Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const MSXHomeNavigationHelpIcon(),
                      // Intercom 未读角标属于客服入口，固定锚定客服图标右上角。
                      Obx(() => Positioned(
                            top: 0,
                            right: 0,
                            child: Visibility(
                              visible: controller.intercomUnreadConversationCount.value > 0,
                              child: _redDotWithNumber(
                                context,
                                controller.intercomUnreadConversationCount.value,
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onNotice,
            child: SizedBox(
              height: 44,
              width: 44,
              child: Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const MSXHomeNavigationNotifyIcon(),
                      // 个位圆标的中心贴近铃铛右上角，多位数字向左扩展。
                      Obx(() {
                        final unreadCount = controller.haveUnReadNotify.value;
                        return Positioned(
                          top: -6,
                          right: -6,
                          child: Visibility(
                            visible: unreadCount > 0,
                            child: Container(
                              height: 14,
                              constraints: const BoxConstraints(minWidth: 14),
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: MSXJCBaseColor.red4,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                unreadCount > 99 ? '99+' : '$unreadCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 安全区挤压搜索位置时保留可点击搜索图标，避免旧搜索框的固定边距溢出。
class MSXHomeSearchSlot extends StatelessWidget {
  const MSXHomeSearchSlot({
    super.key,
    required this.onTap,
    required this.child,
  });
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 80) {
        return Center(
          child: IconButton(
            key: const ValueKey('home-compact-search'),
            onPressed: onTap,
            icon: const Icon(Icons.search),
          ),
        );
      }
      return child;
    },
  );
}

/// 头像仍为 30，完整 44 点击区由首页操作行放入安全区内。
class MSXHomeAvatarButton extends StatelessWidget {
  const MSXHomeAvatarButton({super.key, this.imageUrl, this.onTap});
  final String? imageUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const ValueKey('home-avatar'),
    onTap: onTap,
    child: SizedBox(
      width: 44,
      height: 44,
      child: Center(child: MSXUserHeadWidget(imageUrl: imageUrl, size: 30)),
    ),
  );
}

/// 首页顶部操作行：头像和右侧按钮保留自身宽度，搜索框弹性使用剩余空间。
/// 系统安全区与圆角留白在此统一消费，背景仍铺满窗口。
class MSXHomeNavigationLayout extends StatelessWidget {
  const MSXHomeNavigationLayout({
    super.key,
    required this.height,
    required this.children,
  });

  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return MSXNavigationSafeArea(
      compactPadding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: children,
        ),
      ),
    );
  }
}

// 客服入口的未读角标，大于 99 时显示 99+。
Widget _redDotWithNumber(BuildContext context, int number) {
  final text = number > 99 ? '99+' : '$number';
  final badgeWidth = text.length > 2 ? 26.0 : (text.length == 1 ? 16.0 : 20.0);
  return SizedBox(
    width: badgeWidth,
    height: 12,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.circular(19),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}
