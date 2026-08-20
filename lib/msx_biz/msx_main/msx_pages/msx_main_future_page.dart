import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_home_futures_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

import '../../../msx_apis/msx_config/msx_currency_config_repository.dart';

class MSXMainFuturesPage extends StatefulWidget {
  const MSXMainFuturesPage(
      {super.key,
      required this.openFuturesDrawer,
      required this.symbolChangeController});

  final ValueChanged<MSXKlineMarketType> openFuturesDrawer;

  final MSXSymbolChangeController symbolChangeController;

  @override
  State<MSXMainFuturesPage> createState() => MSXMainFuturesPageState();
}

class MSXMainFuturesPageState extends State<MSXMainFuturesPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return ChildPageLifecycleWrapper(
      index: 3,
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
          MSXJCHomeFuturesPage(
            isContractDemo: false,
            openFuturesDrawer: (coinType) {
              // 显示侧边栏
              widget.openFuturesDrawer(coinType);
            },
            symbolChangeController: widget.symbolChangeController,
          ),
        ],
      ),
    );
  }
}
