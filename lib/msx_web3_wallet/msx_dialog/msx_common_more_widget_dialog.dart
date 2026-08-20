
import 'package:msx/msx_common/msx_common_export.dart';

///公共弹窗样式，多布局的
Future showCommonMoreWidgetDialog(BuildContext context,Widget widget,{double maxHeightPercent = 0.5,double radius = 16.0}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child:ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(radius), // 顶部圆角
            ),
            child: Container(
              color: Colors.white, // 弹窗背景色
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * maxHeightPercent,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
                  final isKeyboardVisible = keyboardHeight > 0;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    height: isKeyboardVisible
                        ? MediaQuery.of(context).size.height - MediaQuery.of(context).viewInsets.top - 20
                        : constraints.maxHeight,
                    child:widget,
                  );
                },
              ),
            ),
          )
        );
      });
}