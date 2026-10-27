import 'package:extended_tabs/extended_tabs.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_market/msx_module/msx_quota_capsule_tab.dart';

///自选行情页面
class MSXOptionalQuotaPage extends StatefulWidget {
  const MSXOptionalQuotaPage({
    super.key,
    required this.tabs,
    required this.pages,
    this.bubbleTop = 16,
    this.bubbleBottom = 0,
  });

  final List<Widget> pages;
  final List<MSXQuotaItemModel> tabs;

  /// 气泡离上一行的距离。美股自选保持 16，加密货币贴住文字 Tab。
  final double bubbleTop;

  /// 气泡离表头的距离。加密货币留 8。
  final double bubbleBottom;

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
      if (!_tabController.indexIsChanging &&
          _tabController.index >= 0 &&
          _tabController.index < _tabs.length &&
          _tabs[_tabController.index].id == 'onChain') {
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
      final targetIndex = _tabs.indexWhere((tab) => tab.id == event.secondTab);
      if (targetIndex >= 0 && targetIndex < _tabController.length) {
        _tabController.animateTo(targetIndex);
      }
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
    // 自选行情二级筛选标签栏：选中项使用灰色圆角胶囊背景，严格对齐设计稿
    // 背景 cmpt/container(#F2F4F6)、圆角 999、文字 12 号 Regular、标签间距 12。
    // 加密货币气泡贴住文字 Tab，下面留 8。美股自选仍是上面 16、下面 0。
    return Padding(
      padding: EdgeInsets.only(top: widget.bubbleTop),
      child: Row(
      children: [
        Expanded(
          child: Container(
            height: 28 + widget.bubbleBottom,
            padding: EdgeInsets.only(left: 16, bottom: widget.bubbleBottom),
            color: context.cvColors().bgFirst,
            child: SizedBox(
              height: 28,
              width: double.infinity,
              child: TabBar(
                  dividerHeight: 0,
                  indicatorWeight: 0,
                  tabAlignment: TabAlignment.start,
                  controller: _tabController,
                  isScrollable: true,
                  // 指示器宽度收窄到文字胶囊，高度即 TabBar 高度(28)
                  indicatorSize: TabBarIndicatorSize.label,
                  // 选中态背景：灰色扁平胶囊（设计稿 cmpt/container + 999 圆角）
                  indicator: BoxDecoration(
                    color: context.cvColors().container,
                    borderRadius: const BorderRadius.all(Radius.circular(999)),
                  ),
                  labelColor: context.cvColors().textFirst,
                  labelStyle: context.cvColors().textFirst.s12W400,
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: context.cvColors().textThird.s12W400,
                  // 标签间距 12px（设计稿 gap-12）
                  labelPadding: const EdgeInsets.only(right: 12),
                  tabs: widget.tabs
                      .map((item) => msxQuotaCapsuleTab(
                            (item.i18nNameBuilder?.call(context) ??
                                    item.name) ??
                                '',
                          ))
                      .toList(),
                ),
              ),
            ),
          ),
        IgnorePointer(
          child: SizedBox(height: 28 + widget.bubbleBottom, width: 80),
        ),
      ],
    ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
