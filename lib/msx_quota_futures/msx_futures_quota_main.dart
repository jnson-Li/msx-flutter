import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_quota_futures/msx_controller/msx_futures_type_select_controller.dart';
import 'package:msx/msx_quota_futures/msx_dialog/msx_futures_type_select_dialog.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';

import 'package:msx/msx_quota_futures/msx_final_data.dart';
import 'package:msx/generated/jc_assets.dart';

///合约行情主页面
class MSXFuturesQuotaMain extends StatefulWidget {
  const MSXFuturesQuotaMain(
      {super.key,
      required this.tabs,
      required this.controller,
      required this.pages});

  final List<String> tabs;
  final List<Widget> pages;

  final MSXFuturesTypeSelectController controller;

  @override
  State<MSXFuturesQuotaMain> createState() => MSXFuturesQuotaMainState();
}

class MSXFuturesQuotaMainState extends State<MSXFuturesQuotaMain>
    with SingleTickerProviderStateMixin {
  //全部，交割，永续
  int popupItem = 0;

  //用于切换箭头的图片
  bool isPopupShowing = false;

  late List<Widget> _tabPages;

  late TabController _tabController;

  late GlobalKey _typeKey;

  @override
  void initState() {
    super.initState();
    _typeKey = GlobalKey();
    _tabPages = widget.pages;
    _tabController = TabController(length: widget.tabs.length, vsync: this);
    eventBus.onSticky<MSXMarketTabSelectEvent>().listen((event) {
      logger.d("MSXMarketTabSelectEvent 路由通知 ${event.firstTab}");
      if (event.firstTab == "futures") {
        if (event.secondTab == "usd-m") {
          _tabController.animateTo(0);
        } else if (event.secondTab == "coin-m") {
          _tabController.animateTo(1);
        }
      }
    });
  }

  Widget _obtainBody(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        // borderRadius: const BorderRadius.only(
        //     topLeft: Radius.circular(20), topRight: Radius.circular(20))
      ),
      child: DefaultTabController(
          length: widget.tabs.length,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      // margin: const EdgeInsets.only(top: 6, left: 8),
                      child: TabBar(
                        dividerHeight: 0,
                        tabAlignment: TabAlignment.start,
                        controller: _tabController,
                        isScrollable: true,
                        // indicatorWeight: 2,
                        // indicator: BoxDecoration(),
                        indicator: MSXJCCustomIndicator(),
                        labelColor: context.cvColors().textFirst,
                        // unselectedLabelColor:
                        //     context.cvColors().blackWhiteA40,
                        labelPadding: const EdgeInsets.fromLTRB(
                            MSXUIConstants.px_20, 0, 0, 0),
                        labelStyle: context.font14().copyWith(
                            fontWeight: FontWeight.w500, height: 1
                        ),
                        unselectedLabelStyle: context.font14().copyWith(
                            fontWeight: FontWeight.w500, height: 1
                        ),
                        tabs: widget.tabs
                            .map((item) => Tab(
                          text: item,
                          height: 36,
                        ))
                            .toList(),
                      ),
                    ),
                  ),
                  InkWell(
                      onTap: () {
                        setState(() {
                          isPopupShowing = true;
                        });
                        //弹出选择全部，交割，永续，的选择弹窗
                        showFuturesTypeItemSelectedDialog(
                            context: context,
                            defaultItem: popupItem,
                            top: (_typeKey.globalPaintBounds?.bottom ?? 0) +
                                3)
                            .then((value) {
                          setState(() {
                            isPopupShowing = false;
                          });
                          if (value == null) {
                            return;
                          }
                          setState(() {
                            popupItem = value['item'];
                          });
                          MSXFinalData.currentIndex = popupItem;
                          //调用子组件方法刷新列表
                          widget.controller.select(popupItem);
                        });
                      },
                      child: Container(
                        key: _typeKey,
                        // margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        height: 36,
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              popupItem == 0
                                  ? context.l10n().all //全部
                                  : popupItem == 1
                                  ? context
                                  .l10n()
                                  .flutter_futures_contract_swap //'永续'
                                  : context
                                  .l10n()
                                  .flutter_futures_contract_delivery, //'交割',
                              style: context.font12().copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: context
                                      .cvColors()
                                      .textSecond),
                            ),
                            const SizedBox(
                              width: 4,
                            ),
                            SvgPicture.asset(
                                context.asset(
                                    isPopupShowing
                                        ? MsximageAsset.assetSvgMsxIconsCommonArrowUp
                                        : MsximageAsset.assetSvgMsxIconsCommonArrowDown,
                                    noDark: true),
                                colorFilter: ColorFilter.mode(
                                    context.cvColors().textSecond,
                                    BlendMode.srcIn))
                          ],
                        ),
                      ))
                ],
              ),
              SizedBox(
                height: MSXUIConstants.px_1,
              ),
              MSXCommonDividerLine(),
              Expanded(
                  child: PageViewLifecycleWrapper(
                    child: TabBarView(
                      controller: _tabController,
                      children: _tabPages,
                    ),
                  )),
            ],
          )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
        index: 2,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleFunc,
        child: _obtainBody(context));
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
