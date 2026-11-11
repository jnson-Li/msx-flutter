import 'package:flutter/widgets.dart';

/// 行情行高，和首页榜单单元格一致。
const double msxRankingRowHeight = 60;

/// 条数不足时，列表区域至少按这么多行占位，把「查看更多」顶到下面。
const int msxRankingMinVisibleRows = 6;

/// 有数据时不再补空白，「查看更多」紧跟列表；
/// 空/加载状态的占位高度由 msx_home_rank_status.dart 自行处理。
double msxRankingListGap(int itemCount) {
  return 0;
}

/// 放在行情行和「查看更多」之间。没有缺口时不占高度。
Widget msxRankingListGapBox(int itemCount) {
  final gap = msxRankingListGap(itemCount);
  if (gap <= 0) {
    return const SizedBox.shrink();
  }
  return SizedBox(height: gap);
}

/// 行数不足 6 时，在列表后面补空白，让「查看更多」落在 6 行高度之下。
Widget msxRankingListWithMinRows({
  required int itemCount,
  required Widget child,
}) {
  final gap = msxRankingListGap(itemCount);
  if (gap <= 0) {
    return child;
  }
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      child,
      SizedBox(height: gap),
    ],
  );
}
