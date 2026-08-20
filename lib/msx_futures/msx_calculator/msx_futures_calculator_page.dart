//test
import 'package:msx/main.dart';

import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_forceprice_page.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_header_widget.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_open_max_page.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_open_price_page.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_profit_page.dart';
import 'package:msx/msx_futures/msx_calculator/msx_futures_calculator_target_page.dart';

class MSXFuturesCalculatorPage extends StatefulWidget {
  const MSXFuturesCalculatorPage({super.key, required this.coinType});

  final MSXKlineMarketType coinType;

  @override
  State<MSXFuturesCalculatorPage> createState() => MSX_FuturesCalculatorPageState();
}

class MSX_FuturesCalculatorPageState extends State<MSXFuturesCalculatorPage>
    with SingleTickerProviderStateMixin {
  List<String> get _tabs => [
        context.l10n().profit_loss_calculate,
        context.l10n().target_price,
        context.l10n().futures_liq_price,
        context.l10n().futures_open_max,
        context.l10n().openPrice,
      ];
  late List<Widget> _tabPages;
  late TabController _tabController;

  MSXKlineMarketType get _coinType => widget.coinType;

  @override
  void deactivate() {
    super.deactivate();
    kGlobalRef.invalidate(calculatorSymbolMProvider(widget.coinType));
  }

  @override
  void initState() {
    super.initState();
    _tabPages = [
      MSXFuturesCalculatorProfitPage(
        coinType: _coinType,
      ),
      MSXFuturesCalculatorTargetPage(
        coinType: _coinType,
      ),
      MSXFuturesCalculatorForcePricePage(
        coinType: _coinType,
      ),
      MSXFuturesCalculatorOpenMaxPage(
        coinType: _coinType,
      ),
      MSXFuturesCalculatorOpenPricePage(
        coinType: _coinType,
      ),
    ];
    _tabController = TabController(length: _tabPages.length, vsync: this);
    _tabController.addListener(() {
      setState(() {
        // _tabIndex = _tabController.index;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().futures_calculator,
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        onPanDown: (_) {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: _body(),
      ),
    );
  }

  Widget _body() {
    return NestedScrollView(
        floatHeaderSlivers: true,
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          // 返回一个 Sliver 数组给外部可滚动组件。
          return [
            // _tabBar(),
            SliverPersistentHeader(
              pinned: true,
              delegate: MSXStickyWidgetDelegate(
                child: PreferredSize(
                    preferredSize: const Size.fromHeight(27 + 1),
                    child: Container(
                      color: context.cvColors().bgFirst,
                      child: Column(
                        children: [
                          _tabBar(),
                          Container(
                              height: 1,
                              color: context.cvColors().bgStrokePrimaryLine),
                        ],
                      ),
                    )),
              ),
            ),
          ];
        },
        body: TabBarView(
          physics: const NeverScrollableScrollPhysics(),
          controller: _tabController,
          children: _tabPages,
        ));
  }

  Widget _tabBar() {
    return SizedBox(
      height: 27,
      // color: Colors.red.shade100,
      child: TabBar(
        dividerHeight: 0,
        controller: _tabController,
        isScrollable: true,
        indicator: const MSXJCCustomIndicator(),
        labelColor: context.cvColors().textFirst,
        unselectedLabelColor: context.cvColors().textDisable,
        labelStyle: context.font14().copyWith(
              fontWeight: MSXFontWeightXT.w500,
            ),
        unselectedLabelStyle: context.font14().copyWith(
              fontWeight: MSXFontWeightXT.w500,
            ),
        tabs: _tabs.map((e) => Tab(text: e)).toList(),
      ),
    );
  }
}
