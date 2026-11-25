
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';

///历史借款的条目item组件
class MSXRepayLoanItem extends StatelessWidget {
  const MSXRepayLoanItem({super.key, this.itemModel});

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

    var amount = Decimal.parse(itemModel?.amount ?? '0');
    var interestAmount = Decimal.parse(itemModel?.interestAmount ?? '0');
    var totalAmount = ( amount + interestAmount).toString();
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
                DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(
                        itemModel?.createTime ?? 0)),
                style: context.h5(),
              )
            ],
          ),
          const SizedBox(
            height: 14,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().recharge_fast_coin_name,
                style: context.h5(),
              ),
              Text(
                currency,
                style: context.h8(),
              )
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().jc_principal.format([currency]),
                style: context.h5(),
              ),
              Text(
                itemModel?.amount?.toDecimalString() ?? '',
                style: context.h8(),
              )
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().jc_interest.format([currency]),
                style: context.h5(),
              ),
              Text(
                itemModel?.interestAmount?.toDecimalString() ?? '',
                style: context.h8(),
              )
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().total_cash.format([currency]),
                style: context.h5(),
              ),
              Text(
                totalAmount.toDecimalString() ?? '',
                style: context.h8(),
              )
            ],
          )
        ],
      ),
    );
  }
}
