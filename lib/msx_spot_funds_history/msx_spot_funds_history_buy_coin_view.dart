import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_funds_history/msx_buy_coin_over_transactions_view.dart';
import 'package:msx/msx_spot_funds_history/msx_buy_coin_third_party_payments_view.dart';

class MSXSpotFundsHistoryBuyCoinView extends StatefulWidget {
  const MSXSpotFundsHistoryBuyCoinView({Key? key}) : super(key: key);

  @override
  State<MSXSpotFundsHistoryBuyCoinView> createState() =>
      MSX_SpotFundsHistoryBuyCoinViewState();
}

class MSX_SpotFundsHistoryBuyCoinViewState
    extends State<MSXSpotFundsHistoryBuyCoinView> {
  late int chooseWay = 0;
  late bool showThirdPartyPayment = false;

  @override
  void initState() {
    super.initState();
    _getData();
  }

  void _getData() async {
    MSXSpotFundsHistoryRepository().getThirdPartyPaymentsConfig().then((value) {
      setState(() {
        if (value == null) {
          showThirdPartyPayment = false;
        } else {
          showThirdPartyPayment = true;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const MSXCommonDividerLine(),
        const SizedBox(height: 10),
        if (chooseWay == 0)
          const Expanded(
            child: MSXBuyCoinOverTransactionsView(
              index: 0,
            ),
          ),
        if (chooseWay == 1 && showThirdPartyPayment)
          const Expanded(
            child: MSXBuyCoinThirdPartyPaymentsView(
              index: 1,
            ),
          ),
      ],
    );
  }
}
