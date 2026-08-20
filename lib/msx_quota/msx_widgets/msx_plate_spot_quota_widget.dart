import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_spot_quota_list.dart';

class MSXPlateSpotQuotaWidget extends StatefulWidget {
  const MSXPlateSpotQuotaWidget(
      {super.key,
      this.canScroll = true,
      this.isPopup = false,
      this.bizType = MSXBizType.spot,
      this.tabIndex = 0,
      this.clickSymbolCallback});

  final bool isPopup;

  final MSXBizType bizType;


  //是否可左右滚动
  final bool canScroll;
  final ValueChanged<Map<String, dynamic>>? clickSymbolCallback;

  final int tabIndex;

  @override
  State<MSXPlateSpotQuotaWidget> createState() => MSX_SpotQuotaState();
}

class MSX_SpotQuotaState extends State<MSXPlateSpotQuotaWidget>
    with SingleTickerProviderStateMixin {
  late MSXQuotaRepo _quotaRepository;

  TabController? _tabController;

  List<MSXPlatesModel>? plateList;

  List<Widget> pages = [];

  List<MSXQuotaItemModel> tabBeanList = [];

  int? _initIndex;
  String? _initPlateId;


  @override
  void initState() {
    super.initState();
    _quotaRepository = MSXQuotaRepo();
    if (widget.isPopup &&
        widget.bizType == MSXBizType.spot &&
        widget.tabIndex == 0) {
      eventBus.onSticky<MSXSpotTabSelectEvent>().listen((event) {
        if (event.thirdTab != null) {
          _initPlateId = event.thirdTab;
        }
      });
    }
    if (!widget.isPopup) {
      eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
        if (event.firstTab != "spot" && event.secondTab != "zone") {
          return;
        }
        if (plateList != null) {
          int? index =
              plateList?.indexWhere((element) => element.id == event.thirdTab);
          if (index != null && index != -1) {
            _tabController?.animateTo(index);
          }
        } else {
          _initPlateId = event.thirdTab;
        }
      });
    }
    _obtainPlateData();
    // FirebaseAnalyticsUtil.logViewItemList(list: FireBaseEventEnum.market_zones.name,
    //     position: FireBaseEventEnum.market_zones.name,items: []);

  }

  @override
  void dispose() {
    super.dispose();
    _tabController?.dispose();
  }

  void _obtainPlateData() {
    _quotaRepository.obtainPlateList().then((value) {
      plateList = value;
      if (plateList != null) {
        _tabController = TabController(length: plateList!.length, vsync: this);
        for (var element in plateList!) {
          if (element.plate != null) {
            tabBeanList.add(MSXQuotaItemModel(name: element.plate, id: element.id));
          }
        }
        pages = List.generate(
            plateList!.length,
            (index) => MSXSpotQuotaList(
                isPopup: widget.isPopup,
                index: index,
                bizType: widget.bizType,
                clickSymbolCallback: widget.clickSymbolCallback,
                tabBean: tabBeanList[index]));
      }
      setState(() {
        _initIndex =
            plateList?.indexWhere((element) => element.id == _initPlateId);
        if (_initIndex != null && _initIndex != -1) {
          _tabController?.animateTo(_initIndex!);
        }
      });
    });
  }

  Widget _obtainRoundRectangle(BuildContext context) {
    return PageViewLifecycleWrapper(
      child: DefaultTabController(
          length: plateList?.length ?? 0,
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(
                    top: 3, left: 20, right: 20, bottom: 7),
                width: MediaQuery.of(context).size.width,
                child: TabBar(
                  dividerHeight: 0,
                  tabAlignment: TabAlignment.start,
                  controller: _tabController,
                  isScrollable: true,
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor:
                  context.cvColors().textSecond,
                  labelPadding: const EdgeInsets.fromLTRB(0, 0, 8, 0),
                  labelStyle: context.font14().copyWith(
                      fontWeight: FontWeight.w500,
                      height: 1
                  ),
                  indicator: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: context.cvColors().bgSecond),
                  unselectedLabelStyle:
                  context.font14().copyWith(fontWeight: FontWeight.w500, height: 1),
                  tabs: plateList!
                      .map((item) => Padding(
                    padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
                    child: Tab(
                      text: item.plate ?? '',
                      height: 36,
                    ),
                  ))
                      .toList(),
                ),
              ),
              SizedBox(
                height: MSXUIConstants.px_1,
              ),
              MSXCommonDividerLine(),
              Expanded(
                  child: PageViewLifecycleWrapper(
                    child: TabBarView(
                      physics: widget.canScroll
                          ? null
                          : const NeverScrollableScrollPhysics(),
                      controller: _tabController,
                      children: pages,
                    ),
                  )),
            ],
          )),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (plateList == null) {
      return Container();
    }
    return ChildPageLifecycleWrapper(
        index: 5,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleFunc,
        child: _obtainRoundRectangle(context));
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
