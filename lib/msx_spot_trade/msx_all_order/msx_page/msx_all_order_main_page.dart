import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_controller/msx_screen_controller.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_lever/msx_history_borrow_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_lever/msx_interest_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_lever/msx_repay_loan_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_current_order_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_history_deal_widget.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_page/msx_spot/msx_history_order_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXAllOrderMainPage extends StatefulWidget {
  const MSXAllOrderMainPage({super.key, required this.bizType,
      this.product = MSXSpotProduct.spot});

  final MSXBizType bizType;
  final MSXSpotProduct product;

  @override
  MSXAllOrderMainPageState createState() => MSXAllOrderMainPageState();
}

class MSXAllOrderMainPageState extends State<MSXAllOrderMainPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  late List<String> tabList;

  late final _spotTradeRepository = MSXSpotTradeRepository(product: widget.product);

  // List<SpotMarketConfig?>? _spotConfigList;

  late MSXScreenController _screenController;

  @override
  void initState() {
    super.initState();
    _screenController = MSXScreenController();
    _tabController = TabController(
        length: (widget.bizType == MSXBizType.spot || widget.bizType == MSXBizType.stock) ? 3 : 6, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _spotTradeRepository.getSymbolList(bizType: widget.bizType).then((value) {
      // _spotConfigList = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().spot_all_order,
        actions: [
          Offstage(
            offstage: _tabController.index == 0,
            child: InkWell(
              onTap: () {
                _screenController.requestOrderFilter(_tabController.index);
              },
              child: SvgPicture.asset(
                MsximageAsset.assetSvgMsxFuturesIconFilter,
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          )
        ],
      ),
      body: LifecycleWrapper(
          onLifecycleEvent: onLifecycleEvent, child: _getBody()),
    );
  }

  Widget _getBody() {
    var tabs = [
      Tab(text: context.l10n().current_ordering, height: 30),
      Tab(text: context.l10n().history_order, height: 30),
      Tab(text: context.l10n().wallets_deal_history, height: 30),
    ];
    var tabView = [
      MSXCurrentOrderWidget(
        product: widget.product,
        spotOrderType: MSXSpotOrderType.current,
        index: 0,
        bizType: widget.bizType,
      ),
      MSXHistoryOrderWidget(
        product: widget.product,
        spotOrderType: MSXSpotOrderType.history,
        index: 1,
        bizType: widget.bizType,
        screenController: _screenController,
      ),
      MSXHistoryDealWidget(
        product: widget.product,
        spotOrderType: MSXSpotOrderType.deal,
        index: 2,
        bizType: widget.bizType,
        screenController: _screenController,
      ),
    ];
    if (widget.bizType == MSXBizType.lever) {
      tabs.addAll([
        Tab(text: context.l10n().borrow_history, height: 30),
        Tab(text: context.l10n().refund_history, height: 30),
        Tab(text: context.l10n().interest_history, height: 30),
      ]);
      tabView.addAll([
        MSXHistoryBorrowWidget(
          spotOrderType: MSXSpotOrderType.loan,
          index: 3,
          screenController: _screenController,
        ),
        MSXRepayLoanWidget(
          spotOrderType: MSXSpotOrderType.repayment,
          index: 4,
          screenController: _screenController,
        ),
        MSXInterestWidget(
          spotOrderType: MSXSpotOrderType.interest,
          index: 5,
          screenController: _screenController,
        ),
      ]);
    }

    return Column(
      children: [
        Container(
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(
                      color: context.cvColors().borderSubtle, width: 0.5))),
          child: TabBar(
            controller: _tabController,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            isScrollable: true,
            indicator: const MSXJCCustomIndicator(),
            labelPadding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
            labelStyle:
                context.font14().copyWith(fontWeight: MSXFontWeightXT.medium),
            unselectedLabelStyle: context.font14().copyWith(
                color: context.cvColors().textDisable,
                fontWeight: MSXFontWeightXT.medium),
            tabs: tabs,
          ),
        ),
        Expanded(
          child: PageViewLifecycleWrapper(
            child: TabBarView(
              controller: _tabController,
              children: tabView,
            ),
          ),
        )
      ],
    );
  }

  void onLifecycleEvent(LifecycleEvent event) {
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
