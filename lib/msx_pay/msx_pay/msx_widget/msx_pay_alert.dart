import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_widgets/msx_checkbox.dart';

/// 展示基本的dialog
/// title
/// content
/// negativeButton  positiveButton
Future<String?> showBasicDialogMSXPay(
    {required BuildContext context,
    String? title,
    String? content,
    bool? contentIsCenter,
    String? smallTips,
    Widget? customContent,
    Widget? iconWidget,
    String? positiveText, // 积极按钮 右边的按钮
    VoidCallback? positiveOnPressed,
    String? negativeText, // 消极按钮 左边的按钮
    bool? barrierDismissible,
    VoidCallback? negativeOnPressed,
    bool hasSizeBox = true,
    bool ifShowClose = false, // 是否显示关闭按钮，默认不显示
    String? checkBoxText,
    BorderRadiusGeometry borderRadius = const BorderRadius.all(Radius.circular(6)),
    Color? positiveBgColor
    }) {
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
        shape:  RoundedRectangleBorder(borderRadius: borderRadius),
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
            iconWidget: iconWidget,
            checkBoxText: checkBoxText,
          ),
        ),
      );
    },
  );
}

class MSXJCAlertBasic extends StatefulWidget {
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

  final Widget? iconWidget;
  final String? checkBoxText;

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
      this.checkBoxText,
      required this.hasSizeBox})
      : super(key: key);

  @override
  State<MSXJCAlertBasic> createState() => MSX_JCAlertBasicState();
}

class MSX_JCAlertBasicState extends State<MSXJCAlertBasic> {
  bool _isChecked=true;
  bool get _canConfirm {
    // 如果没有复选框或不需要复选框，直接返回true
    if (widget.checkBoxText == null ) {
      return true;
    }
    // 如果有复选框且需要勾选，返回复选框状态
    return _isChecked;
  }
  @override
  void initState() {
    super.initState();
   _isChecked=widget.checkBoxText?.isNullOrEmpty??true;
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> children = [];
    if (widget.iconWidget != null) {
      children.addAll([
        widget.iconWidget!,
        const SizedBox(height: 24)
      ]);
    }

    /// title
    if (widget.title != null) {
      children.addAll([
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                widget.title!,
                textAlign: TextAlign.center,
                style: context.cvColors().textFirst.s18W600,
              ),
            ),
            // Spacer(),
            if (widget.ifShowClose == true)
              InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                },
                child: Image.asset(
                    width: 20,
                    height: 20,
                    context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              )
          ],
        ),
        const SizedBox(height: 14)
      ]);
    }

    /// content
    Widget? contentWidget;
    List<Widget> columnChildren = [];
    if (widget.customContent != null) {
      contentWidget = widget.customContent;
    } else if (widget.content != null) {
      contentWidget = Text(widget.content!.replaceAll("\\n", "\n"),
          style: context.cvColors().textFirst.s14W400,
          textAlign:
              (widget.contentIsCenter ?? false) ? TextAlign.center : TextAlign.start);
    }
    if (contentWidget != null) {
      columnChildren.add(
        contentWidget,
      );
    }
    if (widget.smallTips != null) {
      Widget smallTipsWidget = Text(widget.smallTips!.replaceAll("\\n", "\n"),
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

    if (widget.hasSizeBox) {
      children.add(const SizedBox(height: 16));
    }
    if(widget.checkBoxText.isNotNullOrEmpty)
    children.add(getCheckBox());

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

  Widget getCheckBox(){
    return  InkWell(
      onTap: (){
        setState(() {
          _isChecked = !_isChecked;
        });
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            MSXCheckboxView(
              value: _isChecked,
              size:12,
              paddingTop:0,
              title: '',
              textStyle:context.cvColors().textFirst.s12W400,
              onChanged: (value) {
                setState(() {
                  _isChecked = !_isChecked;
                });
              },
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 4.0),
                child: Text(
                  widget.checkBoxText??'',
                  style: context.cvColors().textFirst.s12W400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _getButtons(BuildContext context) {
    List<Widget> buttons = [];
    if (widget.negativeText != null) {
      final negativeButton = MSXSquareJCButton(
        widget.negativeText!,
        backgroundColor: context.cvColors().bgSecond,
        textColor: context.cvColors().textFirst,
        onPressed: () {
          if (widget.negativeOnPressed != null) {
            widget.negativeOnPressed!();
          } else {
            _dismiss(context);
          }
        },
      );
      buttons.add(Expanded(child: negativeButton));
    }
    if (widget.positiveText != null) {
      final positiveButton = MSXSquareJCButton(
        widget.positiveText!,
        textColor: _canConfirm?context.cvColors().textInverseMain:context.cvColors().textDisable,
        backgroundColor: _canConfirm?context.cvColors().bgInversePrimary:context.cvColors().bgDisable,
        onPressed: () {
          if(_canConfirm) {
            if (widget.positiveOnPressed != null) {
              widget.positiveOnPressed!();
            } else {
              _dismiss(context);
            }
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
