import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXOtcRemindAlert extends StatefulWidget {
  const MSXOtcRemindAlert(
      {super.key, required this.finishCallBack, this.title, this.cbContent});

  final VoidCallback finishCallBack;

  final String? title;

  final String? cbContent;

  @override
  State<MSXOtcRemindAlert> createState() => MSX_OtcRemindAlertState();
}

class MSX_OtcRemindAlertState extends State<MSXOtcRemindAlert> {
  bool _isChecked = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Visibility(
            visible: widget.title != null,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(widget.title ?? '', style: context.font16()),
            )),
        Visibility(
            visible: widget.cbContent.isNotNullOrEmpty,
            child: Padding(
              padding: const EdgeInsets.only(top: 17),
              child: MSXCheckbox(
                value: _isChecked,
                noWithText: true,
                size: 14,
                onChanged: (value) {
                  setState(() {
                    value?.let((self) => _isChecked = self);
                  });
                },
                title: widget.cbContent,
                textStyle: context
                    .font14()
                    .copyWith(color: context.cvColors().textFirst),
              ),
            )),
        const SizedBox(
          height: 15,
        ),
        Row(
          children: [
            Expanded(
                child: InkWell(
              onTap: () {
                context.popHybrid();
              },
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(24)),
                child: Text(
                  context.l10n().cancel,
                  style: context.font16().copyWith(fontWeight: FontWeight.w500),
                ),
              ),
            )),
            const SizedBox(
              width: 10,
            ),
            Expanded(
                child: InkWell(
              onTap: () {
                if (_isChecked || widget.cbContent.isNullOrEmpty) {
                  widget.finishCallBack.call();
                }
              },
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: _isChecked || widget.cbContent.isNullOrEmpty
                        ? context.cvColors().main
                        : context.cvColors().mainA40,
                    borderRadius: BorderRadius.circular(24)),
                child: Text(
                  context.l10n().jc_sure,
                  style: context.font16().copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textFirstWhiteBlack),
                ),
              ),
            ))
          ],
        )
      ],
    );
  }
}
