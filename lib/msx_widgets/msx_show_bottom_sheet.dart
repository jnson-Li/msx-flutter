import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/generated/jc_assets.dart';

Future showJCModalBottomSheet(
    BuildContext context, String? title, Widget content, double? height,
    {bool? titleOnLeft}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(MSXUIConstants.px_8))),
      builder: (context) {
        return MSXShowJCModalBottomSheetDialog(
          title: title,
          content: content,
          height: height,
          titleOnLeft: titleOnLeft,
        );
      });
}

Future showJCSafeModalBottomSheet(
    BuildContext context, String title, Widget content, double? height) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXShowJCSafeModalBottomSheetDialog(
          title: title,
          content: content,
          height: height,
        );
      });
}

/// 展示选项卡选择
Future showActionChooseBottomSheet(BuildContext context,
    {String? title,
    required List<String> actions,
    final ValueSetter<int>? itemClicked,
    bool showCancel = true,
    String? defaultSelectedItem}) async {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXJCActionBottomSheet(
            title: title,
            items: actions,
            showCancel: showCancel,
            itemClicked: itemClicked,
            defaultSelectedItem: defaultSelectedItem);
      });
}

class MSXJCActionBottomSheet extends StatefulWidget {
  const MSXJCActionBottomSheet(
      {super.key,
      this.title,
      this.showCancel,
      required this.items,
      required this.itemClicked,
      this.defaultSelectedItem});

  final String? title;
  final bool? showCancel;
  final List<String> items;
  final ValueSetter<int>? itemClicked;
  final String? defaultSelectedItem;

  @override
  State<MSXJCActionBottomSheet> createState() => MSXActionBottomSheetState();
}

class MSXActionBottomSheetState extends State<MSXJCActionBottomSheet> {
  @override
  Widget build(BuildContext context) {
    final hasTitle = widget.title != null;
    final items = <Widget>[];
    double contentHeight = 0;
    if (hasTitle) {
      final title = SizedBox(
        height: 48,
        child: Center(
            child: Text(
          widget.title!,
          style: context.font16().copyWith(fontSize: 16),
        )),
      );
      items.add(title);
      items.add(Container(
        height: 1,
        color: context.cvColors().bgStrokePrimaryLine,
      ));
      contentHeight += 49;
    }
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.items[i],
                  style: context.font16(),
                ),
                Visibility(
                    visible: widget.items[i] == widget.defaultSelectedItem,
                    child: SvgPicture.asset(context.asset(
                      MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2,
                    ))),
              ],
            ),
          ),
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
          Container(height: 8, color: context.cvColors().bgCommonQuaternary));
      final cancel = InkWell(
        onTap: () {
          Navigator.of(context).pop();
        },
        child: SizedBox(
            height: 48,
            child: Center(
                child: Text(context.l10n().cancel, style: context.h3()))),
      );
      items.add(cancel);
      contentHeight += 60;
    }
    final safeBottom = MediaQuery.of(context).padding.bottom;
    items.add(SizedBox(height: safeBottom));
    contentHeight += safeBottom;

    return Container(
      height: contentHeight,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: context.cvColors().bgFirst),
      child: Column(
        children: [...items],
      ),
    );
  }
}

// ignore: must_be_immutable
class MSXShowJCModalBottomSheetDialog extends StatefulWidget {
  MSXShowJCModalBottomSheetDialog(
      {super.key,
      required this.title,
      required this.content,
      this.height,
      this.titleOnLeft});

  Widget content;
  String? title;
  double? height;
  bool? titleOnLeft;

  @override
  State<StatefulWidget> createState() {
    return MSX_ShowJCModalBottomSheetDialog();
  }
}

class MSX_ShowJCModalBottomSheetDialog
    extends State<MSXShowJCModalBottomSheetDialog> {
  @override
  Widget build(BuildContext context) {
    final contentHeight = widget.height ??
        60 +
            MediaQuery.of(context).padding.bottom +
            kJCScreenUtil.sheetBottomPadding;

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom +
              kJCScreenUtil.sheetBottomPadding),
      child: SizedBox(
        height: contentHeight,
        child: Column(
          children: [
            Visibility(
                visible: widget.title.isNotNullOrEmpty,
                child: Padding(
                  padding: const EdgeInsets.only(
                      left: MSXUIConstants.px_16,
                      right: MSXUIConstants.px_16,
                      bottom: 0),
                  child: widget.titleOnLeft != null
                      ? MSXCommonDialogHeaderWidget(
                          title: widget.title ?? '',
                          titleOnLeft: widget.titleOnLeft!,
                        )
                      : MSXCommonDialogHeaderWidget(title: widget.title ?? ''),
                ),
            ),
            const SizedBox(
              height: 12,
            ),
            Expanded(child: widget.content),
          ],
        ),
      ),
    );
  }
}

class MSXShowJCSafeModalBottomSheetDialog extends StatefulWidget {
  const MSXShowJCSafeModalBottomSheetDialog(
      {super.key, required this.title, required this.content, this.height});

  final Widget content;
  final String title;
  final double? height;

  @override
  State<StatefulWidget> createState() {
    return MSX_ShowJCSafeModalBottomSheetDialog();
  }
}

class MSX_ShowJCSafeModalBottomSheetDialog
    extends State<MSXShowJCSafeModalBottomSheetDialog> {
  @override
  Widget build(BuildContext context) {
    final contentHeight =
        widget.height ?? 0 + 60 + MediaQuery.of(context).padding.bottom;

    return SafeArea(
      bottom: true,
      child: Padding(
        padding: MediaQuery.of(context).viewInsets,
        child: Container(
          height: widget.height == null ? null : contentHeight,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: context.cvColors().bgFirst),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                height: 6,
              ),
              const MSXCommonDialogHeaderWidget(),
              const SizedBox(
                height: 6,
              ),
              if (widget.title.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(
                      left: MSXUIConstants.commonPageMarginPro),
                  child: SizedBox(
                    height: 48.0,
                    width: double.infinity,
                    child: Text(
                      widget.title,
                      style: context.font18().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium),
                    ),
                  ),
                ),
              widget.content,
            ],
          ),
        ),
      ),
    );
  }
}
