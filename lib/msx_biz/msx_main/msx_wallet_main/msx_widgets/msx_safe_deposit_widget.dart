import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 充值安全说明卡片：仅展示文案与插图，不可点击。
class MSXSafeDepositWidget extends StatelessWidget {
  const MSXSafeDepositWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: context.cvColors().borderSubtle, width: 1.0)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().wallet_safe_hint_title,
                  style: context.cvColors().textFirst.s14W500,
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n().wallet_safe_hint_content,
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: MSXUIConstants.px_88,
            height: MSXUIConstants.px_88,
            child: Center(
              child: SizedBox(
                width: MSXUIConstants.px_64,
                height: MSXUIConstants.px_64,
                child: Image.asset(
                  context.assetNoDark(
                      MsximageAsset.assetPngMsxWalletsWalletRechargeSafeShield),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
