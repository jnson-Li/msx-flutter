import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_spot_trade_page.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_on_chain_trade_page.dart';
import 'package:msx/msx_stocks/msx_pages/msx_stock_trade_page.dart';

import 'package:msx/msx_apis/msx_event_trade/msx_event_trade_repository.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_page/msx_event_trading_page.dart';

/// 现货交易主页
class MSXMainSpotTradePage extends StatefulWidget {
  const MSXMainSpotTradePage(
      {super.key, required this.openSpotDrawer, required this.symbolChangeController});

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  final MSXSymbolChangeController symbolChangeController;

  @override
  State<MSXMainSpotTradePage> createState() => MSXMainSpotTradePageState();
}

class MSXMainSpotTradePageState extends State<MSXMainSpotTradePage>
    with SingleTickerProviderStateMixin {
  MSXJCTabControl jcTabControl = MSXJCTabControl();
  /// 事件交易是否可见
  bool _eventVisible = false;
  /// 事件交易是否可见第一次
  bool _eventVisibleFirst = false;
  final MSXEventTradeRepository _eventTradeRepository = MSXEventTradeRepository();

  @override
  void initState() {
    super.initState();
    if (MSXUserInfoManager().isLogin()) {
      MSXStockCheckKYCController().getAuthModel();
    }
    _checkEventStatus();
    eventBus.onSticky<MSXTradeTabSelectEvent>().listen((event) {
      // symbol 切换市场
      // side ：买入 卖出
      if (event.type == MSXKlineMarketType.spot) {
        jcTabControl.animateTo(0);
      } else if (event.type == MSXKlineMarketType.stock) {
        jcTabControl.animateTo(1);
      } else if (event.type == MSXKlineMarketType.onChainType) {
        jcTabControl.animateTo(2);
      }
    });
  }

  /// 获取 tabs 列表
  List<String> _getTabs(BuildContext context) {
    final tabs = <String>[
      context.l10n().flutter_spot,
    ];

    if (Global.channelConfigModel?.appConfig?.hideStock == false) {
      tabs.add(context.l10n().home_stocks);
    }
    if (Global.channelConfigModel?.appConfig?.hideOnChain == false) {
      tabs.add(context.l10n().on_chain_title_simple);
    }

    if (_eventVisible) {
      tabs.add(context.l10n().event_trading);
    }

    if (Global.channelConfigModel?.appConfig?.hindLegalTender == false) {
      tabs.add(context.l10n().legal_tender);
    }

    return tabs;
  }

  /// 获取 tabPages 列表
  List<Widget> _getTabPages() {
    final pages = <Widget>[
      ChildPageLifecycleWrapper(
        index: 0,
        wantKeepAlive: true,
        child: MSXSpotTradePage(
          bizType: MSXBizType.spot,
          openSpotDrawer: (value) {
            widget.openSpotDrawer.call(value);
          },
          symbolChangeController: widget.symbolChangeController,
          tabIndex: 0,
        ),
      ),
    ];


    if (Global.channelConfigModel?.appConfig?.hideStock == false){
      pages.add(ChildPageLifecycleWrapper(
        index: 1,
        wantKeepAlive: true,
        child: MSXStockTradePage(
          bizType: MSXBizType.stock,
          symbolChangeController: widget.symbolChangeController,
        ),
      ));
    }

    if (Global.channelConfigModel?.appConfig?.hideOnChain == false){
      pages.add(ChildPageLifecycleWrapper(
        index: 2,
        wantKeepAlive: true,
        child: MSXOnChainTradePage(
          bizType: MSXBizType.onChain,
          openSpotDrawer: (value) {
            widget.openSpotDrawer.call(value);
          },
          symbolChangeController: widget.symbolChangeController,
          tabIndex: 1,
        ),
      ));
    }


    if (_eventVisible) {
      pages.add(
        const ChildPageLifecycleWrapper(
          index: 3,
          wantKeepAlive: true,
          child: MSXEventTradingPage(),
        ),
      );
    }
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _getTabs(context);
    final tabPages = _getTabPages();
    return PageViewLifecycleWrapper(
      onLifecycleEvent: (value) {
        if (value == LifecycleEvent.visible) {
          _checkEventStatus();
        }
      },
      child: Container(
        color: context.cvColors().bgFirst,
        child: MSXJCTabController(
          titles: tabs,
          tabPages: tabPages,
          control: jcTabControl,
          canScroll: false,
          callback: (index) {
            if (index == tabs.length -1) {
              pushP2pTrading(context);
            }
          },
          normalCallback: (index) {
            jcTabControl.index = index;
          },
        ),
      ),
    );
  }

  /// 检查是否开通事件合约
  void _checkEventStatus() {
    if (MSXUserInfoManager().isLogin()) {
      _eventTradeRepository.checkEventStatus().then((value) {
        setState(() {
          _eventVisible = value?.visible ?? false;
        });
        if (_eventVisible && !_eventVisibleFirst) {
          _eventVisibleFirst = true;
          MSXEventsTrackUtil.track('show_event', properties: {
            MSXCommonEvent.objId.name: 'events_contract_entrance'
          });
        }
      });
    }
  }
}
