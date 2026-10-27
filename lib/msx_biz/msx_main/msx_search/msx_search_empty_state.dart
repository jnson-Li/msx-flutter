import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_empty.dart';

/// 首页搜索各分类共用的空结果样式，保持原来的顶部位置。
class MSXSearchEmptyState extends StatelessWidget {
  const MSXSearchEmptyState({super.key});

  static const iconAsset = 'assets/images/empty/search_result.svg';

  @override
  Widget build(BuildContext context) {
    // 仅显示 56px 搜索插画和 12px 次级描述，间距 4px；不展示标题或按钮。
    return Padding(
      padding: const EdgeInsets.only(top: 120),
      child: MSXEmpty(
        type: MSXEmptyType.search,
        iconAsset: iconAsset,
        size: MSXEmptySize.small,
        showTitle: false,
        showButton: false,
        description: context.l10n().no_search_result,
      ),
    );
  }
}
