import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXTradeMostCbDialog extends StatefulWidget {
  const MSXTradeMostCbDialog({super.key,required this.onChanged,required this.state});

  final int state;
  final ValueChanged<bool> onChanged;
  @override
  State<StatefulWidget> createState() {
    return MSXTradeMostCbDialogState();
  }
}

class MSXTradeMostCbDialogState extends State<MSXTradeMostCbDialog> {
  bool _cb = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          widget.state == 0
              ? context.l10n().bigger_last_price_tips
              : context.l10n().small_last_price_tips,
          style: context.h3(),
        ),
        const SizedBox(
          height: 12,
        ),
        MSXCheckboxView(
          value: _cb,
          title: context.l10n().hour_no_tips,
          onChanged: (value) {
            setState(() {
              value?.let((self){
                _cb = self;
                widget.onChanged.call(_cb);
              });
            },
            );
          },
        )
      ],
    );
  }
}
