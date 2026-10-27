import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

/// 自选空态卡片。现货显示名称/报价，合约显示去掉下划线的合约名。
class MSXFavRwaEmptyCard extends StatelessWidget {
  const MSXFavRwaEmptyCard({
    super.key,
    required this.title,
    this.quote,
    required this.price,
    required this.change,
    required this.selected,
    required this.onTap,
    this.logo,
    this.baseCurrency,
  });

  final String title;
  final String? quote;
  final String price;
  final String? change;
  final bool selected;
  final VoidCallback onTap;
  final String? logo;
  final String? baseCurrency;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(MSXUIConstants.px_16),
        decoration: BoxDecoration(
          color: context.cvColors().layerCard,
          borderRadius: const BorderRadius.all(
            Radius.circular(MSXUIConstants.px_8),
          ),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 20,
              child: Row(
                children: [
                  MSXQuotaCoinIcon(
                    logo: logo,
                    symbol: baseCurrency,
                    size: MSXUIConstants.px_16,
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: _buildTitle(context)),
                  _buildCheckIcon(context),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.cvColors().textFirst.s12W400,
                  ),
                ),
                Text(
                  change ?? '--',
                  style: change?.contains('-') == true
                      ? context.cvColors().negative.s12W400
                      : context.cvColors().positive.s12W400,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    if (quote == null) {
      return Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.cvColors().textFirst.s14W600,
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: title,
            style: context.cvColors().textFirst.s14W600,
          ),
          TextSpan(
            text: ' / $quote',
            style: context.cvColors().textSecond.s12W400,
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildCheckIcon(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: SvgPicture.asset(
        selected
            ? context.asset(MsximageAsset.assetSvgMsxQuotaFavEmptyItemCheck)
            : context.assetNoDark(
                MsximageAsset.assetSvgMsxIconsCommonCircleUnselected,
              ),
        width: 20,
        height: 20,
        fit: BoxFit.contain,
      ),
    );
  }
}
