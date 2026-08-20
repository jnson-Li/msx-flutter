import 'package:msx/msx_common/msx_common_export.dart';

///公共弹窗样式
Future<T?> showCommonSelfWidgetDialog<T>(BuildContext context, Widget widget,
    {double maxHeightPercent = 0.4, bool isInputWidget = true,
      VoidCallback? onDismissed,}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      constraints:isInputWidget == false ? BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * maxHeightPercent,
      )
          : null,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return widget;
      }).then((value){
    if (onDismissed != null) onDismissed();
    return value;
  });
}