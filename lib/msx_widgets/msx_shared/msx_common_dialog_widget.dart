import 'package:msx/msx_common/msx_common_export.dart';

class MSXCommonDialogWidget extends StatelessWidget {
  final BuildContext context;
  final Widget child;

  const MSXCommonDialogWidget({
    super.key,
    required this.context,
    required this.child,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
  }) {
    return showModalBottomSheet<T>(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) => MSXCommonDialogWidget(
        context: context,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
