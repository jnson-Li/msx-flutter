import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_flash_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_time_helper.dart';

/// 快讯摘要收起态最多展示的行数
const int kMSXNewsPointFlashCollapsedLines = 3;

/// 时间轴尺寸（设计稿）：圆点 5、距屏幕左侧 16，竖线 1px 居中于圆点，内容距圆点 20
const double _kAxisLeft = 16;
const double _kDotSize = 5;
const double _kContentLeft = _kAxisLeft + _kDotSize + 20;

/// 麦点快讯时间轴条目：时间 → 标题 → 摘要 → 展开 / 收起
///
/// - 左侧圆点对应一条快讯，竖线只连接同一日期分组内的条目，分组末条不再向下画线；
/// - 收起态只渲染纯文本摘要，按实际排版判断超过 3 行才显示「展开」；
/// - 接口只返回纯文本摘要，展开后在当前条目内显示完整摘要，不跳转新页面、不发起请求。
class MSXNewsPointFlashItem extends StatelessWidget {
  final MSXNewsPointFlash flash;
  final bool isLastInGroup;
  final bool expanded;
  final VoidCallback onToggle;

  const MSXNewsPointFlashItem({
    super.key,
    required this.flash,
    required this.isLastInGroup,
    required this.expanded,
    required this.onToggle,
  });

  TextStyle _summaryStyle(BuildContext context) => TextStyle(
        color: context.cvColors().textSecond,
        fontSize: 14,
        height: 1.3,
      );

  /// 用实际可用宽度与系统字号排版，判断摘要是否超过收起行数
  bool _exceedsCollapsedLines(BuildContext context, double maxWidth) {
    if (flash.summary.isEmpty) return false;
    final painter = TextPainter(
      text: TextSpan(text: flash.summary, style: _summaryStyle(context)),
      maxLines: kMSXNewsPointFlashCollapsedLines,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: maxWidth);
    final exceeded = painter.didExceedMaxLines;
    painter.dispose();
    return exceeded;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 设计稿圆点为主文字色，竖线为分割线色
    final axisColor = colors.textFirst;

    // 时间轴条目布局：Stack 以右侧内容高度为准，左侧圆点与竖线按定位绘制，
    // 不使用 IntrinsicHeight（LayoutBuilder 不支持固有尺寸测量）
    return Stack(
      children: [
        // 竖线：从圆点下方延伸到条目底部，分组末条不画，时间轴停在最后一个圆点
        if (!isLastInGroup)
          Positioned(
            left: _kAxisLeft + (_kDotSize - 1) / 2,
            top: 15,
            bottom: 0,
            child: Container(width: 1, color: colors.borderSubtle),
          ),
        Positioned(
          left: _kAxisLeft,
          top: 6,
          child: Container(
            width: _kDotSize,
            height: _kDotSize,
            decoration: BoxDecoration(color: axisColor, shape: BoxShape.circle),
          ),
        ),
        Padding(
          // 条目之间间距 40；内容区各元素之间间距 12
          padding:
              const EdgeInsets.only(left: _kContentLeft, right: 16, bottom: 40),
          child: LayoutBuilder(builder: (context, constraints) {
            final showToggle = expanded ||
                _exceedsCollapsedLines(context, constraints.maxWidth);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MSXNewsPointTimeHelper.formatClock(flash.ctime),
                  style: TextStyle(
                      color: colors.textThird, fontSize: 14, height: 1.3),
                ),
                const SizedBox(height: 12),
                Text(
                  flash.title,
                  style: TextStyle(
                    color: colors.textFirst,
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (flash.summary.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: Text(
                      flash.summary,
                      maxLines:
                          expanded ? null : kMSXNewsPointFlashCollapsedLines,
                      overflow: expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: _summaryStyle(context),
                    ),
                  ),
                ],
                if (showToggle) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggle,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          expanded
                              ? context.l10n().news_point_collapse
                              : context.l10n().news_point_expand,
                          style: TextStyle(
                            color: colors.textFirst,
                            fontSize: 14,
                            height: 1.3,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          expanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 12,
                          color: colors.textFirst,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          }),
        ),
      ],
    );
  }
}
