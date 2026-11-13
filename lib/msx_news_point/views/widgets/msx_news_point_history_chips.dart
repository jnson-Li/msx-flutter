import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 最近搜索胶囊区：默认展示前 9 条，超出 9 条时展示展开箭头，点击展开全部（历史最多 20 条）
class MSXNewsPointHistoryChips extends StatefulWidget {
  /// 展开 / 收起按钮，供单测定位
  static const toggleKey = Key('news_point_history_chips_toggle');

  /// 默认折叠展示的条数
  static const int defaultVisibleCount = 9;

  final List<String> keywords;
  final ValueChanged<String> onTap;

  const MSXNewsPointHistoryChips({
    super.key,
    required this.keywords,
    required this.onTap,
  });

  @override
  State<MSXNewsPointHistoryChips> createState() =>
      _MSXNewsPointHistoryChipsState();
}

class _MSXNewsPointHistoryChipsState extends State<MSXNewsPointHistoryChips> {
  static const double _spacing = 12;
  static const double _chipHeight = 32;
  static const double _horizontalPadding = 12;
  static const double _chipMaxWidth = 160;

  bool _expanded = false;

  TextStyle _textStyle(BuildContext context) => TextStyle(
        color: context.cvColors().textFirst,
        fontSize: 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
      );

  @override
  Widget build(BuildContext context) {
    final keywords = widget.keywords;
    final hasOverflow =
        keywords.length > MSXNewsPointHistoryChips.defaultVisibleCount;
    final visible = _expanded || !hasOverflow
        ? keywords
        : keywords.take(MSXNewsPointHistoryChips.defaultVisibleCount);

    return Wrap(
      spacing: _spacing,
      runSpacing: _spacing,
      children: [
        for (final keyword in visible) _chip(context, keyword),
        if (hasOverflow) _arrow(context),
      ],
    );
  }

  Widget _chip(BuildContext context, String keyword) {
    final colors = context.cvColors();
    return GestureDetector(
      onTap: () => widget.onTap(keyword),
      // 胶囊宽度随文字收缩（左右各 12），超长关键词截断到最大宽度；
      // 不能给 Container 设 alignment，否则在 Wrap 中会撑满到最大宽度
      child: Container(
        height: _chipHeight,
        constraints: const BoxConstraints(maxWidth: _chipMaxWidth),
        padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
        decoration: BoxDecoration(
          color: colors.btnSoft,
          borderRadius: BorderRadius.circular(_chipHeight / 2),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            keyword,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _textStyle(context),
          ),
        ),
      ),
    );
  }

  /// 展开 / 收起箭头：与胶囊等高的圆形按钮
  Widget _arrow(BuildContext context) {
    final colors = context.cvColors();
    return GestureDetector(
      key: MSXNewsPointHistoryChips.toggleKey,
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        width: _chipHeight,
        height: _chipHeight,
        decoration:
            BoxDecoration(color: colors.btnSoft, shape: BoxShape.circle),
        child: Icon(
          _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
          size: 14,
          color: colors.textFirst,
        ),
      ),
    );
  }
}
