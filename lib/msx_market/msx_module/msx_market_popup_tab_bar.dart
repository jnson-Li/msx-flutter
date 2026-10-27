import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_custom_indicator.dart';

/// 币对弹层顶部 Tab。下划线、字号和间距与合约弹层一致。
class MSXMarketPopupTabBar extends StatelessWidget {
  const MSXMarketPopupTabBar({
    super.key,
    required this.controller,
    required this.tabs,
    this.onTap,
  });

  final TabController controller;
  final List<MSXQuotaItemModel> tabs;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: TabBar(
        tabAlignment: TabAlignment.start,
        indicatorWeight: 0,
        controller: controller,
        isScrollable: true,
        dividerHeight: 0,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        labelColor: context.cvColors().textFirst,
        labelStyle: context.cvColors().textFirst.s16W500,
        unselectedLabelColor: context.cvColors().textThird,
        unselectedLabelStyle: context.cvColors().textThird.s16W500,
        labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        indicator: const MSXSpotCustomIndicator(radius: 1),
        tabs: tabs
            .map(
              (item) => Tab(
                text: _tabName(context, item),
                height: 44,
              ),
            )
            .toList(),
      ),
    );
  }

  /// 自选没有板块名，文案和合约弹层使用同一个收藏标题。
  String _tabName(BuildContext context, MSXQuotaItemModel item) {
    final name = item.name ?? item.i18nNameBuilder?.call(context);
    if (name != null && name.isNotEmpty) {
      return name;
    }
    if (item.id == MSXQuotaItemIdEnum.optional.value) {
      return context.l10n().futures_favorites;
    }
    return '';
  }
}
