import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

/// 行情文字 Tab。选中和未选中都是 14 号、字重 500。
/// 传入 [underlined] 时加整行底部分割线，选中项不画短横线。美股和加密货币这一层都加。
class MSXQuotaTextTabBar extends StatelessWidget {
  const MSXQuotaTextTabBar({
    super.key,
    required this.controller,
    required this.labels,
    this.underlined = false,
  });

  final TabController controller;
  final List<String> labels;

  /// 为 true 时在这一行底部加分割线。字号不随这个开关变化。
  final bool underlined;

  @override
  Widget build(BuildContext context) {
    final selectedStyle = context.cvColors().textFirst.s14W500;
    final normalStyle = context.cvColors().textThird.s14W500;
    final tabBar = SizedBox(
      height: 40,
      width: double.infinity,
      child: TabBar(
        controller: controller,
        tabAlignment: TabAlignment.start,
        isScrollable: true,
        dividerHeight: 0,
        indicatorWeight: 0,
        indicator: const BoxDecoration(),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        splashFactory: NoSplash.splashFactory,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        labelColor: context.cvColors().textFirst,
        unselectedLabelColor: context.cvColors().textThird,
        labelStyle: selectedStyle,
        unselectedLabelStyle: normalStyle,
        tabs: [
          // 用固定 Strut 统一基线：Switzer 与回退字体 PingFang 的行度量不同，
          // 纯中文和中英混排的标签不加 Strut 会出现几像素的上下错位。
          for (final label in labels)
            Tab(
              height: 40,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                strutStyle: const StrutStyle(
                  fontFamily: 'Switzer',
                  fontFamilyFallback: ['PingFang SC', 'Roboto'],
                  fontSize: 14,
                  height: 20 / 14,
                  forceStrutHeight: true,
                  leadingDistribution: TextLeadingDistribution.even,
                ),
              ),
            ),
        ],
      ),
    );
    if (!underlined) {
      return tabBar;
    }
    // 美股二级 Tab 只保留整行分割线，选中项下面不画短横线。
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        tabBar,
        const MSXCommonDividerLine(),
      ],
    );
  }
}
