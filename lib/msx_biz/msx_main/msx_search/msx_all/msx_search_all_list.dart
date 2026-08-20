import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_all/msx_search_all_header.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_all/msx_search_all_section.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXSearchAllList extends StatefulWidget {
  const MSXSearchAllList({
    super.key,
    required this.sections,
    required this.controller,
  });

  final List<MSXSearchResultSection> sections;
  final TextEditingController controller;

  @override
  State<MSXSearchAllList> createState() => MSX_JuSearchAllListState();
}

class MSX_JuSearchAllListState extends State<MSXSearchAllList> with AutomaticKeepAliveClientMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: MSXSearchAllHeader(controller: widget.controller),
        ),
        for (final section in widget.sections) ...[
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 16),
                Container(
                  height: 48,
                  padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 8),
                  child: Text(
                    section.title,
                    style: context.cvColors().textFirst.s16W500,
                  ),
                ),
              ],
            ),
          ),
          SliverList(
            delegate: section.bizType != MSXBizType.onChain
                ? SliverChildBuilderDelegate(
                    (context, index) {
                      final item = section.items![index];
                      return section.itemBuilder!(context, item);
                    },
                    childCount: section.items!.length,
                  )
                : SliverChildBuilderDelegate(
                    (context, index) {
                      final item = section.chainItems![index];
                      return section.chainItemBuilder!(context, item);
                    },
                    childCount: section.chainItems!.length,
                  ),
          ),
          SliverPadding(
            padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
          ),
        ],
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
