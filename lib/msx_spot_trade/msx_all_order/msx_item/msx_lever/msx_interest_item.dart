
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';

///利息历史的条目item组件
class MSXInterestItem extends StatelessWidget {
  const MSXInterestItem({super.key, this.itemModel});

  final MSXBorrowItemModel? itemModel;

  @override
  Widget build(BuildContext context) {
    return _buildBody(context);
  }

  Widget _buildBody(BuildContext context) {
    var itemSymbol = MSXSpotMarketConfigRepository()
        .getSpotMarketConfig(symbol: itemModel?.symbol ?? '')
        ?.displayName ??
        '';

    String currency = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: itemModel?.currency ?? '')
        ?.displayName ??
        '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().bgStrokePrimaryLine, width: 0.6))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                itemSymbol,
                style: context.h7(),
              ),
              Text(
                '${itemModel?.amount?.toDecimalString() ?? ''} $currency',
                style: context.h7(),
              ),
            ],
          ),
          const SizedBox(
            height: 4,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(
                        itemModel?.createTime ?? 0)),
                style: context.h5(),
              ),
              Text(
                stringToPercentValue(itemModel?.dailyInterestRate),
                style: context.h5(),
              ),
            ],
          )
        ],
      ),
    );
  }
}
