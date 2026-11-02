import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_model/msx_resource_placement_model.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_utils/msx_resource_selector.dart';
import 'package:msx/msx_biz/msx_resource_placement/msx_widget/msx_resource_popup_dialog.dart';

/// 右下角资源位悬浮球组件：
/// 支持「展开态」（58x58 圆形图标 + 右上角 18x18 关闭角标，距屏右 16pt）与
/// 「贴边收起态」（8x58 深色圆角半胶囊，紧贴屏右边缘）之间的 220ms 平滑过渡；
/// 收起态点击仅触发原地展开，绝不误触发跳转链接。
class MSXFloatingResourceWindow extends StatelessWidget {
  static const Duration animationDuration = Duration(milliseconds: 220);

  final MSXFloatingResource floating;
  final bool collapsed;
  final bool isDark;
  final String? language;
  final ValueChanged<String> onOpenUrl;
  final ValueChanged<String> onClose;
  final VoidCallback onExpand;
  final MSXResourceImageProviderBuilder? imageProviderBuilder;

  const MSXFloatingResourceWindow({
    super.key,
    required this.floating,
    required this.collapsed,
    required this.isDark,
    required this.language,
    required this.onOpenUrl,
    required this.onClose,
    required this.onExpand,
    this.imageProviderBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final iconUrl = resolveFloatingResourceIcon(
      floating,
      isDark: isDark,
      language: language,
    );
    if (iconUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    // 悬浮球双态叠加容器：通过 IgnorePointer 严格隔离隐藏态点击事件，配合位移动画实现贴边吸合与弹出
    return SizedBox(
      width: 82,
      height: 66,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomRight,
        children: <Widget>[
          // 展开态：58x58 圆形悬浮球 + 右上角独立关闭按钮，距右侧屏幕边缘 16pt
          IgnorePointer(
            ignoring: collapsed,
            child: AnimatedSlide(
              offset: collapsed ? const Offset(0.75, 0) : Offset.zero,
              duration: animationDuration,
              curve: Curves.easeOutQuad,
              child: AnimatedOpacity(
                opacity: collapsed ? 0.0 : 1.0,
                duration: animationDuration,
                curve: Curves.easeOutQuad,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          left: 0,
                          bottom: 0,
                          child: GestureDetector(
                            key: const ValueKey<String>(
                              'msx_floating_expanded_ball',
                            ),
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (floating.appUrl.trim().isNotEmpty) {
                                onOpenUrl(floating.appUrl);
                              }
                            },
                            child: Container(
                              width: 58,
                              height: 58,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: Color(0x2E000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: _buildFloatingImage(iconUrl),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: -2,
                          top: -2,
                          child: GestureDetector(
                            key: const ValueKey<String>(
                              'msx_floating_close_button',
                            ),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onClose(floating.id),
                            child: const SizedBox(
                              width: 28,
                              height: 28,
                              child: Center(
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Color(0xFF87909F),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 收起态：8x58 右侧贴边半胶囊把手（外扩 24x58 触控热区，点击仅恢复展开态）
          IgnorePointer(
            ignoring: !collapsed,
            child: AnimatedSlide(
              offset: collapsed ? Offset.zero : const Offset(1.0, 0),
              duration: animationDuration,
              curve: Curves.easeOutQuad,
              child: AnimatedOpacity(
                opacity: collapsed ? 1.0 : 0.0,
                duration: animationDuration,
                curve: Curves.easeOutQuad,
                child: GestureDetector(
                  key: const ValueKey<String>(
                    'msx_floating_collapsed_handle',
                  ),
                  behavior: HitTestBehavior.opaque,
                  onTap: onExpand,
                  child: SizedBox(
                    width: 24,
                    height: 58,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 8,
                        height: 58,
                        decoration: const BoxDecoration(
                          color: Color(0xFF383838),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(8),
                            bottomLeft: Radius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingImage(String url) {
    final customBuilder = imageProviderBuilder;
    if (customBuilder != null) {
      return Image(
        image: customBuilder(url),
        width: 58,
        height: 58,
        fit: BoxFit.cover,
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      width: 58,
      height: 58,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 120),
      errorWidget: (context, failedUrl, error) => const SizedBox.shrink(),
    );
  }
}
