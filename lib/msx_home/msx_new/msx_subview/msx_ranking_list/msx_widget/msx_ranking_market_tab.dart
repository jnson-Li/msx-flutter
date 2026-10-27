import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';

/// 首页行情二级 Tab。灰色圆角胶囊：高 28，内边距左右 10、上下 5.5，间距 12。
class MSXRankingMarketTab extends StatelessWidget {
  const MSXRankingMarketTab(
      {super.key, required this.controller, required this.nameList});

  final TabController controller;
  final List<String> nameList;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: SizedBox(
        height: 28,
        width: double.infinity,
        child: TabBar(
          dividerHeight: 0,
          indicatorWeight: 0,
          tabAlignment: TabAlignment.start,
          controller: controller,
          isScrollable: true,
          indicatorSize: TabBarIndicatorSize.label,
          indicator: BoxDecoration(
            color: context.cvColors().container,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          labelPadding: const EdgeInsets.only(right: 12),
          labelColor: context.cvColors().textFirst,
          unselectedLabelColor: context.cvColors().textThird,
          labelStyle: context.cvColors().textFirst.s12W400,
          unselectedLabelStyle: context.cvColors().textThird.s12W400,
          tabs: nameList.map(msxQuotaCapsuleTab).toList(),
        ),
      ),
    );
  }
}
