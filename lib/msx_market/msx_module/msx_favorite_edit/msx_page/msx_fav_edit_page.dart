import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_favorite_edit/msx_widget/msx_fav_edit_list.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

///编辑自选的页面
class MSXFavEditPage extends StatefulWidget {
  const MSXFavEditPage({super.key, required this.initIndex});

  /// 初始索引
  final int initIndex;

  @override
  State<MSXFavEditPage> createState() => MSX_FavEditPageState();
}

class MSX_FavEditPageState extends State<MSXFavEditPage>
    with SingleTickerProviderStateMixin {
  /// tabBar控制器
  late TabController _tabController;

  /// tab标题
  late List<String> titleList;

  /// tab列表页
  final List<Widget> _tabPages = [];

  /// 初始索引
  late int tabIndex;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 2,
      initialIndex: widget.initIndex,
      vsync: this,
    );

    _tabPages.addAll([
      MSXFavEditList(bizType: MSXBizType.spot),
      //MSXFavEditList(bizType: MSXBizType.futures),
      // MSXFavEditList(bizType: MSXBizType.onChain)
    ]);
  }

  @override
  Widget build(BuildContext context) {
    titleList = [
      context.l10n().flutter_spot,
      //context.l10n().flutter_futures,
      // context.l10n().on_chain_title_simple,
    ];
    return _obtainBody();
  }

  Widget _obtainBody() {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().edit_optional),
      body: _obtainTab(),
    );
  }

  Widget _obtainTab() {
    return DefaultTabController(
      length: titleList.length,
      child: Column(
        children: [
          Container(
            height: 40,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(
              left: MSXUIConstants.px_16,
              right: MSXUIConstants.px_16,
            ),
            child: TabBar(
              indicatorWeight: 0,
              dividerHeight: 0,
              tabAlignment: TabAlignment.start,
              controller: _tabController,
              isScrollable: true,
              indicator: MSXJCCustomIndicator(radius: 1),
              labelColor: context.cvColors().textFirst,
              labelStyle: context.cvColors().textFirst.s16W600,
              unselectedLabelColor: context.cvColors().textThird,
              unselectedLabelStyle: context.cvColors().textThird.s16W600,
              labelPadding: EdgeInsets.fromLTRB(0, 8, 16, 7),
              tabs: titleList.map((item) {
                return Tab(text: item);
              }).toList(),
            ),
          ),
          const SizedBox(height: 1),
          Divider(color: context.cvColors().borderSubtle, height: 0.5),
          Expanded(
            child: PageViewLifecycleWrapper(
              child: TabBarView(
                controller: _tabController,
                children: _tabPages,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
