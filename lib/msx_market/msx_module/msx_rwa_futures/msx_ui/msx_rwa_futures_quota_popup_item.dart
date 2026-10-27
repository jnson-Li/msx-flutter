import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list_item.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';

/// RWA 合约弹层行。布局对齐合约弹层：收藏星、无 logo，右侧最新价叠涨跌幅。
class MSXRwaFuturesQuotaPopupItem extends StatelessWidget {
  const MSXRwaFuturesQuotaPopupItem({
    super.key,
    required this.bean,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final MSXFuturesQuotaListBean bean;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final symbol = bean.symbol?.replaceAll('_', '').toUpperCase() ?? '--';
    final base = msxRwaCompanyLabel(
      chinese: MSXAppInfoManager().languageIsChinese(),
      companyNameZh: bean.companyNameZh,
      companyNameEn: bean.companyNameEn,
      baseCurrency: bean.baseCurrency,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggleFavorite,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _favoriteIcon(context),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    MSXPerpetualTagWidget(
                      leftTitle: symbol,
                      leftTextStyle: context.cvColors().textFirst.s15W500,
                      shouldAddSizedBox: true,
                      spacing: 4,
                      rightTitle: context.l10n().market_future_swap_short,
                      type: getDrawerIconType(bean),
                    ),
                    Text(
                      base,
                      style: context.cvColors().textSecond.s12W400,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 98,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AutoSizeText(
                      bean.close ?? '--',
                      maxLines: 1,
                      textAlign: TextAlign.end,
                      style: context.cvColors().textFirst.s15W500,
                    ),
                    AutoSizeText(
                      msxPercentChangeDisplayText(bean.cr),
                      maxLines: 1,
                      minFontSize: 1,
                      textAlign: TextAlign.end,
                      style: msxPopupChangeTextColor(context, bean.cr).s12W400,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _favoriteIcon(BuildContext context) {
    if (bean.isOptional == true) {
      return SvgPicture.asset(
        MsximageAsset.assetSvgMsxQuotaFavStarFill,
        width: 16,
        height: 16,
      );
    }
    return SvgPicture.asset(
      MsximageAsset.assetSvgMsxQuotaFavStar,
      width: 16,
      height: 16,
      colorFilter: ColorFilter.mode(
        context.cvColors().textDisable,
        BlendMode.srcATop,
      ),
    );
  }
}
