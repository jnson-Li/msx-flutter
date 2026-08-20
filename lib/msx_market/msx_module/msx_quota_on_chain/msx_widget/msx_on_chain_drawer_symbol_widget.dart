import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_market_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_favorite/msx_controller/msx_fav_on_chain_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_avatar_widget.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_on_chain_symbol_icon_widget.dart';

class MSXOnChainDrawerSymbolWidget extends StatelessWidget {
  MSXOnChainDrawerSymbolWidget({
    required this.data,
    this.clickSymbolCallback,
  });

  MSXOnChainMarketModel data;
  final ValueChanged<MSXOnChainQuotaModel>? clickSymbolCallback;

  @override
  Widget build(BuildContext context) {
    return _buildItem(context);
  }

  Widget _buildItem(BuildContext context) {
    return Obx(() {
      MSXOnChainQuotaModel symbol = data.symbol;
      MSXOnChainTickerModel? ticker = data.ticker.value;
      return InkWell(
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        onTap: () {
          MSXOnChainTracker.trackButtonClick(
            'OnChain币对选择自选列表点击代币',
            extraData: {
              'symbol': symbol.symbol ?? '',
              'chain': symbol.chain ?? '',
              'address': symbol.contractAddress ?? '',
            },
          );
          clickSymbolCallback?.call(symbol);
        },
        child: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildFav(context),
              _buildIcon(),
              const SizedBox(width: 8),
              _buildNameAndVol(context, ticker),
              const SizedBox(width: 4),
              Expanded(child: Container()),
              _buildPriceAndChange(context, ticker),
            ],
          ),
        ),
      );
    });
  }

  /// 收藏图标
  Widget _buildFav(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 3),
        Expanded(
          child: Obx(() {
            bool isFavorite = data.isFavorite.value;
            return InkWell(
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              onTap: () {
                String event = isFavorite ? 'OnChain币对选择列表取消收藏' : 'OnChain币对选择列表添加收藏';
                MSXOnChainTracker.trackButtonClick(event);
                favOnChainController.setOptional(data, !isFavorite);
              },
              child: Container(
                width: 32,
                alignment: Alignment.centerLeft,
                margin: const EdgeInsets.only(left: 16),
                child: SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxKStar),
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(
                    isFavorite
                        ? context.cvColors().main
                        : context.cvColors().textDisable,
                    BlendMode.srcATop,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  /// 图标
  Widget _buildIcon() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 3),
        MSXOnChainSymbolAvatarWidget(
          name: data.symbol.symbol ?? '',
          chainName: data.symbol.chain ?? '',
          symbolImage: data.symbol.image,
          chainImage: data.symbol.chainImage,
          height: 28,
          width: 28,
          chainWidth: 12,
          chainHeight: 12,
        ),
      ],
    );
  }

  /// 名称 & 成交额
  Widget _buildNameAndVol(
    BuildContext context,
    MSXOnChainTickerModel? ticker,
  ) {
    String? tradingVolume = ticker?.vol ?? data.symbol.formattedTradingVolume;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: kJCScreenUtil.screenWidth - 200,
              ),
              child: Text(
                data.symbol.symbol ?? '',
                style: context.cvColors().textFirst.s16W500,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            MSXOnChainSymbolIconWidget(data: data.symbol),
          ],
        ),
        Text(
          '\$${tradingVolume ?? '--'}',
          style: context.cvColors().textThird.s12W400,
        ),
      ],
    );
  }

  /// 价格 & 涨跌幅
  Widget _buildPriceAndChange(
    BuildContext context,
    MSXOnChainTickerModel? ticker,
  ) {
    Color tickerColor = context.cvColors().textSecond;
    String tickerString = "--";

    double? priceChange = ticker?.priceChange ?? data.symbol.priceChange;
    String? latestPrice = ticker?.displayPrice?.onChainQuantityFormat(showK: false) ??
        data.symbol.displayPrice?.onChainQuantityFormat(showK: false);
    if (priceChange != null) {
      if (priceChange < 0) {
        tickerColor = context.cvColors().negative;
        tickerString = '${priceChange.toDecimalString(scale: 2)}%';
      } else if (priceChange > 0) {
        tickerColor = context.cvColors().positive;
        if (priceChange > MSXQuotaConstants.onChainMaxPriceChange) {
          tickerString = '>${MSXQuotaConstants.onChainMaxDisplayPC}%';
        } else {
          tickerString = '+${priceChange.toDecimalString(scale: 2)}%';
        }
      } else {
        tickerString = "+0%";
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        AutoSizeText(
          maxLines: 1,
          textAlign: TextAlign.end,
          latestPrice ?? '--',
          overflow: TextOverflow.ellipsis,
          style: context.cvColors().textFirst.s16W500,
        ),
        const SizedBox(height: 2),
        Text(
          tickerString,
          style: tickerColor.s12W400,
        )
      ],
    );
  }
}
