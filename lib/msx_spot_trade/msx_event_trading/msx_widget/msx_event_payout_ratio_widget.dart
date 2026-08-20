import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_submit_widget.dart';

class MSXEventPayoutRatioWidget extends StatefulWidget {
  const MSXEventPayoutRatioWidget(
      {super.key,
      required this.isHigher,
      required this.ratio,
      required this.amount,
      required this.pnl,
      required this.canOnClick,
      required this.callBack});

  final bool isHigher;
  final String ratio;
  final String amount;
  final String pnl;
  //是否可点击的父组件方法回调
  final ValueGetter<bool> canOnClick;
  //下单按钮的点击回调
  final VoidCallback callBack;

  @override
  State<StatefulWidget> createState() {
    return MSXEventPayoutRatioWidgetState();
  }
}

class MSXEventPayoutRatioWidgetState
    extends State<MSXEventPayoutRatioWidget> {
  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(covariant MSXEventPayoutRatioWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: widget.isHigher
                  ? context.cvColors().greenA40
                  : context.cvColors().redA40,
              width: 0.5,
            ),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: const [0.5, 1.0],
              colors: widget.isHigher
                  ? [
                      context.cvColors().greenA006,
                      context.cvColors().greenA10,
                    ]
                  : [
                      context.cvColors().redA006,
                      context.cvColors().redA10,
                    ],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().event_payout_ratio,
                style: widget.isHigher
                    ? context.cvColors().green.s12W400
                    : context.cvColors().red.s12W400,
              ),
              Text(
                '${widget.ratio}%',
                style: widget.isHigher
                    ? context.cvColors().green.s12W500
                    : context.cvColors().red.s12W500,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text(context.l10n().amount, style: context.cvColors().textSecond.s12W400),
          const Spacer(),
          Text('${widget.amount} USDT',
              style: context.cvColors().textFirst.s12W400),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Text(context.l10n().event_est_pnl, style: context.cvColors().textSecond.s12W400),
          const Spacer(),
          Text('${widget.pnl} USDT',
              style: context.cvColors().textFirst.s12W400),
        ]),
        const SizedBox(height: 12),
        MSXEventSubmitButton(
          state: widget.isHigher ? 0 : 1,
          isPause: false,
          callBack: widget.callBack,
          canOnClick: widget.canOnClick,
        )
      ],
    );
  }
}
