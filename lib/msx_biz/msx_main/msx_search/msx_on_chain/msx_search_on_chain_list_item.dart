import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_icon_widget.dart';

class MSXSearchOnChainListItem extends StatefulWidget {
  const MSXSearchOnChainListItem({
    super.key,
    required this.data,
    required this.index,
    required this.onChainLogic,
    this.showHot = true,
    this.showFavoriteIcon = true,
  });

  final MSXOnChainQuotaModel data;
  final int index;
  final MSXSearchOnChainController onChainLogic;
  final bool showHot;
  final bool showFavoriteIcon;

  @override
  State<MSXSearchOnChainListItem> createState() => MSX_SearchOnChainListItemState();
}

class MSX_SearchOnChainListItemState extends State<MSXSearchOnChainListItem> {
  @override
  Widget build(BuildContext context) {
    bool isFavorite = favOnChainController.checkOptionStatus(
      widget.data.contractAddress ?? '',
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _favoriteWidget(isFavorite),
          _buildIcon(widget.data),
          const SizedBox(width: 8),
          _buildNameAndVol(),
          Expanded(child: Container()),
          _buildPriceAndChange(),
        ],
      ),
    );
  }

  /// 名称 & 成交额
  Widget _buildNameAndVol() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: kJCScreenUtil.screenWidth - 220,
              ),
              child: Text(
                widget.data.symbol ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.cvColors().textFirst.s16W500,
              ),
            ),
            MSXOnChainSymbolIconWidget(data: widget.data),
          ],
        ),
        Text(
          '\$${widget.data.formattedTradingVolume ?? '--'}',
          style: context.cvColors().textThird.s12W400,
        ),
      ],
    );
  }

  /// 价格 & 涨跌幅
  Widget _buildPriceAndChange() {
    Color tickerColor = context.cvColors().textSecond;
    String tickerString = "--";
    if (widget.data.priceChange == null) {
    } else if (widget.data.priceChange! < 0) {
      tickerColor = context.cvColors().negative;
      tickerString = '${widget.data.priceChange?.toDecimalString(scale: 2)}%';
    } else if (widget.data.priceChange! > 0) {
      tickerColor = context.cvColors().positive;
      if (widget.data.priceChange! > MSXQuotaConstants.onChainMaxPriceChange) {
        tickerString = '>${MSXQuotaConstants.onChainMaxDisplayPC}%';
      } else {
        tickerString = '+${widget.data.priceChange?.toDecimalString(scale: 2)}%';
      }
    } else {
      tickerString = "+0%";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        AutoSizeText(
          maxLines: 1,
          textAlign: TextAlign.end,
          overflow: TextOverflow.ellipsis,
          widget.data.displayPrice?.onChainPriceFormat() ?? '--',
          style: context.cvColors().textFirst.s16W500,
        ),
        Text(
          tickerString,
          style: tickerColor.s12W400,
        )
      ],
    );
  }

  /// 收藏
  Widget _favoriteWidget(bool isFavorite) {
    return Visibility(
      visible: widget.showFavoriteIcon,
      child: Row(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                favOnChainController.setOptionalBySymbol(
                  widget.data,
                  !isFavorite,
                );
              });
            },
            child: isFavorite
                ? SvgPicture.asset(
                    MsximageAsset.assetSvgMsxQuotaFavStarFill,
                    width: 20,
                    height: 20,
                  )
                : SvgPicture.asset(
                    MsximageAsset.assetSvgMsxQuotaFavStar,
                    fit: BoxFit.fill,
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textDisable,
                      BlendMode.srcATop,
                    ),
                  ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  /// 图标
  Widget _buildIcon(MSXOnChainQuotaModel data) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 3),
        MSXOnChainSymbolAvatarWidget(
          name: data.symbol ?? '',
          chainName: data.chain ?? '',
          symbolImage: data.image,
          chainImage: data.chainImage,
          height: 28,
          width: 28,
          chainWidth: 12,
          chainHeight: 12,
        ),
      ],
    );
  }
}
