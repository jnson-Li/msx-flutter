import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

class MSXWalletBillBottomSheet extends StatefulWidget {
  const MSXWalletBillBottomSheet(
      {super.key,
      this.title,
      this.selectAction,
      this.showCancel,
      required this.items,
      required this.itemClicked});
  final String? selectAction;
  final String? title;
  final bool? showCancel;
  final List<String> items;
  final ValueSetter<int>? itemClicked;

  @override
  State<MSXWalletBillBottomSheet> createState() => MSXWalletBillBottomSheetState();
}

class MSXWalletBillBottomSheetState extends State<MSXWalletBillBottomSheet> {
  @override
  Widget build(BuildContext context) {
    final hasTitle = widget.title != null;
    final items = <Widget>[];
    double contentHeight = 0;
    // if (hasTitle) {
    //   final title = SizedBox(
    //     height: 48,
    //     child: Center(
    //         child: Text(
    //       widget.title!,
    //       style: context
    //           .h10()
    //           .copyWith(color: context.cvColors().textFirst),
    //     )),
    //   );
    //   items.add(title);
    //   items.add(Container(
    //     height: 1,
    //     color: context.cvColors().bgStrokePrimaryLine,
    //   ));
    //   contentHeight += 49;
    // }
    for (int i = 0; i < widget.items.length; i++) {
      final item = InkWell(
        onTap: () {
          Navigator.of(context).pop();
          if (widget.itemClicked != null) {
            widget.itemClicked!(i);
          }
        },
        child: SizedBox(
          height: 48,
          child: Center(
              child: Text(
            widget.items[i],
            style: widget.items[i] == widget.selectAction
                ? context.font16().copyWith(color: context.cvColors().main)
                : context
                    .font16()
                    .copyWith(color: context.cvColors().textFirst),
          )),
        ),
      );
      items.add(item);
      contentHeight += 48;
      if (i < widget.items.length - 1) {
        items.add(Container(
          height: 1,
          color: context.cvColors().bgStrokePrimaryLine,
        ));
        contentHeight += 1;
      }
    }
    if (widget.showCancel == true) {
      items.add(
          Container(height: 12, color: context.cvColors().bgStrokePrimaryLine));
      final cancel = InkWell(
        onTap: () {
          Navigator.of(context).pop();
        },
        child: SizedBox(
            height: 48,
            child: Center(
                child: Text(context.l10n().cancel, style: context.font16()))),
      );
      items.add(cancel);
      contentHeight += 60;
    }

    return SafeArea(
      bottom: true,
      child: Container(
        height: contentHeight,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: context.cvColors().bgFirst),
        child: Column(
          children: [...items],
        ),
      ),
    );
  }
}


/// 展示账单类型选项卡
Future showBillTypeChooseBottomSheet(BuildContext context,
    {String? title,
      required String? selectAction,
      required List<String> actions,
      final ValueSetter<int>? itemClicked,
      bool showCancel = true}) async {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXWalletBillBottomSheet(
            title: title,
            selectAction: selectAction,
            items: actions,
            showCancel: showCancel,
            itemClicked: itemClicked);
      });
}