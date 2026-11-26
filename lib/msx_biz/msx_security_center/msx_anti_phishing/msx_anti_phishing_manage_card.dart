import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 防钓鱼码管理页脱敏/明文展示卡片
class MSXAntiPhishingManageCard extends StatelessWidget {
  const MSXAntiPhishingManageCard({
    super.key,
    required this.displayCode,
    required this.isCodeVisible,
    required this.onToggleVisibility,
  });

  final String displayCode;
  final bool isCodeVisible;
  final VoidCallback onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  l10n.anti_phishing_protected_tip,
                  style: colors.textSecond.s14W400,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                key: const Key('anti_phishing_visibility_toggle'),
                borderRadius: BorderRadius.circular(16),
                onTap: onToggleVisibility,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: SvgPicture.asset(
                    isCodeVisible
                        ? MsximageAsset.assetSvgMsxSecurityEyeOpen
                        : MsximageAsset.assetSvgMsxSecurityEyeClose,
                    width: 18,
                    height: 18,
                    colorFilter: ColorFilter.mode(
                      colors.textSecond,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            displayCode.isNotEmpty ? displayCode : '--',
            key: const Key('anti_phishing_display_code'),
            style: colors.textFirst.s18W600,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
