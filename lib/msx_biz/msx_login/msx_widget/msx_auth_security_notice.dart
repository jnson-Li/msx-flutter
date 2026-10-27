import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 找回与设置新密码共用提示区域，窄屏下图标与多行文字保持顶部对齐。
class MSXAuthSecurityNotice extends StatelessWidget {
  const MSXAuthSecurityNotice({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: context.cvColors().bgOrange,
            borderRadius: BorderRadius.circular(8)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.error, color: context.cvColors().textWarning, size: 16),
          const SizedBox(width: 8),
          Expanded(
              child: Text(context.l10n().auth_reset_warning,
                  style: context
                      .cvColors()
                      .textFirst
                      .s12W400
                      .copyWith(height: 1.4))),
        ]),
      );
}
