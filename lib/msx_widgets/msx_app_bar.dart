import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_navigation_safe_area.dart';

typedef BoolCallback = bool Function();

typedef VoidCallbackType<T> = void Function(T t);

class MSXJCAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final bool backIconShow;
  final Color? backgroundColor;
  final bool? isDark;
  final bool? noDark; //没有暗黑模式
  final PreferredSizeWidget? bottom;
  final BoolCallback? onWillPop;
  final bool? spaceBar;
  final Color? spaceBarBackgroupColor;
  final bool? titleLeft;
  final double? titleWidth;

  final bool isBackText; //返回键是文字吗
  final bool titleWidgetCenter;
  const MSXJCAppBar(
      {super.key,
      this.title,
      this.titleWidget,
      this.onWillPop,
      this.actions,
      this.bottom,
      this.backgroundColor,
      this.isDark,
      this.noDark = false,
      this.backIconShow = true,
      this.spaceBar = true,
      this.isBackText = false,
      this.spaceBarBackgroupColor = Colors.transparent,
      this.titleLeft = false,
      this.titleWidth,
      this.titleWidgetCenter=false,
      });

  @override
  Widget build(BuildContext context) {
    Widget? actionWidget;
    if (actions != null && actions!.isNotEmpty) {
      actionWidget = getActionWidget(actions!);
    }
    return customBar(context, actionWidget, isDark);
  }

  @override
  Size get preferredSize {
    var bottomHeight = 0.0;
    if (bottom != null) {
      bottomHeight += bottom!.preferredSize.height;
    }
    return Size.fromHeight(MSXNavigationSafeArea.toolbarExtent + bottomHeight);
  }

  Widget customBar(BuildContext context, Widget? actionWidget, bool? isDark) {
    var resultDark = isDark ?? MSXAppInfoManager().appInfo?.themeMode == 'dark';
    return Semantics(
      container: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: resultDark
            ? MSXJCThemeData.overlayStyleDark
            : MSXJCThemeData.overlayStyleLight,
        child: Material(
          color: backgroundColor ?? context.cvColors().bgFirst,
          child: Semantics(
            explicitChildNodes: true,
            // 背景铺满窗口，系统安全区仅消费一次；额外留白保护圆角内的完整点击区。
            child: Stack(
              children: [
                if (spaceBar == true)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: MediaQuery.of(context).padding.top,
                    child: ColoredBox(
                      color: spaceBarBackgroupColor ?? Colors.transparent,
                    ),
                  ),
                MSXNavigationSafeArea(
                  includeTop: spaceBar == true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: MSXNavigationSafeArea.toolbarHeight,
                        child: Stack(
                          alignment: AlignmentDirectional.centerStart,
                          children: getChildrenList(
                            context,
                            backIconShow,
                            actionWidget,
                            isDark,
                          ),
                        ),
                      ),
                      if (bottom != null) bottom!,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  //获取整体appBar的元素列表
  List<Widget> getChildrenList(
    BuildContext context,
    bool backIconShow,
    Widget? actionWidget,
    bool? isDark,
  ) {
    final expanded = MSXNavigationSafeArea.isExpandedWindow;
    final leftAlignedWidget = !title.isNotNullOrEmpty &&
        titleWidget != null &&
        titleLeft == true &&
        !titleWidgetCenter;
    final compactBack = !expanded && leftAlignedWidget && !isBackText;
    // NavigationToolbar 按按钮的实际宽度分配标题空间，长币对名不能覆盖返回入口。
    final middle = title.isNotNullOrEmpty
        ? appBarTitle(
            context: context,
            title: title!,
            isDark: isDark,
            noDark: noDark,
          )
        : titleWidget == null
        ? null
        : ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: titleWidth ?? double.infinity,
            ),
            child: leftAlignedWidget && expanded
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: titleWidget,
                  )
                : titleWidget,
          );
    return [
      NavigationToolbar(
        centerMiddle: titleWidgetCenter || titleLeft != true,
        middleSpacing: expanded || compactBack ? 8 : 12,
        middle: middle,
        trailing: actionWidget,
        leading: backIconShow
            ? Tooltip(
                message: MaterialLocalizations.of(context).backButtonTooltip,
                child: InkWell(
                  key: const ValueKey('msx-app-bar-back'),
                  onTap: () {
                    final canPop = onWillPop?.call() ?? true;
                    if (canPop) context.popHybrid();
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    child: Padding(
                      // 左对齐标题在紧凑窗口从 52 开始，返回图标仍距边缘 16。
                      padding: compactBack
                          ? const EdgeInsetsDirectional.only(start: 16, end: 4)
                          : EdgeInsets.symmetric(
                              horizontal:
                                  MSXNavigationSafeArea.backIconHorizontalPadding),
                      child: Center(
                        widthFactor: 1,
                        child: isBackText
                            ? Text(
                                context.l10n().back,
                                style: context.font16().copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            : SvgPicture.asset(
                                MsximageAsset.assetSvgMsxIconsIconBack,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcATop,
                                ),
                                width: MSXUIConstants.px_24,
                                height: MSXUIConstants.px_24,
                              ),
                      ),
                    ),
                  ),
                ),
              )
            : null,
      ),
    ];
  }

  // 右侧操作由导航布局分配空间，与返回按钮共享安全区。
  Widget getActionWidget(List<Widget> actionsList) {
    return Padding(
      padding: EdgeInsets.only(
          right: MSXNavigationSafeArea.isExpandedWindow ? 0 : 16),
      child: Row(mainAxisSize: MainAxisSize.min, children: actionsList),
    );
  }
}

Widget appBarTitle(
    {required BuildContext context, required String title, TextStyle? style, bool? isDark, bool? noDark}) {
  isDark ??= MSXAppInfoManager().appInfo?.themeMode == "dark";

  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenWidth - 120),
    child: AutoSizeText(
      title,
      overflow: TextOverflow.ellipsis,
      softWrap: false,
      maxLines: 2,
      textAlign: TextAlign.center,
      style: style ??
          context.h1().copyWith(
              fontSize: 18,
              fontWeight: MSXUIConstants.fontWeight700,
              color: isDark == true
                  ? const Color(0xFFFFFFFF)
                  : noDark == true
                      ? context.cvColors().textIconStaticPrimaryBlack
                      : context.cvColors().textFirst),
    ),
  );
}
