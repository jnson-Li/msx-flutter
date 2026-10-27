import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 行情页文字 Tab。总览、自选、币币现货这一层只靠字色区分选中，不画下划线。
class MSXQuotaTextTabBar extends StatelessWidget {
  const MSXQuotaTextTabBar({
    super.key,
    required this.controller,
    required this.labels,
  });

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      width: double.infinity,
      child: TabBar(
        controller: controller,
        tabAlignment: TabAlignment.start,
        isScrollable: true,
        dividerHeight: 0,
        indicatorWeight: 0,
        indicator: const BoxDecoration(),
        // 行高已经是 40。再加上下内边距会把文字顶出这一行，调试条纹看起来像一层阴影。
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        splashFactory: NoSplash.splashFactory,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        labelColor: context.cvColors().textFirst,
        unselectedLabelColor: context.cvColors().textThird,
        labelStyle: context.cvColors().textFirst.s16W500,
        unselectedLabelStyle: context.cvColors().textThird.s16W500,
        tabs: [
          for (final label in labels) Tab(text: label, height: 40),
        ],
      ),
    );
  }
}
