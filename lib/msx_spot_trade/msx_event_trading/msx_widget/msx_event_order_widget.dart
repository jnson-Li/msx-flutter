import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_gain_icon.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_time_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_time_extension.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_controller/msx_event_trading_controller.dart';

class MSXEventOrderWidget extends StatelessWidget {
  const MSXEventOrderWidget({required this.model, super.key});

  final MSXEventTradingOrderModel model;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildCurrentOrderWidget(context),
        const MSXCommonDividerLine()
      ],
    );
  }

  _buildCurrentOrderWidget(BuildContext context) {
    String symbol = model.symbol;
    symbol = symbol.replaceAll("_", "").toUpperCase();
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              MSXEventGainIcon(isGain: model.isHigher),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  symbol,
                  style: context.cvColors().textFirst.s14W600,
                ),
              ),
              const Spacer(),
              MSXEventTimeWidget(date: DateTime.fromMillisecondsSinceEpoch(model.date), time: Duration(milliseconds: model.time),)
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().event_payment_rate,
                    style: context.cvColors().textSecond.s10W400,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    model.rate,
                    style: context.cvColors().green.s14W400,
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${context.l10n().amount} (USDT)',
                    style: context.cvColors().textSecond.s10W400,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    model.amount,
                    style: context.cvColors().textFirst.s14W400,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${context.l10n().event_bonus_amount} (USDT)',
                        style: context.cvColors().textSecond.s10W400,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        model.bonus,
                        style: context.cvColors().textFirst.s14W400,
                      ),
                    ],
                  )),
              const SizedBox(width: 8),
              Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n().event_opening_price,
                        style: context.cvColors().textSecond.s10W400,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        model.price,
                        style: context.cvColors().textFirst.s14W400,
                      ),
                    ],
                  )),
              const SizedBox(width: 8),
              Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        context.l10n().event_opening_time,
                        style: context.cvColors().textSecond.s10W400,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        model.date.formatAsDateTimeWithoutYearOrNull ?? '--',
                        style: context.cvColors().textFirst.s14W400,
                      ),
                    ],
                  )),
            ],
          ),
        ],
      ),
    );
  }

}

