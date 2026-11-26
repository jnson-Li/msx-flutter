import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

/// 名称下方的标的代码，与行情列表一致。链上没有独立代码时用名称。
String msxHomeRankingBaseCode({
  String? baseCode,
  String? symbolName,
}) {
  final code = (baseCode ?? symbolName ?? '').trim();
  return code.isEmpty ? '--' : code.toUpperCase();
}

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
    this.baseCode,
    this.logo,
    this.logoWidget,
    this.showLogo = false,
    this.typeName,
    this.nameSuffixWidget,
    this.isOnChain = false,
    this.isStocks = false,
    this.stocksCodeMarket,
    this.onTap,
    this.onLongPressStart,
    this.objId,
    this.objText,
    this.coinType,
  });

  final String symbolName;
  final String? closePrice;
  final String? convertPrice;
  final bool isSpot;
  final String? quoteName;
  final double? change;

  /// 名称下方的标的代码。不传时用 [symbolName]。
  final String? baseCode;
  final String? logo;
  final Widget? logoWidget;
  final bool showLogo;
  final String? typeName;
  final int? pricePrecision;
  final bool isOnChain;
  final bool isStocks;
  final String? stocksCodeMarket;
  final Widget? nameSuffixWidget;
  final Function()? onTap;
  final GestureLongPressStartCallback? onLongPressStart;
  final String? objId;
  final String? objText;
  final String? coinType;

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
      onLongPressStart: onLongPressStart,
      behavior: HitTestBehavior.opaque,
      // CryptoCell：高 60；logo 24 间距 8，涨跌幅 76×28 圆角 6
      child: Container(
        height: 60,
        alignment: Alignment.center,
        child: Row(
          children: [
            if (_shouldShowLogo()) ...[
              logoWidget ??
                  MSXQuotaCoinIcon(
                    logo: logo,
                    symbol: symbolName,
                    size: MSXUIConstants.px_24,
                  ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 短名称腾出的空间留在两列之间，最新价与第二行价格共用右边缘。
                      Flexible(child: _buildNameWidget(context)),
                      Expanded(child: _buildClosePrice(context)),
                    ],
                  ),
                  // 第二行与行情列表一致：左侧标的代码，右侧法币折合。
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isStocks
                              ? (stocksCodeMarket ?? '--')
                              : msxHomeRankingBaseCode(
                                  baseCode: baseCode,
                                  symbolName: symbolName,
                                ),
                          style: context.cvColors().textSecond.s12W400,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _buildConvertPrice(context),
                    ],
                  ),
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

  bool _shouldShowLogo() {
    if (isStocks) {
      return false;
    }
    return logoWidget != null || showLogo || !isOnChain;
  }

  Widget _buildNameWidget(BuildContext context) {
    if (isSpot) {
      return _buildSpotSymbolWidget(context, symbolName, quoteName ?? '');
    }
    if (isOnChain) {
      return _buildOnChainSymbolWidget(context, symbolName);
    }
    if (isStocks) {
      return _buildStockSymbolWidget(context, symbolName, quoteName ?? '');
    }
    // 合约标签保留完整文案，长币对仅在名称区域省略，避免把右侧价格挤到零宽。
    return LayoutBuilder(builder: (context, constraints) {
      final badge = TextPainter(
        text: TextSpan(
            text: typeName ?? '',
            style: DefaultTextStyle.of(context).style.merge(
                context.cvColors().textFirst.s10W400.copyWith(height: 1.3))),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final badgeWidth = badge.width + 8;
      badge.dispose();
      return MSXPerpetualTagWidget(
        leftTitle: symbolName,
        leftTextStyle: context.cvColors().textFirst.s15W500,
        nameMaxWidth: (constraints.maxWidth - badgeWidth - 4)
            .clamp(0.0, double.infinity),
        shouldAddSizedBox: true,
        rightTitle: typeName ?? '',
      );
    });
  }

  Widget _buildOnChainSymbolWidget(BuildContext context, String baseName) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: kJCScreenUtil.screenWidth - 220,
            ),
            child: Text(
              baseName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textFirst.s15W500,
            ),
          ),
        ),
        if (nameSuffixWidget != null) nameSuffixWidget!,
      ],
    );
  }

  /// 现货：BTC 15/500 + /USDT 13/400，基线间距 2
  Widget _buildSpotSymbolWidget(
    BuildContext context,
    String baseName,
    String quoteName,
  ) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: kJCScreenUtil.screenWidth - 220,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              baseName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textFirst.s15W500,
            ),
          ),
          if (quoteName.isNotEmpty) ...[
            const SizedBox(width: 2),
            Text(
              '/$quoteName',
              style: context.cvColors().textSecond.s13W400,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStockSymbolWidget(
    BuildContext context,
    String baseName,
    String quoteName,
  ) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: kJCScreenUtil.screenWidth - 220,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              baseName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textFirst.s15W500,
            ),
          ),
          if (quoteName.isNotEmpty) ...[
            const SizedBox(width: 2),
            Text(
              '/$quoteName',
              style: context.cvColors().textSecond.s13W400,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildClosePrice(BuildContext context) {
    final groupingSeparator = MSXAppInfoManager().groupSeparator();
    final decimalSeparator = MSXAppInfoManager().decimalSeparator();
    return AutoSizeText(
      (pricePrecision == null
              ? closePrice
              : closePrice?.toDecimalString(
                  minDigits: pricePrecision!,
                  scale: pricePrecision!,
                  mDecimalSeparator: decimalSeparator,
                  mGroupingSeparator: groupingSeparator)) ??
          '--',
      maxLines: 1,
      textAlign: TextAlign.end,
      style: context.cvColors().textFirst.s15W500,
    );
  }

  Widget _buildConvertPrice(BuildContext context) {
    return Text(
      convertPrice ?? '--',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.cvColors().textSecond.s12W400,
    );
  }

  /// 涨跌幅
  Widget _changeWidget(BuildContext context, double? change) {
    String changeRate = change != null
        ? '${change < 0 ? '' : '+'}${stringToPercentValue(change.toString())}'
        : '--';
    if (isOnChain &&
        change != null &&
        change * 100 > MSXQuotaConstants.onChainMaxPriceChange) {
      changeRate = '>${MSXQuotaConstants.onChainMaxDisplayPC}%';
    }

    return MSXPercentChangeTag(
      change: changeRate,
      width: 76,
      height: 28,
      borderRadius: 6,
    );
  }
}
