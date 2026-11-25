import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

Future showJCModalBottomSheet2(
  BuildContext context, {
  String? title,
  Widget? titleWidget,
  bool titleOnLeft = false,
  Widget? contentWidget,
  bool? isShowCloseBtn,
  bool? isShowBottomCloseBtn,
  String? btnText,
}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXShowJCModalBottomSheetDialog(
          title: title,
          titleWidget: titleWidget,
          titleOnLeft: titleOnLeft,
          contentWidget: contentWidget,
          isShowCloseBtn: isShowCloseBtn ?? true,
          isShowBottomCloseBtn: isShowBottomCloseBtn ?? false,
        );
      });
}

/// 展示选项卡选择
Future showActionChooseBottomSheet2(BuildContext context,
    {String? title,
    required List<String> actions,
    final ValueSetter<int>? itemClicked,
    bool showCancel = true}) async {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXJCActionBottomSheet(
            title: title, items: actions, showCancel: showCancel, itemClicked: itemClicked);
      });
}

class MSXJCActionBottomSheet extends StatefulWidget {
  const MSXJCActionBottomSheet(
      {super.key, this.title, this.showCancel, required this.items, required this.itemClicked});

  final String? title;
  final bool? showCancel;
  final List<String> items;
  final ValueSetter<int>? itemClicked;

  @override
  State<MSXJCActionBottomSheet> createState() => MSX_JCActionBottomSheetState();
}

class MSX_JCActionBottomSheetState extends State<MSXJCActionBottomSheet> {
  @override
  Widget build(BuildContext context) {
    final hasTitle = widget.title != null;
    final items = <Widget>[];
    double contentHeight = 0;
    if (hasTitle) {
      final title = Row(
        children: [
          const SizedBox(
            width: 16,
          ),
          Text(
            widget.title!,
            style: context.h3(),
          ),
          const Spacer(),
        ],
      );
      items.add(title);
      items.add(Container(
        height: 1,
        color: context.cvColors().inputBackground,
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
          child: Center(
              child: Text(
            widget.items[i],
            style: context.font15().copyWith(color: context.cvColors().textFirst),
          )),
        ),
      );
      items.add(item);
      contentHeight += 48;
      if (i < widget.items.length - 1) {
        items.add(Container(
          height: 1,
          color: context.cvColors().inputBackground,
        ));
        contentHeight += 1;
      }
    }
    if (widget.showCancel == true) {
      items.add(Container(height: 12, color: context.cvColors().bgSecond));
      final cancel = InkWell(
        onTap: () {
          Navigator.of(context).pop();
        },
        child: SizedBox(
            height: 48,
            child: Center(
                child: Text(context.l10n().cancel,
                    style: context.font15().copyWith(fontWeight: MSXUIConstants.fontWeight500)))),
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
          borderRadius: BorderRadius.circular(10), color: context.cvColors().bgFirst),
      child: Column(
        children: [...items],
      ),
    );
  }
}

// ignore: must_be_immutable
class MSXShowJCModalBottomSheetDialog extends StatefulWidget {
  MSXShowJCModalBottomSheetDialog({
    super.key,
    required this.title,
    required this.titleWidget,
    required this.contentWidget,
    this.isShowCloseBtn = true,
    this.isShowBottomCloseBtn = false,
    this.titleOnLeft = false,
    this.btnText,
  });

  String? title;
  Widget? titleWidget;
  Widget? contentWidget;
  bool isShowCloseBtn;
  bool isShowBottomCloseBtn;
  bool titleOnLeft;
  String? btnText;

  @override
  State<StatefulWidget> createState() {
    return MSX_ShowJCModalBottomSheetDialog();
  }
}

class MSX_ShowJCModalBottomSheetDialog extends State<MSXShowJCModalBottomSheetDialog> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, kJCScreenUtil.sheetBottomPadding),
                  child: Column(
                    children: [
                      MSXCommonDialogHeaderWidget(
                        title: widget.title ?? '',
                        isShowCloseBtn: widget.isShowCloseBtn,
                        titleOnLeft: widget.titleOnLeft,
                      ),
                      widget.contentWidget ?? Container(),
                      SizedBox(
                        height: widget.isShowBottomCloseBtn ? 20 : 0,
                      ),
                      Visibility(
                        visible: widget.isShowBottomCloseBtn,
                        child: Column(
                          children: [
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: () {
                                context.popHybrid();
                              },
                              child: Container(
                                height: 40,
                                decoration: BoxDecoration(
                                    color: context.cvColors().bgInversePrimary,
                                    borderRadius: BorderRadius.circular(20)),
                                child: Center(
                                  child: Text(
                                    widget.btnText ?? context.l10n().confirm,
                                    style: context.cvColors().textInverseMain.s16W400,
                                  ),
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    ],
                  ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
