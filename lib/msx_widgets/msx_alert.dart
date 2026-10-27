import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/generated/jc_assets.dart';

/// 展示基本的dialog
/// title
/// content
/// negativeButton  positiveButton
Future<String?> showBasicDialog(
    {required BuildContext context,
    String? title,
    String? content,
    bool? contentIsCenter,
    String? smallTips,
    Widget? customContent,
    Widget? iconWidget, // 顶部icon，showIconWidget=true会显示默认
    bool? showIconWidget = false,
    String? positiveText, // 积极按钮 右边的按钮
    VoidCallback? positiveOnPressed,
    String? negativeText, // 消极按钮 左边的按钮
    bool? barrierDismissible,
    VoidCallback? negativeOnPressed,
    bool hasSizeBox = true,
    bool ifShowClose = false, // 是否显示关闭按钮，默认不显示
    BorderRadiusGeometry borderRadius =
        const BorderRadius.all(Radius.circular(6)),
    Color? positiveBgColor}) {
  assert(content != null || customContent != null);
  return showGeneralDialog(
    context: context,
    barrierDismissible: barrierDismissible ?? true,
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
        shape: RoundedRectangleBorder(borderRadius: borderRadius),
        backgroundColor: context.cvColors().bgFirst,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: MSXJCAlertBasic(
            title: title,
            content: content,
            contentIsCenter: contentIsCenter,
            smallTips: smallTips,
            customContent: customContent,
            negativeText: negativeText,
            negativeOnPressed: negativeOnPressed,
            positiveOnPressed: positiveOnPressed,
            positiveText: positiveText,
            positiveBgColor: positiveBgColor,
            hasSizeBox: hasSizeBox,
            ifShowClose: ifShowClose,
            showIconWidget: showIconWidget,
            iconWidget: iconWidget ??SvgPicture.asset(
                MsximageAsset.assetSvgMsxIconsDialogWarning,
                width: 64,
                height: 64,
              ),
          ),
        ),
      );
    },
  );
}

class MSXJCAlertBasic extends StatelessWidget {
  final String? title;
  final String? content;
  final String? smallTips;
  final Widget? customContent;
  final bool? ifShowClose; // 是否显示关闭按钮
  final bool? contentIsCenter;

  /// 内容是否居中
  //积极按钮 右边的按钮
  final String? positiveText;
  final VoidCallback? positiveOnPressed;

  //消极按钮 左边的按钮
  final String? negativeText;
  final VoidCallback? negativeOnPressed;

  final bool hasSizeBox;

  final Color? positiveBgColor;
  
  // 顶部icon，showIconWidget=true会显示默认
  final Widget? iconWidget;
  final bool? showIconWidget;
  const MSXJCAlertBasic(
      {Key? key,
      this.title,
      this.content,
      this.contentIsCenter = false,
      this.smallTips,
      this.customContent,
      this.positiveText,
      this.positiveOnPressed,
      this.negativeText,
      this.negativeOnPressed,
      this.ifShowClose = false,
      this.positiveBgColor,
      this.iconWidget,
      this.showIconWidget = false,
      required this.hasSizeBox})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    List<Widget> children = [];
    
    if (iconWidget != null && showIconWidget == true) {
      children.addAll([iconWidget!, const SizedBox(height: 24)]);
    }

    /// title
    if (title != null) {
      children.addAll([
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                title!,
                textAlign: TextAlign.center,
                style: context.cvColors().textFirst.s20W600,
              ),
            ),
            // Spacer(),
            if (ifShowClose == true)
              InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                },
                child: Image.asset(
                    width: 20,
                    height: 20,
                    context
                        .asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              )
          ],
        ),
        const SizedBox(height: 14)
      ]);
    }

    /// content
    Widget? contentWidget;
    List<Widget> columnChildren = [];
    if (customContent != null) {
      contentWidget = customContent;
    } else if (content != null) {
      contentWidget = Text(content!.replaceAll("\\n", "\n"),
          style: context.cvColors().textFirst.s14W400,
          textAlign:
              (contentIsCenter ?? false) ? TextAlign.center : TextAlign.start);
    }
    if (contentWidget != null) {
      columnChildren.add(
        contentWidget,
      );
    }
    if (smallTips != null) {
      Widget smallTipsWidget = Text(smallTips!.replaceAll("\\n", "\n"),
          style: context.cvColors().textSecond.s12W400);
      columnChildren.add(
        const SizedBox(height: 16),
      );
      columnChildren.add(
        smallTipsWidget,
      );
    }

    if (contentWidget != null) {
      children.add(Flexible(
          child: SingleChildScrollView(
        child: Column(
          children: columnChildren,
        ),
      )));
    }

    if (hasSizeBox) {
      children.add(const SizedBox(height: 16));
    }

    /// buttons
    children.add(Row(
      children: _getButtons(context),
    ));

    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
  }

  List<Widget> _getButtons(BuildContext context) {
    List<Widget> buttons = [];
    if (negativeText != null) {
      final negativeButton = MSXSquareJCButton(
        negativeText!,
        backgroundColor: context.cvColors().btnSoft,
        textColor: context.cvColors().textFirst,
        onPressed: () {
          if (negativeOnPressed != null) {
            negativeOnPressed!();
          } else {
            _dismiss(context);
          }
        },
      );
      buttons.add(Expanded(child: negativeButton));
    }
    if (positiveText != null) {
      final positiveButton = MSXSquareJCButton(
        positiveText!,
        textColor: context.cvColors().btnTextPrimary,
        // backgroundColor: context.cvColors().bgInversePrimary,
        backgroundColor: context.cvColors().btnPrimary,
        onPressed: () {
          if (positiveOnPressed != null) {
            positiveOnPressed!();
          } else {
            _dismiss(context);
          }
        },
      );
      buttons.add(Expanded(child: positiveButton));
    }
    if (buttons.length > 1) {
      buttons.insert(
          1,
          const SizedBox(
            width: 10,
          ));
    }
    return buttons;
  }

  _dismiss(context) {
    Navigator.of(context).pop();
  }
}
