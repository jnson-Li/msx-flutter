import 'package:msx/msx_performance/msx_performance_page_route.dart';

import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_cloud_power_list.dart';
import 'package:msx/generated/jc_assets.dart';


class MSXJCFinanceCloudPowerHomePage extends ConsumerStatefulWidget {
  const MSXJCFinanceCloudPowerHomePage({
    super.key,
  });

  @override
  ConsumerState<MSXJCFinanceCloudPowerHomePage> createState() => MSX_JCFinanceCloudPowerHomePageState();
}

class MSX_JCFinanceCloudPowerHomePageState extends ConsumerState<MSXJCFinanceCloudPowerHomePage> with SingleTickerProviderStateMixin {
  //
  late TabController? _tabController;
  //
  final _repository = MSXFinanceRepository();
  //
  final List<dynamic> _hashCurrencyDataArray = [];
  //
  late List<Widget> _tabs = [];
  //
  late List<Widget> _tabPages = [];
  //
  final double _tabHeight = 30;
  //
  late int _tabLength = 1;

  @override
  void initState() {
    super.initState();
    _getHashCurrencyList();
  }

  @override
  void dispose() {
    super.dispose();
    _tabController?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hashCurrencyDataArray.isEmpty) {
      return const SizedBox();
    }
    return DefaultTabController(
      length: _tabLength,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: MSXJCAppBar(
          title: context.l10n().finance_hash_rate,
          actions: [
            InkWell(
              onTap: () {
                context.push(MSXFinanceRouters.financeOrderPage);
              },
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxFinanceTaskSquare),
                width: 20,
                height: 20,
              ),
            ),
            const SizedBox(width: 16),
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MSXPerformancePageRoute(builder: (context) => const MSXFinanceFAQPage(
                    categoryType: MSXJCFinanceCategoryType.HASH_RATE,
                  )),
                );
              },
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWalletsRechargeQuestion),
                width: 20,
                height: 20,
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              alignment: Alignment.centerLeft,
              width: MediaQuery.of(context).size.width,
              height: 44,
              child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicatorWeight: 2,
                  padding: const EdgeInsets.fromLTRB(10, 10, 0, 0),
                  // this.left, this.top, this.right, this.bottom
                  labelPadding: const EdgeInsets.fromLTRB(11, 0, 11, 0),
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor: context.cvColors().textDisable,
                  labelStyle: context.h3().copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  unselectedLabelStyle: context.h3().copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: _tabs
              ),
            ),
            Expanded(
                child: PageViewLifecycleWrapper(
                  child: TabBarView(
                    controller: _tabController,
                    children: _tabPages,
                  ),
                )
            ),
          ],
        ),
      ),
    );
  }

  void _updateTabBarPages() {
    late List<Widget> tabPages = [];
    late List<Widget> tabs = [];

    // 全部
    tabs.add(
        Tab(
          text: context.l10n().all,
          height: _tabHeight,
        )
    );
    tabPages.add(
        const MSXJCFinanceCloudPowerListPage(interestCurrency: null),
    );

    //
    for (var element in _hashCurrencyDataArray) {
      final title = context.l10n().currency_mining.format(["${element.toUpperCase()}"]);
      tabs.add(
        Tab(
          text: title,
          height: _tabHeight,
        )
      );
      final interestCurrency = element.toLowerCase();
      tabPages.add(
          MSXJCFinanceCloudPowerListPage(interestCurrency: interestCurrency)
      );
    }

    setState(() {
      _tabs = tabs;
      _tabPages = tabPages;
      _tabLength = _hashCurrencyDataArray.length + 1;
      _tabController = TabController(length: _tabLength, vsync: this);
    });
  }

  void _getHashCurrencyList() {
    _hashCurrencyDataArray.clear();
    _repository.getHashCurrencyList().then((value) {
      _hashCurrencyDataArray.addAll(value);
      _updateTabBarPages();
    });
  }

}