import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/logger.dart';

///自选行情页面
class MSXOptionalQuotaPage extends StatefulWidget {
  const MSXOptionalQuotaPage({
    super.key,
    required this.tabs,
    required this.pages,
  });

  final List<Widget> pages;
  final List<MSXQuotaItemModel> tabs;

  @override
  State<MSXOptionalQuotaPage> createState() => MSXOptionalQuotaPageState();
}

class MSXOptionalQuotaPageState extends State<MSXOptionalQuotaPage>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late List<Widget> _tabPages;
  late List<MSXQuotaItemModel> _tabs;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();

    _onInit();
    _onListen();
  }

  void _onInit() {
    _tabs = widget.tabs;
    _tabPages = widget.pages;
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _tabController.index == 2) {
        eventBus.fire(MSXOnChainFavLoadEvent());
      }
    });
  }

  void _onListen() {
    eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      logger.d("MSXMarketTabSelectEvent 路由通知 ${event.secondTab}");
      if (event.firstTab != "quota") {
        return;
      }
      setState(() {
        if (event.secondTab == "spot") {
          _tabController.animateTo(0);
        } else if (event.secondTab == "futures") {
          _tabController.animateTo(1);
        } else if (event.secondTab == "stocks") {
          _tabController.animateTo(2);
        } else if (event.secondTab == "onChain") {
          _tabController.animateTo(3);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return _obtainBody(context);
  }

  Widget _obtainBody(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: context.cvColors().bgFirst),
      child: DefaultTabController(
        length: _tabs.length,
        child: Stack(
          children: [
            ExtendedTabBarView(
              controller: _tabController,
              children: _tabPages,
            ),
            _createTabBar(),
          ],
        ),
      ),
    );
  }

  Widget _createTabBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            color: context.cvColors().bgFirst,
            child: TabBar(
              indicatorWeight: 0,
              tabAlignment: TabAlignment.start,
              controller: _tabController,
              isScrollable: true,
              indicator: UnderlineTabIndicator(borderSide: BorderSide.none),
              labelColor: context.cvColors().textFirst,
              labelStyle: context.cvColors().textFirst.s14W500,
              unselectedLabelColor: context.cvColors().textThird,
              unselectedLabelStyle: context.cvColors().textThird.s14W500,
              labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              tabs: widget.tabs.map((item) {
                return Tab(
                  text: item.i18nNameBuilder?.call(context) ?? item.name,
                  // height: 25,
                );
              }).toList(),
            ),
          ),
        ),
        IgnorePointer(child: Container(height: 40, width: 80)),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
