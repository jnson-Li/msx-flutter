import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

Future<String?> showDepositAwardDialog(BuildContext context,String award) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: const Duration(milliseconds: 300),
    transitionBuilder: (context, animation1, animation2, child) {
      return ScaleTransition(
          scale: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(
              parent: animation1, curve: Curves.linearToEaseOut)),
          child: child);
    },
    pageBuilder: (BuildContext context, Animation<double> animation,
        Animation<double> secondaryAnimation) {
      return Dialog(
        insetPadding: EdgeInsets.symmetric(
            horizontal:
            MediaQuery.of(context).orientation == Orientation.portrait
                ? 48
                : (MediaQuery.of(context).size.width - 280) / 2),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20))),
        backgroundColor: context.cvColors().bgFirst,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: MSXAwardAlertBasic(award: award,),
        ),
      );
    },
  );
}

class MSXAwardAlertBasic extends StatefulWidget {

  final String award;

  const MSXAwardAlertBasic({Key? key,required this.award}) : super(key: key);

  @override
  State<MSXAwardAlertBasic> createState() => MSX_AwardAlertBasicState();
}

class MSX_AwardAlertBasicState extends State<MSXAwardAlertBasic> {
  @override
  Widget build(BuildContext context) {

    return Container(
      padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_16),
      constraints:
      BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxHomeDepositAward),width: MSXUIConstants.px_64,height:MSXUIConstants.px_64 ,),
          const SizedBox(height: MSXUIConstants.px_12,),
          Text(context.l10n().home_reward_dialog_congratulations ,style: context.cvColors().textFirst.s18W600,),
          const SizedBox(height: MSXUIConstants.px_8,),
          _getHighlightText(context.l10n().home_reward_dialog_content,'30 USDT'),
          const SizedBox(height: MSXUIConstants.px_24,),
          Container(
            height: MSXUIConstants.px_40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.cvColors().textFirst,
              borderRadius: BorderRadius.circular(1000),
            ),
            child: Text(context.l10n().receive,style: context.cvColors().textInverseMain.s16W500,),
          )

        ],
      ),
    );

  }

  Widget _getHighlightText(String text,String keyword){
    TextStyle? normalStyle=context.cvColors().textFirst.s14W600;
    TextStyle? highlightStyle=context.cvColors().main.s14W600;
    if (keyword.isEmpty || !text.contains(keyword)) {
      return Text(text, style: normalStyle);
    }

    List<TextSpan> spans = [];
    int start = 0;
    int index;

    while ((index = text.indexOf(keyword, start)) != -1) {
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index), style: normalStyle));
      }
      spans.add(TextSpan(text: keyword, style: highlightStyle));
      start = index + keyword.length;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: normalStyle));
    }

    return RichText(
      text: TextSpan(children: spans),
    );

  }
}