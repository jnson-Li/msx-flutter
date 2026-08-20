import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_controller/msx_event_trading_controller.dart';

///现货交易底部当前委托，资产
class MSXEventTabWidget extends StatelessWidget {
  const MSXEventTabWidget({
    super.key,
    required this.tabController,
    required this.orderingList,
    required this.transactionHistoryFunc,
  });

  final TabController tabController;
  final List<MSXEventTradingOrderModel> orderingList;
  final VoidCallback transactionHistoryFunc;

  @override
  Widget build(BuildContext context) {
    final length = orderingList.length;
    final tabs = [
      Tab(
        text: '${context.l10n().event_current_order}($length)',
        height: 40,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().borderGutter,
                  width: 1
              )
          )
      ),
      child: Row(
        children: [
          Expanded(
              child: TabBar(
                  dividerHeight: 0,
                  tabAlignment: TabAlignment.start,
                  controller: tabController,
                  isScrollable: true,
                  indicator: const MSXJCCustomIndicator(radius: 1),
                  padding: const EdgeInsets.only(left: 16),
                  labelPadding: const EdgeInsets.fromLTRB(0, 0, 16, 0),
                  labelStyle: context.cvColors().textFirst.s14W500,
                  labelColor: context.cvColors().textFirst,
                  unselectedLabelColor: context.cvColors().textThird,
                  unselectedLabelStyle: context.cvColors().textThird.s14W500,
                  tabs: tabs
              )
          ),
          InkWell(
              onTap: () {
                transactionHistoryFunc();
              },
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxSpotOrder, noDark: true),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird,
                        BlendMode.srcIn
                    ),
                  )
              )
          )
        ],
      ),
    );
  }

}
