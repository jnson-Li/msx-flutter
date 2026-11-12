import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 麦点区块标题行：左侧区块名，右侧可选「More ›」入口
/// 顶部 40 为区块之间（及 Hero 与首个区块之间）的留白，底部 16 为标题与区块内容的间距
class MSXNewsPointSectionHeader extends StatelessWidget {
  final String title;

  /// 为空时不展示 More（如缺少分类 ID 无法跳转）
  final VoidCallback? onMore;

  const MSXNewsPointSectionHeader({
    super.key,
    required this.title,
    this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final more = onMore;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.textFirst,
                fontSize: 20,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (more != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: more,
              child: Row(
                children: [
                  Text(
                    context.l10n().news_point_more,
                    style: TextStyle(
                        color: colors.textSecond, fontSize: 14, height: 1.3),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 16, color: colors.textFirst),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
