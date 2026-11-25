import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

/// 展示基本的dialog
/// title
/// content
/// negativeButton  positiveButton
void showKlineTipDialog(
    {required BuildContext context,
    String? title,
    String? content,
    String? showImg}) {
  showGeneralDialog(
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
                      ? 36
                      : (MediaQuery.of(context).size.width - 280) / 2),
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16))),
          backgroundColor: context.cvColors().bgFirst,
          child: Padding(
              padding: const EdgeInsets.all(12),
              child: MSXKlineTipBasic(
                  title: title, content: content, showImg: showImg)),
        );
      },
  );
}

class MSXKlineTipBasic extends StatelessWidget {
  final String? title;
  final String? content;
  final String? showImg;

  const MSXKlineTipBasic({super.key, this.title, this.content, this.showImg});

  @override
  Widget build(BuildContext context) {
    List<Widget> children = [];

    /// title
    if (title != null) {
      children.addAll([
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            child: Text(title!,
                style: context
                    .font18()
                    .copyWith(fontWeight: MSXFontWeightXT.medium2)),
          ),
        ),
        const SizedBox(height: 16)
      ]);
    }

    /// content
    Widget? contentWidget;
    if (content != null) {
      contentWidget = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(content!.replaceAll("\\n", "\n"),
            textAlign: TextAlign.center,
            style: context.font16().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.regular,
                )),
      );
    }
    if (contentWidget != null) {
      children.add(Flexible(
          child: SingleChildScrollView(
        child: contentWidget,
      )));
    }
    if (showImg != null) {
      children.add(Align(
        alignment: Alignment.center,
        child: Column(
          children: [
            const SizedBox(height: 20),
            SvgPicture.asset(
              context.asset(showImg!),
            )
          ],
        ),
      ));
    }

    /// buttons
    children.addAll([
      const SizedBox(height: 20),
      InkWell(
        onTap: () {
          Navigator.of(context).pop();
        },
        child: Container(
          width: double.infinity,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: context.cvColors().main,
              borderRadius: BorderRadius.circular(20)),
          child: Text(
            context.l10n().ok,
            style: context.font16().copyWith(
                color: context.cvColors().textWhite,
                fontWeight: FontWeight.w600),
          ),
        ),
      )
    ]);

    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
  }
}
