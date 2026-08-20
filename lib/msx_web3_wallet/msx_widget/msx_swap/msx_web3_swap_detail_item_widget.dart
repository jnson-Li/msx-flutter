import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWeb3SwapDetailItemWidget extends StatelessWidget {

  final String title;
  final String content;
  final bool? showCopyImg;
  final String? wholeContent;

  const MSXWeb3SwapDetailItemWidget({super.key, required this.title, required this.content, this.showCopyImg, this.wholeContent});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: context.font14().copyWith(
                  fontWeight: MSXFontWeightXT.w500,
                  color: context.cvColors().textThird,
                ),
              ),
            ),
          ),
          SizedBox(width: 20,),
          InkWell(
            onTap: (){
              if(showCopyImg?? false) {
                final textToCopy = wholeContent ?? content;
                if (textToCopy.isNotEmpty) {
                  Clipboard.setData(ClipboardData(text: textToCopy));
                  XCMToast.success(context.l10n().copy_success);
                }
              }
            },
            child: (content.isNotEmpty) ?
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.6,
                  ),
                  child: Text(
                    content,
                    textAlign: TextAlign.right,
                    style: context.font18().copyWith(
                      fontWeight: MSXFontWeightXT.w500,
                    ),
                  ),
                ),
                if (showCopyImg?? false) ...[
                  SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SvgPicture.asset(
                      width: 14,
                      height: 14,
                      context.asset(MsximageAsset.assetSvgMsxWeb3Copy, noDark: true),
                      colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                ],
              ],
            ) : const SizedBox(),
          ),
        ],
      ),
    );
  }
}