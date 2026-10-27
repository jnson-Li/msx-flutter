import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// 重置安全流程的资金安全警告条
///
/// 橙色底提示条：感叹号图标 + 文案。
/// - 不传 [message] 时，显示默认的重置限制提示（提币和 C2C 卖出将禁用 24 小时）。
/// - 传入 [message] 时，显示自定义文案，可复用于修改邮箱/密码等常规业务警示场景。
class MSXResetWarningBanner extends StatelessWidget {
  const MSXResetWarningBanner({super.key, this.message});

  /// 自定义文案；为 null 时使用 tfa_reset_auth_tip1 默认文案
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: context.cvColors().bgOrange,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.error_rounded,
              color: context.cvColors().textWarning,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message ?? context.l10n().tfa_reset_auth_tip1,
                style: context.cvColors().textFirst.s12W400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
