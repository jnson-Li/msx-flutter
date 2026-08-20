import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

class MSXRankingListSymbolView extends StatelessWidget {
  MSXRankingListSymbolView({
    super.key,
    required this.symbolName,
    this.closePrice,
    this.convertPrice,
    this.pricePrecision,
    this.isSpot = true,
    this.quoteName,
    this.change,
    this.logo,
    this.logoWidget,
    this.showLogo = false,
    this.typeName,
    this.nameSuffixWidget,
    this.isOnChain = false,
    this.isStocks = false,
    this.stocksCodeMarket,
    this.onTap,
    this.objId,
    this.objText,
    this.coinType,
  });

  String symbolName;
  String? closePrice;
  String? convertPrice;
  bool isSpot;
  String? quoteName;
  double? change;
  String? logo;
  Widget? logoWidget;
  bool showLogo;
  String? typeName;
  int? pricePrecision;
  bool isOnChain;
  bool isStocks;
  String? stocksCodeMarket;
  Widget? nameSuffixWidget;
  Function()? onTap;
  String? objId;
  String? objText;
  String? coinType;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // 发送排行版列表项点击埋点
        if (objId != null && objText != null && coinType != null) {
          MSXHomeEventsTracker.trackRankingListItemClick(
            objId: objId!,
            objText: objText!,
            coinType: coinType!,
          );
        }
        // 执行原有的点击回调
        onTap?.call();
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (isSpot)
                    _buildSpotSymbolWidget(
                      context,
                      symbolName,
                      quoteName ?? '',
                      logo,
                    )
                  else if(isOnChain)
                    _buildOnChainSymbolWidget(
                      context,
                      symbolName,
                      quoteName ?? '',
                      logo,
                    )
                  else if(isStocks)
                    _buildStockSymbolWidget(
                      context,
                      symbolName,
                      quoteName ?? '',
                      stocksCodeMarket ?? '--',
                    )
                  else
                    _buildFutureSymbolWidget(
                      context,
                      symbolName,
                      typeName ?? '',
                      logo,
                    ),
                  _buildPriceWidget(context, closePrice, convertPrice),
                ],
              ),
            ),
            const SizedBox(width: 16),
            _changeWidget(context, change),
          ],
        ),
      ),
    );
  }

  Widget _buildOnChainSymbolWidget(
      BuildContext context,
      String baseName,
      String quoteName,
      String? logo,
      ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        logoWidget ?? Visibility(
          visible: showLogo,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              width: 28,
              height: 28,
              child: MSXJCNetWorkImage(
                logo ?? '',
                placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
              ),
            ),
          ),
        ),
        Container(
          constraints: BoxConstraints(
            maxWidth: kJCScreenUtil.screenWidth - 220,
          ),
          child: Text(
            baseName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textFirst.s16W500,
          ),
        ),
        if (nameSuffixWidget != null)
          nameSuffixWidget!,
      ],
    );
  }

  Widget _buildSpotSymbolWidget(
    BuildContext context,
    String baseName,
    String quoteName,
    String? logo,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        logoWidget ?? Visibility(
          visible: showLogo,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              width: 28,
              height: 28,
              child: MSXJCNetWorkImage(
                logo ?? '',
                placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
              ),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(baseName, style: context.cvColors().textFirst.s15W500),
            if (quoteName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text('/$quoteName', style: context.cvColors().textThird.s12W400),
              )
          ],
        ),

      ],
    );
  }

  Widget _buildFutureSymbolWidget(
    BuildContext context,
    String symbolName,
    String typeName,
    String? logo,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AutoSizeText(
          symbolName,
          maxLines: 1,
          style: context.cvColors().textFirst.s16W500,
        ),
        const SizedBox(
          width: 4,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: const BorderRadius.all(
              Radius.circular(3),
            ),
          ),
          child: Text(
            typeName,
            style: context.cvColors().textFirst.s10W400,
          ),
        ),
        // _tagWidget(context, model: model),
      ],
    );
  }

  Widget _buildStockSymbolWidget(
      BuildContext context,
      String baseName,
      String quoteName,
      String codeMarket
      ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: kJCScreenUtil.screenWidth - 220,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                            text: baseName,
                            style: context.cvColors().textFirst.s16W500),
                        TextSpan(
                            text: '/$quoteName',
                            style: context.cvColors().textThird.s12W400),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              codeMarket,
              style: context.cvColors().textThird.s12W400,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          ],
        ),

      ],
    );
  }

  Widget _buildPriceWidget(BuildContext context, String? close, String? convert) {
    final groupingSeparator = MSXAppInfoManager().groupSeparator();
    final decimalSeparator = MSXAppInfoManager().decimalSeparator();

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AutoSizeText(
            (pricePrecision == null ? close : close?.toDecimalString(
                minDigits: pricePrecision!,
                scale: pricePrecision!,
                mDecimalSeparator: decimalSeparator,
                mGroupingSeparator: groupingSeparator)) ?? '--',
            maxLines: 1,
            textAlign: TextAlign.end,
            style: context.cvColors().textFirst.s15W500,
          ),
          if(!isStocks)...[
            Text(
              convert ?? '--',
              style: context.cvColors().textThird.s12W400,
            )
          ]
        ],
      ),
    );
  }

  /// 涨跌幅
  Widget _changeWidget(BuildContext context, double? change) {

    String changeRate =change != null ? '${change < 0 ? '' : '+'}${stringToPercentValue(change.toString())}' : '--';
    final isNegative = changeRate.contains('-') == true;
    final color = isNegative ? context.cvColors().negative : context.cvColors().positive;
    if (isOnChain && change != null && change * 100 > MSXQuotaConstants.onChainMaxPriceChange) {
      changeRate = '>${MSXQuotaConstants.onChainMaxDisplayPC}%';
    }

    return Container(
      width: 74,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: color,
      ),
      child: AutoSizeText(
        changeRate,
        maxLines: 1,
        minFontSize: 8,
        overflow: TextOverflow.ellipsis,
        style: context.cvColors().colorWhite.s14W500.copyWith(height: 1.2),
      ),
    );
  }
}
