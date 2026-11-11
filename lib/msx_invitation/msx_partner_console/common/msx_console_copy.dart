import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';

/// 复制文本到剪贴板并提示「复制成功」；空文本不复制。
Future<void> copyConsoleText(BuildContext context, String text) async {
  if (text.isEmpty) {
    return;
  }
  final message = context.l10n().copy_success;
  await Clipboard.setData(ClipboardData(text: text));
  XCMToast.success(message);
}

/// 16 号复制图标按钮。
class MSXConsoleCopyButton extends StatelessWidget {
  const MSXConsoleCopyButton({super.key, required this.text, this.size = 16});

  final String text;
  final double size;

  static const copyIcon = 'assets/images/icon/copy.svg';

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => copyConsoleText(context, text),
      child: Padding(
        padding: const EdgeInsets.all(MSXUIConstants.spacing2),
        child: SvgPicture.asset(
          copyIcon,
          width: size,
          height: size,
          theme: SvgTheme(currentColor: context.cvColors().textFirst),
        ),
      ),
    );
  }
}
