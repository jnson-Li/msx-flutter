import 'package:dartx/dartx.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 通用底部tips弹框
void showCommonTipsBottomSheetDialog(
  BuildContext context, {
  required String title,
  required String content,
  String? btnText,
  String? linkText,
  String? link,
  VoidCallback? btnCallBack,
  VoidCallback? linkCallBack,
}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      useSafeArea: false,
      enableDrag: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXCommonTipsBottomSheetDialog(
            title: title,
            content: content,
            btnText: btnText,
            linkText: linkText,
            link: link,
            linkCallBack: linkCallBack,
            btnCallBack: btnCallBack);
      });
}

/// 通用提示底部弹出框
class MSXCommonTipsBottomSheetDialog extends StatelessWidget {
  final String? title;
  final String? content;
  final String? btnText;
  final String? linkText;
  final String? link;
  final VoidCallback? linkCallBack;
  final VoidCallback? btnCallBack;

  const MSXCommonTipsBottomSheetDialog({
    super.key,
    this.title,
    this.content,
    this.btnText,
    this.linkText,
    this.link,
    this.btnCallBack,
    this.linkCallBack,
  });

  @override
  Widget build(BuildContext context) {
    final showLink = !linkText.isNullOrEmpty;
    return SafeArea(
      child: Wrap(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              kJCScreenUtil.sheetBottomPadding,
            ),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MSXCommonDialogHeaderWidget(
                  titleOnLeft: true,
                  title: title ?? context.l10n().hint,
                ),
                const SizedBox(height: 20),
                showLink
                    ? _richText(context)
                    : Text(
                        content ?? '',
                        style: context.cvColors().textFirst.s14W400.copyWith(height: 1.6),
                      ),
                const SizedBox(height: 32),
                InkWell(
                  onTap: () {
                    if (btnCallBack != null) {
                      btnCallBack?.call();
                    }
                    context.popHybrid();
                  },
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                        // color: context.cvColors().bgInversePrimary,
                        color: context.cvColors().main,
                        borderRadius: BorderRadius.circular(8)),
                    child: Center(
                      child: Text(
                        btnText ?? context.l10n().confirm,
                        style: context.cvColors().black.s16W400,
                      ),
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _richText(BuildContext context) {
    return RichText(
      textAlign: TextAlign.left,
      text:
          TextSpan(style: context.cvColors().textFirst.s14W400.copyWith(height: 1.6), children: [
        TextSpan(text: content),
        TextSpan(
          text: linkText,
          style: TextStyle(color: context.cvColors().main),
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              if (linkCallBack != null) {
                linkCallBack?.call();
              } else {
                pushToWebView(url: link);
              }
            },
        ),
      ]),
    );
  }
}
