import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_chain_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_stock_page.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_contract_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_overview_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_page.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_tab_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_controller_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_fund_page.dart';

import '../../../msx_apis/msx_config/msx_currency_config_repository.dart';

class MSXWalletMainPage extends StatefulWidget {
  const MSXWalletMainPage({Key? key}) : super(key: key);

  @override
  State<MSXWalletMainPage> createState() => MSXWalletMainPageState();
}

class MSXWalletMainPageState extends State<MSXWalletMainPage> {
  final MSXJCTabControl jcTabControl = MSXJCTabControl();

  @override
  void initState() {
    super.initState();
    MSXWalletControllerManager.lazyController();
    eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin) {
        MSXWalletControllerManager.exitLoginRefreshState();
      }
    });
    eventBus.onSticky<MSXFinanceTabSelectEvent>().listen((event) {
      final tab = MSXWalletTabHelper.fromFinanceEventType(event.type);
      if (tab != null) {
        final index = MSXWalletTabHelper.indexOf(tab);
        if (index >= 0) {
          jcTabControl.animateTo(index);
        }
      }
    });

    jcTabControl.addListener(() {
      if (jcTabControl.index == 3) {
        // 理财模块申购成功之后，跳转过来不进入费率页面
        // pushToRateDiscount();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    List<String> tabs = []; //tab指示器
    List<Widget> bodyList = []; //tab指示器下面的内容Widget

    tabs.add(context.l10n().wallet_overview);
    tabs.add(context.l10n().wallet_spot);
    bodyList.add(MSXWalletOverviewPage(tabControl: jcTabControl));
    bodyList.add(const MSXWalletSpotPage());
    if (Global.channelConfigModel?.appConfig?.hideFutures == false) {
      tabs.add(context.l10n().wallet_contract);
      bodyList.add(const MSXWalletContractPage());
    }

    //股票
    if (Global.channelConfigModel?.appConfig?.hideStock == false){
      tabs.add(context.l10n().home_stocks);
      bodyList.add(const MSXWalletStockPage());
    }
    //理财
    if (Global.channelConfigModel?.appConfig?.hideWealthManagement == false){
      tabs.add(context.l10n().wallet_financial);
      bodyList.add(const MSXWalletFinancialPage());
    }
    //online
    if (Global.channelConfigModel?.appConfig?.hideOnChain == false){
      tabs.add(context.l10n().on_chain_title_simple);
      bodyList.add(const MSXWalletChainPage());
    }
    //资金
    if (Global.channelConfigModel?.appConfig?.showFunds == true){
      tabs.add(context.l10n().wallet_b_jupay_account_f);
      bodyList.add(const MSXWalletFundHomePage());
    }

    return ChildPageLifecycleWrapper(
      index: 4,
      wantKeepAlive: true,
      onLifecycleEvent: (event) {

        if (event == LifecycleEvent.invisible ||
            event == LifecycleEvent.inactive) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
        if (!MSXUserInfoManager().isLogin() && event == LifecycleEvent.invisible) {
          // 如果token失效，回到首页
          context.go("/");
          eventBus.fire(MSXHomeTabSelectEvent(), sticky: true);
        }
        if (event == LifecycleEvent.visible) {
          if (!MSXUserInfoManager().isLogin()) {
            pushToLogin();
            context.go("/");
            eventBus.fire(MSXHomeTabSelectEvent(), sticky: true);
            return;
          }
          try {
            MSXCurrencyConfigRepository().updateCurrencyConfig();
          } catch (e) {}
        }
      },
      child: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Container(
            margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
            color: context.cvColors().bgFirst,
            child: PageViewLifecycleWrapper(
              child: MSXJCTabController(
                  titles: tabs,
                  canScroll: true,
                  control: jcTabControl,
                  marginTop: 6,
                  tabPages: bodyList,
                  fontWeiget: FontWeight.w600,
                  isShowLine: true,
                  normalCallback: (index) {
                    MSXWalletControllerManager.refreshPageState(index);
                  }, callback: (int ) {  },),
            ),
          )),
    );
  }

}
