import 'package:msx/msx_common/msx_common_export.dart';

class MSXDoubleTextWithClickWidget extends StatelessWidget {
  final String cantClickTxt;
  final TextStyle? cantClickStyle;
  final String canClickTxt;
  final TextStyle? canClickStyle;
  final Function()? clickEvent;

  const MSXDoubleTextWithClickWidget(
      {super.key,
      required this.cantClickTxt,
      this.cantClickStyle,
      required this.canClickTxt,
      this.canClickStyle,
      required this.clickEvent});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: cantClickTxt,
            style: cantClickStyle ??
                context.font12().copyWith(
                    color: context.cvColors().textThird,
                    fontWeight: FontWeight.w400),
          ),
          WidgetSpan(
            child: const SizedBox(width: 5,)
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: GestureDetector(
              onTap: clickEvent??null,
              child: Text(
                canClickTxt,
                style: context.font12().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w400,
                    decoration: TextDecoration.underline
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}