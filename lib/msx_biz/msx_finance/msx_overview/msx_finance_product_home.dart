import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_tab_controller.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_pledge_mine_home_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_tab_controller.dart';

class MSXFinanceProductHomePage extends StatefulWidget {
  const MSXFinanceProductHomePage({Key? key}) : super(key: key);

  @override
  State<MSXFinanceProductHomePage> createState() => MSX_FinanceProductHomePageState();
}

class MSX_FinanceProductHomePageState extends State<MSXFinanceProductHomePage> {
  final MSXFinanceTabControl jcTabControl = MSXFinanceTabControl();

  int tabIndex = 0;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().finance_management,
        actions: [
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: InkWell(
                  onTap: () {
                    if (MSXUserInfoManager().isLogin() == false) {
                      pushToLogin();
                      return;
                    }
                    context.push(MSXFinanceRouters.financeOrderListPage(tabIndex));
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceTaskSquareNew,
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0).copyWith(right: 16),
                child: InkWell(
                  onTap: () {
                    MSXJCFinanceCategoryType type =
                        tabIndex == 0 ? MSXJCFinanceCategoryType.SAVING : MSXJCFinanceCategoryType.STAKING;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => MSXFinanceFAQPage(
                                categoryType: type,
                              )),
                    );
                  },
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxFinanceQuestionMarkNew,
                    colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    List<String> tabs = []; //tab指示器
    List<Widget> bodyList = []; //tab指示器下面的内容Widget

    tabs.add(context.l10n().finance_saving);
    tabs.add(context.l10n().jc_new_coin_mine);

    bodyList.add(const MSXFinanceSavingsPage());
    bodyList.add(const MSXJCPledgeMineHomePage(
      index: 0,
    ));
    return ChildPageLifecycleWrapper(
      index: bodyList.length,
      wantKeepAlive: true,
      onLifecycleEvent: (event) {
        if (event == LifecycleEvent.invisible || event == LifecycleEvent.inactive) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
      },
      child: GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: Column(
          children: [
            Expanded(
                child: Container(
              color: context.cvColors().bgFirst,
              child: PageViewLifecycleWrapper(
                child: MSXFinanceTabController(
                  titles: tabs,
                  control: jcTabControl,
                  marginTop: 14,
                  tabPages: bodyList,
                  callback: (index) {
                    tabIndex = index;
                  },
                  normalCallback: (index) {
                    tabIndex = index;
                  },
                ),
              ),
            ))
          ],
        ),
      ),
    );
  }
}
