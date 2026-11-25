import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

/// 通用底部弹框
void showCommonCustomBottomSheetDialog(
  BuildContext context, {
  String? title,
  required Widget custom,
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
        return MSXCommonCustomBottomSheetDialog(
          title: title,
          custom: custom,
        );
      },
  );
}

/// 通用提示底部弹出框
class MSXCommonCustomBottomSheetDialog extends StatelessWidget {
  final String? title;
  final Widget custom;

  const MSXCommonCustomBottomSheetDialog({
    super.key,
    this.title,
    required this.custom,
  });

  @override
  Widget build(BuildContext context) {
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
                custom,
              ],
            ),
          )
        ],
      ),
    );
  }
}
