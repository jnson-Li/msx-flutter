import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_finance_order_child_page.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_widgets/msx_custom_indicator.dart';

///  理财订单页面
/// 入口 资产 - 理财 - 订单

class MSXFinanceOrderPage extends StatefulWidget {
  const MSXFinanceOrderPage({super.key, this.index = 0});

  final int index;

  @override
  State<MSXFinanceOrderPage> createState() => MSX_FinanceOrderPageState();
}

class MSX_FinanceOrderPageState extends State<MSXFinanceOrderPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final tabItemsTitle = [
      // MSXJCFinanceProductType.DEMAND_SAVING, // 活期
      MSXJCFinanceProductType.TIME_SAVING,   // 定期
      // MSXJCFinanceProductType.RUSH,          // 抢购
      MSXJCFinanceProductType.LAUNCH_POOL,   // 新币挖矿
      // MSXJCFinanceProductType.POS_STAKING,   // POS质押
      // MSXJCFinanceProductType.HASH_RATE,      // 云算力
      // MSXJCFinanceProductType.SHARK_FIN,      // 鲨鱼鳍
    ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: tabItemsTitle.length, vsync: this, initialIndex: widget.index);
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: MSXJCAppBar(
          title: context.l10n().finance_order_list_title
      ),
      body: DefaultTabController(
        length: tabItemsTitle.length,
        child: Column(mainAxisSize: MainAxisSize.max, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
                dividerHeight: 0,
                tabAlignment: TabAlignment.start,
                controller: _tabController,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                indicatorWeight: 2,
                indicatorColor: context.cvColors().textFirst,
                labelStyle: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                unselectedLabelStyle: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                isScrollable: true,
                tabs: tabItemsTitle.map((e) => Tab(text: e.title(context), height: 40)).toList(),
                labelPadding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                indicator: const MSXJCCustomIndicator(),
            ),
          ),
          Expanded(
              child: TabBarView(
                  controller: _tabController,
                  children: tabItemsTitle.map((e) => MSXKeepAliveWrapper(
                    child: MSXFinanceOrderListChildView(
                      productType: e,
                    ),
                  )).toList()
              )
          ),
        ]),
      ),
    );
  }
}
