import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_quota/msx_quota_utils.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXSpotQuota extends StatefulWidget {
  const MSXSpotQuota(
      {super.key,
      required this.tabs,
      required this.pages,
      this.bizType,
      this.initIndex = 0,
      this.canScroll = true,
      required this.index,
      this.isPopup = false,
      this.isAlts = false,
      this.roundRectangle = false,
      this.indexChangeBlock,
      this.animateDuration,
      this.fWeight,
      this.isShowBottomLine = true,
      this.isShowindicator = true,
      this.showSizeBox = true,
      this.fontSize=14,
      this.unselectedLabelColor=null,
      this.isShowTabBottomWhite = true
      });

  final MSXBizType? bizType;

  final FontWeight? fWeight;
  final List<MSXQuotaItemModel> tabs;
  final List<Widget> pages;

  //一开始展示的和选择的角标
  final int initIndex;

  //是否可左右滚动
  final bool canScroll;

  // 是否是alts子模块
  final bool isAlts;

  //是否是圆角方形的tab
  final bool roundRectangle;

  //
  final Duration? animateDuration;

  final int index;
  //字体大小
  final double fontSize;

  //是否是侧边栏
  final bool isPopup;

  //TabBar的下划线
  final bool isShowBottomLine;

  //是否显示指示器
  final bool isShowindicator;
  //未选中的颜色
  final Color? unselectedLabelColor;

  ///
  final ValueChanged<int>? indexChangeBlock;

  final bool isShowTabBottomWhite;
  final bool showSizeBox;

  @override
  State<MSXSpotQuota> createState() => MSXSpotQuotaState();
}

class MSXSpotQuotaState extends State<MSXSpotQuota>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.tabs.length, vsync: this);
    _tabController.addListener(() {
      widget.indexChangeBlock?.call(_tabController.index);
    });
    if (!widget.isPopup && !widget.isAlts) {
      //浮窗和 alts 不接受路由跳转
      eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
        logger.d("MSXMarketTabSelectEvent 路由通知 ${event.secondTab}");
        if (event.firstTab != "spot") {
          return;
        }
        setState(() {
          int index = 0;
          if (event.secondTab == "zone") {
            index = 6;
          } else {
            index = widget.tabs.indexWhere((element) =>
                element.name != null &&
                element.name!
                    .toUpperCase()
                    .startsWith(event.secondTab?.toUpperCase() ?? "", 0));
          }
          if (index != -1) {
            _tabController.animateTo(index);
          }
        });
      });
    }
    if (widget.isPopup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (MSXSymbolCallbackModel().getSpotTabSelectEvent() != null) {
          int index = 0;
          if (MSXSymbolCallbackModel().getSpotTabSelectEvent()?.secondTab ==
              "plate") {
            index = 7;
          } else if (MSXSymbolCallbackModel().getSpotTabSelectEvent()?.secondTab ==
              "zone") {
            index = 6;
          } else {
            index = widget.tabs.indexWhere((element) =>
                element.name != null &&
                element.name!.toUpperCase().startsWith(
                    MSXSymbolCallbackModel()
                            .getSpotTabSelectEvent()
                            ?.secondTab
                            ?.toUpperCase() ??
                        "",
                    0));
          }
          if (index != -1) {
            _tabController.animateTo(index);
          }
          MSXSymbolCallbackModel().setSpotTabSelectEvent(null);
        } else {
          _tabController.animateTo(widget.initIndex,
              duration: widget.animateDuration);
        }
      });
    }
  }

  @override
  void dispose() {
    super.dispose();
    _tabController.dispose();
  }

  Widget _obtainRoundRectangle(BuildContext context) {
    return PageViewLifecycleWrapper(
      child: DefaultTabController(
          length: widget.tabs.length,
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, left: 20, right: 16),
                width: MediaQuery.of(context).size.width,
                child: TabBar(
                  dividerHeight: 0,
                  tabAlignment: TabAlignment.start,
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor:
                  context.cvColors().textDisable,
                  labelStyle:
                  context.font14().copyWith(fontWeight: FontWeight.w500, height: 1),
                  labelPadding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
                  indicator: const MSXJCCustomIndicator(),
                  tabs: widget.tabs
                      .map((item) => Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                    child: Tab(
                      text: item.name ?? '',
                      height: 36,
                    ),
                  ))
                      .toList(),
                ),
              ),
              const SizedBox(
                height: 1,
              ),
              const MSXCommonDividerLine(),
              Expanded(
                  child: TabBarView(
                    physics: widget.canScroll
                        ? null
                        : const NeverScrollableScrollPhysics(),
                    controller: _tabController,
                    children: widget.pages,
                  )),
            ],
          )),
    );
  }


  Widget _obtainBody(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        // borderRadius: const BorderRadius.only(
        //     topLeft: Radius.circular(20), topRight: Radius.circular(20))
      ),
      child: PageViewLifecycleWrapper(
        child: DefaultTabController(
            length: widget.tabs.length,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(left: MSXUIConstants.px_20),
                  width: MediaQuery.of(context).size.width,
                  child: TabBar(
                    dividerHeight: 0,
                    tabAlignment: TabAlignment.start,
                    controller: _tabController,
                    isScrollable: true,
                    indicator: widget.isShowindicator
                        ? const MSXJCCustomIndicator()
                        : const MSXJCCustomIndicator(indHeight: 0, indWidth: 0),
                    indicatorWeight: 0,
                    indicatorPadding: const EdgeInsets.only(bottom: 1),
                    labelPadding:
                    const EdgeInsets.fromLTRB(0, 0, MSXUIConstants.px_16, 0),
                    labelStyle: context.font14().copyWith(
                        fontSize: widget.fontSize,
                        fontWeight: widget.fWeight ??MSXFontWeightXT.w500,
                        height: 1,
                        color: context.cvColors().textFirst),
                    unselectedLabelStyle: context.font14().copyWith(
                        fontSize: widget.fontSize,
                        fontWeight: widget.fWeight ?? FontWeight.w500,
                        height: 1,
                        color: widget.unselectedLabelColor??context.cvColors().textSecond),
                    tabs: widget.tabs
                        .map((item) => Tab(
                      text: item.name,
                      height: 36,
                    ))
                        .toList(),
                  ),
                ),
                Visibility(
                  visible: widget.showSizeBox,
                  child: const SizedBox(
                    height:0.3,
                  ),
                ),
                widget.isShowBottomLine ? const Padding(
                  padding: EdgeInsets.only(top: 1.0),
                  child: MSXCommonDividerLine(),
                ) : Container(),
                Visibility(
                    visible: widget.showSizeBox,
                    child: const SizedBox(
                      height: MSXUIConstants.px_5,
                    )),
                const SizedBox(
                  height: 0.3,
                ),
                //widget.isShowBottomLine ? MSXCommonDividerLine() : Container(),
                widget.isShowTabBottomWhite
                    ? const SizedBox(height: MSXUIConstants.px_5)
                    : Container(),
                Expanded(
                    child: TabBarView(
                      physics: widget.canScroll
                          ? null
                          : const NeverScrollableScrollPhysics(),
                      controller: _tabController,
                      children: widget.pages,
                    )),
              ],
            )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
        index: widget.index,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleFunc,
        child: widget.roundRectangle
            ? _obtainRoundRectangle(context)
            : _obtainBody(context));
  }

  void _onLifecycleFunc(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
