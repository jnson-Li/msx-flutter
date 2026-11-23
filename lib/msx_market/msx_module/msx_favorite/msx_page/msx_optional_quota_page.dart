import 'dart:async';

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
    this.bubbleTop = 8,
    this.bubbleBottom = 0,
    this.mediumCompact = false,
  });

  final List<Widget> pages;
  final List<MSXQuotaItemModel> tabs;

  /// 气泡离上一行分割线的距离。美股和加密货币自选都是 8。
  final double bubbleTop;

  /// 气泡离表头的距离。加密货币留 8。
  final double bubbleBottom;

  /// 美股自选胶囊：字重 500、间距 8。加密货币保持字重 400、间距 12。
  final bool mediumCompact;

  @override
  State<MSXOptionalQuotaPage> createState() => MSXOptionalQuotaPageState();
}

class MSXOptionalQuotaPageState extends State<MSXOptionalQuotaPage>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late List<Widget> _tabPages;
  late List<MSXQuotaItemModel> _tabs;

  late TabController _tabController;
  StreamSubscription<MSXMarketTabSelectEvent>? _marketSubscription;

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
    // 订阅需要在 dispose 中取消：粘性事件会向每个新订阅者回放，
    // 语言切换会重建本页，旧实例若不取消，会对已释放的 TabController 调 animateTo。
    _marketSubscription =
        eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      // 事件异步送达，页面可能已经销毁。
      if (!mounted) {
        return;
      }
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
  void dispose() {
    _marketSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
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
    // 选中项灰色圆角胶囊。加密货币字重 400、间距 12；美股 mediumCompact 为字重 500、间距 8。
    // 加密货币气泡上面 8、下面 8。美股自选上面 8、下面 0。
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
                  labelStyle: widget.mediumCompact
                      ? context.cvColors().textFirst.s12W500
                      : context.cvColors().textFirst.s12W400,
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: widget.mediumCompact
                      ? context.cvColors().textThird.s12W500
                      : context.cvColors().textThird.s12W400,
                  labelPadding:
                      EdgeInsets.only(right: widget.mediumCompact ? 8 : 12),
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
