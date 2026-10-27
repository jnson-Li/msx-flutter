
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_third_pay_buy.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_third_pay_sell.dart';

class MSXThirdPayMain extends ConsumerStatefulWidget {
  final int index;

  const MSXThirdPayMain({super.key, required this.index});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_ThirdPayMain();
}

class MSX_ThirdPayMain extends ConsumerState<MSXThirdPayMain>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: widget.index);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      child: GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const SizedBox(
              height: MSXUIConstants.px_16,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                height: MSXUIConstants.px_32,
                margin: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro),
                padding: const EdgeInsets.all(MSXUIConstants.px_3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: context.cvColors().bgSecond,
                ),
                child: TabBar(
                    padding: EdgeInsets.zero,
                    labelColor: context.cvColors().textFirst,
                    unselectedLabelColor: context.cvColors().textThird,
                    labelStyle: TextStyle(
                        color: context.cvColors().textFirst,
                        fontSize: MSXUIConstants.textSize13,
                        fontWeight: FontWeight.w600),
                    unselectedLabelStyle: TextStyle(
                        color: context.cvColors().textThird,
                        fontSize: MSXUIConstants.textSize13,
                        fontWeight: FontWeight.w700),
                    indicatorWeight: 2,
                    isScrollable: true,
                    controller: _tabController,
                    indicator: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: context.cvColors().bgFirst),
                    labelPadding: EdgeInsets.zero,
                    tabs: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6)),
                        child: Tab(
                            height: 28,
                            child: Text(context.l10n().wallet_buycoin_f)),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6)),
                        child: Tab(
                            height: 28,
                            child: Text(context.l10n().wallet_sellcoin)),
                      )
                    ]),
              )
            ),
            Expanded(
                child: TabBarView(controller: _tabController, children: const [
              MSXThirdPayBuy(),
              MSXThirdSellBuy(),
            ])),
          ],
        ),
      ),
    );
  }
}
