import 'package:msx/msx_biz/msx_security_center/msx_anti_phishing/msx_anti_phishing_validator.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 防钓鱼码设置页示例横幅
class MSXAntiPhishingExampleBanner extends StatelessWidget {
  const MSXAntiPhishingExampleBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: colors.inputBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: l10n.anti_phishing_example_label,
              style: colors.textSecond.s14W400,
            ),
            TextSpan(
              text: kAntiPhishingExampleCode,
              style: colors.textFirst.s14W500,
            ),
          ],
        ),
      ),
    );
  }
}

/// 防钓鱼码输入框容器
class MSXAntiPhishingInputBox extends StatelessWidget {
  const MSXAntiPhishingInputBox({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: colors.inputBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: TextField(
        key: const Key('anti_phishing_input'),
        controller: controller,
        style: colors.textFirst.s15W400,
        cursorColor: colors.main,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
          hintText: l10n.anti_phishing_input_hint,
          hintStyle: colors.textThird.s15W400,
        ),
        onChanged: onChanged,
        onSubmitted: (_) => onSubmitted(),
      ),
    );
  }
}

/// 防钓鱼码单条规则实时校验行
class MSXAntiPhishingRuleRow extends StatelessWidget {
  const MSXAntiPhishingRuleRow({
    super.key,
    required this.passed,
    required this.text,
  });

  final bool passed;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          Icons.check_circle,
          size: 16,
          color: passed ? colors.textSuccess : colors.textDisable,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style:
                passed ? colors.textSuccess.s13W400 : colors.textSecond.s13W400,
          ),
        ),
      ],
    );
  }
}
