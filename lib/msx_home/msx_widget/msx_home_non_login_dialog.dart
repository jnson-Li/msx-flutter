import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';


class MSXNonLoginDialog extends StatefulWidget{
  const MSXNonLoginDialog({super.key});

  @override
  State<MSXNonLoginDialog> createState() => MSXNonLoginDialogState();
}

class MSXNonLoginDialogState extends State<MSXNonLoginDialog> {
  @override
  Widget build(BuildContext context) {
    return Container(
        decoration:BoxDecoration(
          color: context.cvColors().bgFirst,
          boxShadow: [
            BoxShadow(
              blurRadius: 10, //阴影范围
              spreadRadius: 0.1, //阴影浓度
              color: Colors.black.withOpacity(0.2), //阴影颜色
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro),
        height: MSXUIConstants.px_40,
        width: double.infinity,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              context.asset(MsximageAsset.assetPngMsxHomeNonLoginIcon),
              width: MSXUIConstants.px_16,
              height: MSXUIConstants.px_16,
            ),
            const SizedBox(width: MSXUIConstants.px_4,),
            Expanded(child:
                _getHighlightText(context.l10n().home_non_login_content,'8800 USDT')
            ),
            InkWell(
              onTap: (){
                pushToRegister();
              },
              child: Container(
                width: MSXUIConstants.px_68,
                height: MSXUIConstants.px_24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.cvColors().bgInversePrimary,
                  borderRadius: BorderRadius.circular(1000),
                ),
                child: Text(context.l10n().jc_register,style: context.cvColors().textInverseMain.s12W500),
              ),
            )
          ],
        ));
  }

 

  Widget _getHighlightText(String text, String keyword) {
    TextStyle? normalStyle = context.cvColors().textFirst.s12W600;
    TextStyle? highlightStyle = context.cvColors().main.s12W600;
    if (keyword.isEmpty || !text.contains(keyword)) {
      return Text(text, style: normalStyle);
    }

    List<TextSpan> spans = [];
    int start = 0;
    int index;

    while ((index = text.indexOf(keyword, start)) != -1) {
      if (index > start) {
        spans.add(
            TextSpan(text: text.substring(start, index), style: normalStyle));
      }
      spans.add(TextSpan(text: keyword, style: highlightStyle));
      start = index + keyword.length;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: normalStyle));
    }

    return AutoSizeText.rich(
      TextSpan(children: spans),
      maxLines: 1,
      minFontSize: 8,
    );
  }
}