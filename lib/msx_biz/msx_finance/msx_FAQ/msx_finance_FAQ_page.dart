import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_list_page.dart.dart';

class MSXFinanceFAQPage extends ConsumerStatefulWidget {
  const MSXFinanceFAQPage({super.key, this.categoryType});

  final MSXJCFinanceCategoryType? categoryType;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceFAQPageState();
}

class MSX_FinanceFAQPageState extends ConsumerState<MSXFinanceFAQPage>
    with SingleTickerProviderStateMixin {
  List<String> get _tabs => [
        // context.l10n().finance_overview,
        context.l10n().finance_saving,
        context.l10n().jc_new_coin_mine,
        // context.l10n().finance_hash_rate,
        // context.l10n().finance_sharkfin,
      ];

  List<MSXJCFinanceCategoryType> get _typeList => [
        // MSXJCFinanceCategoryType.SIMPLE_EARN,
        MSXJCFinanceCategoryType.SAVING,
        MSXJCFinanceCategoryType.STAKING,
        // MSXJCFinanceCategoryType.HASH_RATE,
        // MSXJCFinanceCategoryType.COMBO,
      ];
  late List<Widget> _tabPages;
  int _tabIndex = 0;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final count = _typeList.length;
    _tabPages = [];
    List.generate(count, (index) {
      final page = MSXFinanceFAQListPage(categoryType: _typeList[index]);
      _tabPages.add(page);
    });
    _tabController = TabController(length: count, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _tabIndex = _tabController.index;
      });
    });
    // _tabIndex = _typeList
    //     .indexOf(widget.categoryType ?? MSXJCFinanceCategoryType.SIMPLE_EARN);

    _tabIndex =
        _typeList.indexOf(widget.categoryType ?? MSXJCFinanceCategoryType.SAVING);
    _tabController.index = _tabIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n().recharge_fast_question),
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
                              height: 1, color: context.cvColors().bgThird),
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
          children: _tabPages,
        ));
  }

  Widget _tabBar() {
    return TabBar(
      dividerHeight: 0,
      tabAlignment: TabAlignment.start,
      isScrollable: true,
      controller: _tabController,
      indicatorWeight: 2,
      labelPadding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
      indicatorPadding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
      labelColor: context.cvColors().blackWhiteA80,
      unselectedLabelColor: context.cvColors().blackWhiteA40,
      labelStyle: context.h3().copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: context.h3().copyWith(fontWeight: FontWeight.w600),
      indicator: const MSXJCCustomIndicator(),
      tabs: _tabs.map((e) => Tab(text: e)).toList(),
    );
  }
}
