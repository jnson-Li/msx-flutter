import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_shark_fin_histroy_list_page.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSharkFinHistoryPage extends ConsumerStatefulWidget {
  const MSXSharkFinHistoryPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_SharkFinHistoryPageState();
}

class MSX_SharkFinHistoryPageState extends ConsumerState<MSXSharkFinHistoryPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<String> get _tabs => [
        context.l10n().ongoing,
        context.l10n().ended,
      ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {

    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n().finance_sharkfin),
        actions: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: InkWell(
                  onTap: () {
                    context.push(MSXFinanceRouters.financeOrderPage);
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceIconRecord,
                    colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0).copyWith(right: 16),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MSXPerformancePageRoute(builder: (context) => const MSXFinanceFAQPage(categoryType: MSXJCFinanceCategoryType.COMBO)),
                    );
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceIconHelp,
                    colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        onPanDown: (_) {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: _body(),
      ),
    );
  }

  Widget _body() {
    return NestedScrollView(
        floatHeaderSlivers: true,
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          // 返回一个 Sliver 数组给外部可滚动组件。
          return [
            // _tabBar(),
            SliverPersistentHeader(
              pinned: true,
              delegate: MSXStickyWidgetDelegate(
                child: PreferredSize(
                    preferredSize: const Size.fromHeight(32),
                    child: Container(
                      padding: const EdgeInsets.only(left: 8),
                      color: context.cvColors().bgFirst,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 30,
                            child: Row(
                              children: [Expanded(child: _tabBar())],
                            ),
                          ),
                          Container(
                              height: 1,
                              color: context.cvColors().bgThird),
                        ],
                      ),
                    )),
              ),
            ),
          ];
        },
        body: TabBarView(
          // physics: const NeverScrollableScrollPhysics(),
          controller: _tabController,
          children: const [
            MSXSharkFinHistoryListPage(status: MSXJCNewCoinMineType.ONGOING),
            MSXSharkFinHistoryListPage(status: MSXJCNewCoinMineType.CLOSED),
          ],
        ));
  }

  Widget _tabBar() {
    return TabBar(
      isScrollable: true,
      controller: _tabController,
      indicatorWeight: 2,
      labelPadding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      indicatorPadding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
      labelColor: context.cvColors().blackWhiteA80,
      unselectedLabelColor: context.cvColors().blackWhiteA40,
      labelStyle: context.h3().copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: context.h3().copyWith(fontWeight: FontWeight.w600),
      tabs: _tabs.map((e) => Tab(text: e)).toList(),
    );
  }
}