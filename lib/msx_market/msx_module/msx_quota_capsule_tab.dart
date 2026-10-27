import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 行情二级、三级灰色圆角胶囊：高 28，内边距左右 10、上下 5.5。
Tab msxQuotaCapsuleTab(String label) {
  return Tab(
    height: 28,
    child: Container(
      height: 28,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
      child: Text(label),
    ),
  );
}

/// 行情页板块胶囊条。默认上方 8、下方 0，字重 400、间距 12。
/// 美股传入 [mediumCompact]：字重 500、间距 8。加密货币保持默认。
Widget msxQuotaCapsuleTabBar({
  required BuildContext context,
  required TabController controller,
  required List<String> labels,
  ValueChanged<int>? onTap,
  double top = 8,
  double bottom = 0,
  bool mediumCompact = false,
}) {
  final selectedStyle = mediumCompact
      ? context.cvColors().textFirst.s12W500
      : context.cvColors().textFirst.s12W400;
  final normalStyle = mediumCompact
      ? context.cvColors().textThird.s12W500
      : context.cvColors().textThird.s12W400;
  return Container(
    height: 28 + top + bottom,
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(16, top, 16, bottom),
    color: context.cvColors().bgFirst,
    child: SizedBox(
      height: 28,
      width: double.infinity,
      child: TabBar(
        dividerHeight: 0,
        indicatorWeight: 0,
        tabAlignment: TabAlignment.start,
        controller: controller,
        isScrollable: true,
        onTap: onTap,
        indicatorSize: TabBarIndicatorSize.label,
        indicator: BoxDecoration(
          color: context.cvColors().container,
          borderRadius: const BorderRadius.all(Radius.circular(999)),
        ),
        labelColor: context.cvColors().textFirst,
        labelStyle: selectedStyle,
        unselectedLabelColor: context.cvColors().textThird,
        unselectedLabelStyle: normalStyle,
        labelPadding: EdgeInsets.only(right: mediumCompact ? 8 : 12),
        tabs: labels.map(msxQuotaCapsuleTab).toList(),
      ),
    ),
  );
}
