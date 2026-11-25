import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 未绑卡宽屏的本地产品介绍，沿用 X Card 产品页的文案与图标。
class MSXXCardIntroduction extends StatelessWidget {
  const MSXXCardIntroduction({super.key, required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final theme = isDark ? 'dark' : 'light';
    return SingleChildScrollView(
      key: const Key('xcard_activation_introduction'),
      primary: false,
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            key: const Key('xcard_introduction_hero'),
            decoration: BoxDecoration(
              color: colors.bgSecond,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.xcard_application_headline,
                      style: TextStyle(
                          color: colors.textFirst,
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          height: 1.2),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.xcard_application_subtitle,
                      style: TextStyle(color: colors.textSecond, fontSize: 14)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _feature(context, theme, 'wallet', l10n.xcard_application_spend,
              l10n.xcard_application_spend_desc),
          _feature(context, theme, 'transfer', l10n.xcard_application_transfer,
              l10n.xcard_application_transfer_desc),
          _feature(context, theme, 'bank', l10n.xcard_application_withdraw,
              l10n.xcard_application_withdraw_desc),
          _feature(context, theme, 'invest', l10n.xcard_application_invest,
              l10n.xcard_application_invest_desc),
        ],
      ),
    );
  }

  Widget _feature(BuildContext context, String theme, String icon, String title,
      String description) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            'assets/images/xcard/application/${theme}_$icon.svg',
            width: 32,
            height: 32,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: colors.textFirst,
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(description,
                    style: TextStyle(
                        color: colors.textSecond, fontSize: 14, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
