import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 公司行动规则说明页（Figma「公司规则说明」）：标题栏 + 可滚动的两段规则文案。
///
/// 内容区左右内边距 16、上下 24，两段之间间距 24；每段由 15px 中粗标题和
/// 14px 次要色正文组成，标题与正文间距 8。页面不依赖登录态，所有文案走本地化资源。
class MSXCorporateActionRulesPage extends StatelessWidget {
  const MSXCorporateActionRulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(title: l10n.corporate_action_rules_title),
      // 内容区：规则较长或多语言文案变长时可上下滚动
      body: SingleChildScrollView(
        key: const ValueKey('corporate_action_rules_scroll'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RuleSection(
                title: l10n.corporate_action_rules_split_title,
                content: l10n.corporate_action_rules_split_content,
              ),
              const SizedBox(height: 24),
              _RuleSection(
                title: l10n.corporate_action_rules_dividend_title,
                content: l10n.corporate_action_rules_dividend_content,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 一段规则：15px 中粗主文字色标题 + 8 间距 + 14px 次要色正文，行高 1.3。
class _RuleSection extends StatelessWidget {
  const _RuleSection({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: colors.textFirst.s15W500.copyWith(height: 1.3),
        ),
        const SizedBox(height: 8),
        Text(
          content,
          style: colors.textSecond.s14W400.copyWith(height: 1.3),
        ),
      ],
    );
  }
}
