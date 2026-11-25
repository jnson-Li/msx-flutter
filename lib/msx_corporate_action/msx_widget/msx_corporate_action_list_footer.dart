import 'package:flutter/widgets.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

/// 公司行动列表的上拉加载底部。
///
/// 只在「正在加载下一页」时显示 Logo loading，不带任何文案；
/// 空闲、没有更多、加载失败时不占高度也不显示内容，列表滑到底就是底，
/// 不出现「没有更多」之类的提示。
class MSXCorporateActionListFooter extends StatelessWidget {
  const MSXCorporateActionListFooter({super.key});

  /// 加载中占位高度：Logo 28 + 上下各 12 留白
  static const double height = 52;

  /// Logo 尺寸
  static const double indicatorSize = 28;

  static const loadingKey = ValueKey('corporate_action_list_footer_loading');

  @override
  Widget build(BuildContext context) {
    return CustomFooter(
      // 只在加载中占位，其余状态高度为 0，不会留下空白
      loadStyle: LoadStyle.ShowWhenLoading,
      height: height,
      builder: (context, mode) {
        if (mode != LoadStatus.loading) return const SizedBox.shrink();
        return const SizedBox(
          key: loadingKey,
          height: height,
          child: Center(
            child: MSXLogoLoadingIndicator(size: indicatorSize),
          ),
        );
      },
    );
  }
}
