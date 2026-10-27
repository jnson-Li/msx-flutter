import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_future_perpetual_tag_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSearchItemUiData {
  final MSXKlineMarketType marketType;
  final String symbol;
  final String marketName;
  final String price;
  final double? ticker;
  final String marginNum;
  bool isFavorites;
  final bool showIndex, showHotIcon;
  final int index;
  final String? desc;
  final String? imgUrl;
  // 标签只看搜索接口原始类型，不使用导航类型或缓存推断永续状态。
  final String? contractType;
  bool get showPerpetualTag => contractType == 'PERPETUAL' || contractType == 'RWA';

  // onChain专用
  final String? contractAddress;
  final String? chain;

  MSXSearchItemUiData(this.marketType,
      this.symbol,
      this.marketName,
      this.price,
      this.ticker,
      this.marginNum,
      this.isFavorites,
      this.showIndex,
      this.showHotIcon,
      this.index,
      this.desc,
      this.imgUrl,
      this.contractAddress,
      this.chain, {this.contractType});
}

class MSXSearchItem extends StatefulWidget {
  const MSXSearchItem({super.key,
    required this.marginNum,
    required this.marketType,
    required this.marketName,
    required this.price,
    required this.ticker,
    required this.isFavorites,
    required this.favoriteChanged,
    required this.showIndex,
    required this.index,
    required this.showHotIcon,
    required this.desc,
    this.searchText,
    this.isDraw,
    this.isTopHot,
    this.imgUrl,
    this.showFavoriteIcon = true,
  });

  final MSXKlineMarketType marketType;
  final String marketName;
  final String price;
  final double? ticker;
  final String marginNum;
  final bool isFavorites;
  final VoidCallbackType<bool> favoriteChanged;
  final bool showIndex, showHotIcon;
  final int index;
  final String? desc;
  final String? searchText;
  final bool? isTopHot;
  final bool? isDraw;
  final String? imgUrl;
  final bool showFavoriteIcon;

  @override
  State<MSXSearchItem> createState() => MSXSearchItemState();
}

class MSXSearchItemState extends State<MSXSearchItem> {

  String toPercentage(double value) {
    return '${(value * 100).toStringAsFixed(2)}%';
  }

  @override
  Widget build(BuildContext context) {
    String titleLeft = widget.marketName;
    String titleLeft2 = widget.marketName;
    Color tickerColor = context
        .cvColors()
        .textThird;
    String tickerString = "--";
    if (widget.ticker == null) {} else if (widget.ticker! < 0) {
      tickerColor = context
          .cvColors()
          .negative;
      tickerString = toPercentage(widget.ticker!);
    } else if (widget.ticker! > 0) {
      tickerColor = context
          .cvColors()
          .positive;
      tickerString = "+${toPercentage(widget.ticker!)}";
    } else {
      tickerString = "0%";
    }
    if (widget.marketType == MSXKlineMarketType.spot ||
        widget.marketType == MSXKlineMarketType.margin) {
      final base = widget.marketName
          .split("_")
          .first;
      final quote = widget.marketName
          .split("_")
          .last;
      final baseConfig =
      MSXCurrencyConfigRepository().getCurrencyConfig(currency: base);
      final quoteConfig =
      MSXCurrencyConfigRepository().getCurrencyConfig(currency: quote);

      titleLeft = baseConfig?.displayName ?? base.toUpperCase();
      titleLeft2 = "/${quoteConfig?.displayName ?? quote.toUpperCase()}";
    } else if (widget.marketType == MSXKlineMarketType.cType ||
        widget.marketType == MSXKlineMarketType.uType) {
      titleLeft = widget.marketName.replaceAll("_", "").toUpperCase();
      titleLeft2 = "${context
          .l10n()
          .market_future_swap_short}";
    } else if (widget.marketType == MSXKlineMarketType.deCType ||
        widget.marketType == MSXKlineMarketType.deUType) {
      titleLeft = widget.marketName.replaceAll("_", "").toUpperCase();
      titleLeft2 = widget.desc ?? "";
    }
    Widget indexWidget;

    if (widget.showIndex) {
      indexWidget = Row(
        children: [
          Container(
            height: 20,
            width: 17,
            alignment: Alignment.centerLeft,
            child: Center(
              child: Text(
                "${widget.index + 1}",
                textAlign: TextAlign.start,
                style: (widget.showHotIcon && widget.index < 3)
                    ? context.cvColors().textWarning.s14W500
                    : context.cvColors().textFirst.s14W500,
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      );
    } else {
      indexWidget = const SizedBox.shrink();
    }

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          indexWidget,
          _favoriteWidget(),
          _nameWidget(titleLeft, titleLeft2),
          Expanded(child: Container()),
          _priceAndChange(tickerString, tickerColor),
        ],
      ),
    );
  }

  Widget _priceAndChange(String tickerString, Color tickerColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.isDraw == true
              ? widget.price.toIndentString() ?? '--'
              : widget.price,
          style: context
              .cvColors()
              .textFirst
              .s16W500,
        ),
        Text(
          tickerString,
          style: tickerColor.s12W400,
        )
      ],
    );
  }

  Widget _favoriteWidget() {
    return Visibility(
      visible: widget.showFavoriteIcon,
      child: Row(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                // _isFavorite = !_isFavorite;
                widget.favoriteChanged(!widget.isFavorites);
              });
            },
            child: widget.isFavorites
                ? SvgPicture.asset(
              MsximageAsset.assetSvgMsxQuotaFavStarFill,
              width: 16,
              height: 16,
            )
                : SvgPicture.asset(
              MsximageAsset.assetSvgMsxQuotaFavStar,
              fit: BoxFit.fill,
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context
                    .cvColors()
                    .textDisable,
                BlendMode.srcATop,
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  Widget _nameWidget(String leftText, String rightText) {
    if (widget.marketType == MSXKlineMarketType.cType ||
        widget.marketType == MSXKlineMarketType.uType) {
      return MSXPerpetualTagWidget(
        leftTitle: leftText,
        shouldAddSizedBox: true,
        spacing: 4,
        rightTitle: rightText,
      );
    } else {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _nameLeft(leftText),
          const SizedBox(width: 4),
          _nameRight(rightText),
        ],
      );
    }
  }

  Widget _nameLeft(String text) {
    return Text(
      text,
      style: context.cvColors().textFirst.s16W500,
      strutStyle: const StrutStyle(
        forceStrutHeight: true,
      ),
    );
  }

  Widget _nameRight(String text) {
    return Text(
      text,
      style: context.cvColors().textThird.s12W400,
    );
  }
}
