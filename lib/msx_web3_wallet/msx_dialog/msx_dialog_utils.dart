import 'package:msx/msx_common/msx_common_export.dart';

class MSXDialogUtils {
  static Future<void> showCommonSelfWidgetDialog(
      BuildContext context,
      Widget widget, {
        double maxHeightPercent = 0.4,
        bool isInputWidget = true,
      }) async {

    bool isBottomSheetShowing = ModalRoute.of(context)?.isCurrent != true;
    if (isBottomSheetShowing) {
      return;
    }
    await showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      constraints: isInputWidget == false
          ? BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * maxHeightPercent,
      )
          : null,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
      builder: (context) => widget,
    );
  }
}