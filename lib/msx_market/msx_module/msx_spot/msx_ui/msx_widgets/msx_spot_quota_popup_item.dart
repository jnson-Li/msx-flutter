import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

/// 现货行情item
class MSXSpotQuotaPopupItem extends StatelessWidget {
  final MSXSpotQuotaListModel bean;
  final int index;
  final MSXSpotQuotaListController? controller;
  final String? convertCoinUnit;
  final VoidCallback onTap;
  final Function() onSelectOptional;
  final bool isShowRank;

  /// 为 true 时即使没有现货列表 controller 也显示收藏星。
  final bool showFavorite;

  const MSXSpotQuotaPopupItem({
    super.key,
    required this.bean,
    required this.index,
    required this.controller,
    required this.convertCoinUnit,
    required this.onTap,
    required this.onSelectOptional,
    this.isShowRank = false,
    this.showFavorite = false,
  });

  static const double _maxCurrencyWidth = 160; // 固定最大宽度，避免屏幕计算

  @override
  Widget build(BuildContext context) {
    // 弹窗 CryptoCell：高 56、左右 12；星标 16 与标题间距 12，右侧价格列 98
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              // 排名数字显示
              Visibility(
                visible: isShowRank,
                child: Container(
                  width: 17,
                  margin: const EdgeInsets.only(right: 12),
                  child: Text(
                    '${index + 1}',
                    style: (index < 3
                        ? context.cvColors().orange.s14W500
                        : context.cvColors().textFirst.s14W500),
                    textAlign: TextAlign.left,
                  ),
                ),
              ),
              Visibility(
                visible: !isShowRank && (showFavorite || controller != null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSelectOptional,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _buildFavoriteIcon(context),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildCurrencyName(context),
                    _buildVolume(context),
                  ],
                ),
              ),
              SizedBox(
                width: 98,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildPrice(context),
                    _buildChangeRate(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFavoriteIcon(BuildContext context) {
    final isFavorite = bean.isOptional == true ||
        controller?.tabBean.id == MSXQuotaItemIdEnum.optional.value;
    return isFavorite
        ? SvgPicture.asset(
            MsximageAsset.assetSvgMsxQuotaFavStarFill,
            width: 16,
            height: 16,
          )
        : SvgPicture.asset(
            MsximageAsset.assetSvgMsxQuotaFavStar,
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
              context.cvColors().textDisable,
              BlendMode.srcATop,
            ),
          );
  }

  Widget _buildCurrencyName(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: _maxCurrencyWidth, // 使用固定宽度，避免屏幕计算
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
                text: bean.baseCurrencyDisplayName ?? '',
                style: context.cvColors().textFirst.s15W500),
            TextSpan(
                text: ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
                style: context.cvColors().textSecond.s12W400),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildPrice(BuildContext context) {
    return Text(
      bean.close ?? '--',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: context.cvColors().textFirst.s15W500,
    );
  }

  /// 名称下方：RWA 按语言展示公司名，普通现货仍展示标的币种。
  Widget _buildVolume(BuildContext context) {
    return Text(
      msxRwaCompanyLabel(
        chinese: MSXAppInfoManager().languageIsChinese(),
        companyNameZh: bean.companyNameZh,
        companyNameEn: bean.companyNameEn,
        baseCurrency: bean.baseCurrency,
      ),
      style: context.cvColors().textSecond.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildChangeRate(BuildContext context) {
    final color = msxPopupChangeTextColor(context, bean.cr);

    return AutoSizeText(
      msxPercentChangeDisplayText(bean.cr),
      textAlign: TextAlign.end,
      style: color.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
