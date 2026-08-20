import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_quota/msx_widgets/msx_spot_quota.dart';
import 'package:msx/msx_spot_funds_history/msx_buy_coin_over_transactions_view.dart';
import 'package:msx/msx_spot_funds_history/msx_buy_coin_third_party_payments_view.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

//otc订单列表页面
class MSXP2pOrderList extends StatefulWidget {
  const MSXP2pOrderList({super.key, this.index = 0,this.showTitle=true});

  final int index;
  final bool showTitle;

  @override
  State<StatefulWidget> createState() {
    return MSXP2pOrderListState();
  }
}

class MSXP2pOrderListState extends State<MSXP2pOrderList> {
  late List<MSXQuotaItemModel> tabList;
  late List<Widget> pagesList;

  @override
  void initState() {
    super.initState();
    _getP2pUserInfo();
  }

  /// 订单进入页面，默认先调用OTC的getP2pUserInfo，保证后台数据有值
  void _getP2pUserInfo() {
    MSXP2pRepository().getP2pUserInfo();
  }

  @override
  Widget build(BuildContext context) {
    tabList = [];
    pagesList = [];
    // if (Global.channelConfigModel?.appConfig?.hideC2C == false) {
      tabList.add(MSXQuotaItemModel(name: context.l10n().flutter_outer_trade));
      pagesList.add(MSXBuyCoinOverTransactionsView(index: 0));
    // }
    // tabList.add(MSXQuotaItemModel(name: context.l10n().partner_purchases_currency));
    // pagesList.add( MSXBuyCoinThirdPartyPaymentsView(index: 1));

    return LifecycleWrapper(
      onLifecycleEvent: _onLifecycleEvent,
      child: Scaffold(
        appBar: widget.showTitle?MSXJCAppBar(
          title: context.l10n().fiat_currency_order,
        ):null,
        body: PageViewLifecycleWrapper(
          child: MSXSpotQuota(
              index: 0,
              initIndex: widget.index,
              isPopup: true,
              fWeight: FontWeight.w500,
              tabs: tabList,
              canScroll: true,
              fontSize: 15.0,
              isShowBottomLine: true,
              isShowindicator: true,
              showSizeBox: false,
              unselectedLabelColor:context.cvColors().textThird ,
              pages: pagesList),
        ),
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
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
