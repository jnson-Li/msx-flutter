import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:lifecycle/lifecycle.dart';

import '../../../msx_apis/msx_config/msx_currency_config_repository.dart';
import '../../../msx_spot_trade/msx_main_trade_page.dart';

class MSXMainTradePage extends StatefulWidget {
  const MSXMainTradePage(
      {super.key,
      required this.openSpotDrawer,
      required this.symbolChangeController});

  final ValueChanged<Pair<MSXBizType, int>> openSpotDrawer;

  final MSXSymbolChangeController symbolChangeController;

  @override
  State<MSXMainTradePage> createState() => MSXMainTradePageState();
}

class MSXMainTradePageState extends State<MSXMainTradePage> {

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
      index: 2,
      wantKeepAlive: true,
      onLifecycleEvent: (event) {
        if (event == LifecycleEvent.invisible) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
        if (event == LifecycleEvent.visible){
          try {
            MSXCurrencyConfigRepository().updateCurrencyConfig();
          } catch (e) {}
        }
      },
      child: Stack(
        children: [
          MSXMainSpotTradePage(
            openSpotDrawer: (value) {
              widget.openSpotDrawer.call(value);
            },
            symbolChangeController: widget.symbolChangeController,
          ),
        ],
      ),
    );
  }
}
