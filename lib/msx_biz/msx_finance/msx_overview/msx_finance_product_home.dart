import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_page.dart';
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
  const MSXFinanceProductHomePage({Key? key, this.savingsPageOverride}) : super(key: key);

  /// 测试时隔离理财宝内部的网络与原生存储，仍挂载真实产品页及 Tab 生命周期。
  final Widget? savingsPageOverride;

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
                    Navigator.push(
                      context,
                      MSXPerformancePageRoute(
                          builder: (context) => const MSXFinanceFAQPage(
                                categoryType: MSXJCFinanceCategoryType.SAVING,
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
    // 质押赚币已停用，产品页仅保留理财宝，订单与 FAQ 沿用理财宝分类。
    bodyList.add(widget.savingsPageOverride ?? const MSXFinanceSavingsPage());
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
