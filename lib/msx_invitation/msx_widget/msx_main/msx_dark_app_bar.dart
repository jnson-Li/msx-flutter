import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_theme/msx_Colors.dart';

/// 黑色背景白色返回按钮的导航栏
class MSXDarkAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final bool backIconShow;
  final VoidCallback? onBackPressed;
  final bool spaceBar;
  final Color? spaceBarBackgroundColor;

  const MSXDarkAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.backIconShow = true,
    this.onBackPressed,
    this.spaceBar = true,
    this.spaceBarBackgroundColor = Colors.transparent,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light, // 强制使用浅色状态栏
        child: Material(
          color: MSXColors.light().textFirst, // 黑色背景
          child: Semantics(
            explicitChildNodes: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                spaceBar
                    ? Container(
                        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                        color: spaceBarBackgroundColor,
                      )
                    : Container(),
                SizedBox(
                  height: 44,
                  child: Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: _buildChildren(context),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildChildren(BuildContext context) {
    List<Widget> children = [];

    // 返回按钮 - 放在最前面
    if (backIconShow) {
      children.add(
        InkWell(
          onTap: onBackPressed ?? () => context.pop(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
            child: SvgPicture.asset(
              MsximageAsset.assetSvgMsxIconsIconBack,
              colorFilter: ColorFilter.mode(MSXColors.light().textInverseMain, BlendMode.srcATop), // 白色返回按钮
              width: MSXUIConstants.px_24,
              height: MSXUIConstants.px_24,
            ),
          ),
        ),
      );
    }

    // 标题
    if (titleWidget != null) {
      children.add(
        Container(
          padding: const EdgeInsets.only(left: 40),
          alignment: Alignment.centerLeft,
          child: titleWidget!,
        ),
      );
    } else if (title != null && title!.isNotEmpty) {
      children.add(
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: AutoSizeText(
              title!,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: context.h1().copyWith(
                fontSize: 18,
                fontWeight: MSXUIConstants.fontWeight700,
                color: Colors.white, // 白色标题
              ),
            ),
          ),
        ),
      );
    }

    // 右侧操作按钮
    if (actions != null && actions!.isNotEmpty) {
      children.add(
        Positioned(
          right: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: actions!,
          ),
        ),
      );
    }

    return children;
  }

  @override
  Size get preferredSize {
    return const Size.fromHeight(44);
  }
}
