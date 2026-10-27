import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_ui/msx_widget/msx_drawer/msx_future_drawer_search_list_item.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';

/// RWA 合约行情行。字段和合约行一致，长按高亮用 cellClick。
class MSXRwaFuturesQuotaItem extends StatelessWidget {
  const MSXRwaFuturesQuotaItem({
    super.key,
    required this.bean,
    required this.convertCoinUnit,
    this.highlighted = false,
  });

  final MSXFuturesQuotaListBean bean;
  final String convertCoinUnit;

  /// 长按收藏气泡打开期间保持 cellClick，和合约列表的按下态一致。
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cvColors().bgFirst,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        color: highlighted ? context.cvColors().cellClick : Colors.transparent,
        child: Row(
          children: [
            MSXQuotaCoinIcon(
              logo: bean.logo,
              symbol: bean.baseCurrency,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildNameAndPrice(context),
                  _buildVolumeAndConvert(context),
                ],
              ),
            ),
            const SizedBox(width: 16),
            MSXPercentChangeTag(
              change: bean.cr,
              width: 76,
              height: 28,
              borderRadius: 6,
            ),
          ],
        ),
      ),
    );
  }

  /// 名称去掉下划线后大写，右侧用永续标签，和合约行情行一致。
  Widget _buildNameAndPrice(BuildContext context) {
    final symbol = bean.symbol?.replaceAll('_', '').toUpperCase() ?? '--';
    return Row(
      children: [
        MSXPerpetualTagWidget(
          leftTitle: symbol,
          leftTextStyle: context.cvColors().textFirst.s15W500,
          shouldAddSizedBox: true,
          rightTitle: context.l10n().market_future_swap_short,
          type: getDrawerIconType(bean),
        ),
        Expanded(
          child: Text(
            bean.close ?? '--',
            maxLines: 1,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textFirst.s15W500,
          ),
        ),
      ],
    );
  }

  /// 名称下方按语言展示公司名，右侧仍是折合价。
  Widget _buildVolumeAndConvert(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            msxRwaCompanyLabel(
              chinese: MSXAppInfoManager().languageIsChinese(),
              companyNameZh: bean.companyNameZh,
              companyNameEn: bean.companyNameEn,
              baseCurrency: bean.baseCurrency,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textSecond.s12W400,
          ),
        ),
        Text(
          bean.convert == null ? '--' : '$convertCoinUnit${bean.convert}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.cvColors().textSecond.s12W400,
        ),
      ],
    );
  }
}
