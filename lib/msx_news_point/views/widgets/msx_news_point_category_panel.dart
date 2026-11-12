import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_category_bar.dart';

/// 分类展示名称：聚合分类统一复用栏目名文案，其余使用后端下发名称
String msxNewsPointClassifyName(
        BuildContext context, MSXNewsPointClassify classify) =>
    classify.isAggregate
        ? context.l10n().news_m_point_title
        : classify.name;

/// 麦点分类弹窗
///
/// 从分类选择行位置向下展开并一直铺满到屏幕底部，AppBar 与行情条保持可见；
/// 点击选项返回分类 key，点击关闭或遮罩返回 null（不切换）。
class MSXNewsPointCategoryRoute extends PopupRoute<String> {
  /// 面板顶部在屏幕中的位置（分类选择行的顶部）
  final double top;
  final List<MSXNewsPointClassify> classifies;
  final String currentKey;

  MSXNewsPointCategoryRoute({
    required this.top,
    required this.classifies,
    required this.currentKey,
  });

  @override
  Duration get transitionDuration => const Duration(milliseconds: 200);

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: 0.08);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    // 面板从分类行下方一直铺满到屏幕底部（含底部安全区），高度不再按内容收缩
    final panelHeight = math.max(0.0, screenHeight - top);

    return Padding(
      padding: EdgeInsets.only(top: top),
      child: Align(
        alignment: Alignment.topCenter,
        child: FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -0.04), end: Offset.zero)
                .animate(animation),
            child: SizedBox(
              height: panelHeight,
              width: double.infinity,
              child: _CategoryPanel(
                classifies: classifies,
                currentKey: currentKey,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 分类面板内容：标题行（当前分类 + 关闭）与可滚动的分类列表
class _CategoryPanel extends StatefulWidget {
  final List<MSXNewsPointClassify> classifies;
  final String currentKey;

  const _CategoryPanel({required this.classifies, required this.currentKey});

  @override
  State<_CategoryPanel> createState() => _CategoryPanelState();
}

class _CategoryPanelState extends State<_CategoryPanel> {
  final GlobalKey _currentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // 分类较多时，打开后把当前选中项滚动到可见区域
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentContext = _currentKey.currentContext;
      if (!mounted || currentContext == null) return;
      Scrollable.ensureVisible(currentContext, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    MSXNewsPointClassify? current;
    for (final classify in widget.classifies) {
      if (classify.classKey == widget.currentKey) current = classify;
    }

    return Material(
      color: colors.bgFirst,
      child: Column(
        children: [
          // 标题行：与分类选择行同高 44，左侧当前分类、右侧关闭
          SizedBox(
            height: MSXNewsPointCategoryBar.height,
            child: Row(
              children: [
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    current == null
                        ? ''
                        : msxNewsPointClassifyName(context, current),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textFirst,
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, size: 20, color: colors.textFirst),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              // 末条列表项之上留出底部安全区（Home Indicator），不与系统手势区重叠
              padding: EdgeInsets.only(
                  top: 8, bottom: 8 + MediaQuery.paddingOf(context).bottom),
              itemCount: widget.classifies.length,
              itemBuilder: (context, index) {
                final classify = widget.classifies[index];
                final selected = classify.classKey == widget.currentKey;
                return InkWell(
                  key: selected ? _currentKey : null,
                  onTap: () => Navigator.of(context).pop(classify.classKey),
                  child: SizedBox(
                    height: 56,
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            msxNewsPointClassifyName(context, classify),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.textFirst,
                              fontSize: 16,
                              height: 1.3,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(Icons.check_circle,
                              size: 20, color: colors.textFirst),
                        const SizedBox(width: 16),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
