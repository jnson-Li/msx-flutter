import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:flutter_svg/svg.dart';

class MSXKLineBottomActionWidget extends StatelessWidget {
  const MSXKLineBottomActionWidget({
    super.key,
    required this.marketType,
    required this.symbol,
    this.isFutures = false,
    this.isLever = false,
    this.isSpot = false,
    this.onBuy,
    this.onSell,
    this.onFutures,
    this.onMargin,
    this.onSpot,
    this.onEarlyWarning,
    this.isEnableWarning = true,
  });

  final MSXKlineMarketType marketType;
  final String symbol;

  /// 是否支持合约
  final bool isFutures;

  /// 是否支持杠杆
  final bool isLever;

  /// 是否支持现货
  final bool isSpot;

  /// 是否支持预警
  final bool isEnableWarning;

  final VoidCallback? onBuy;
  final VoidCallback? onSell;
  final VoidCallback? onFutures;
  final VoidCallback? onMargin;
  final VoidCallback? onSpot;
  final VoidCallback? onEarlyWarning;

  @override
  Widget build(BuildContext context) {
    String buyTitle;
    String sellTitle;
    switch (marketType) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.onChainType:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.stock:
        buyTitle = context.l10n().flutter_buy;
        sellTitle = context.l10n().flutter_sell;
        break;
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        buyTitle = context.l10n().flutter_futures_open_position;
        sellTitle = context.l10n().flutter_futures_close_position;
        break;
    }

    List<Widget> tradeWidgets = [];

    tradeWidgets.add(
      Expanded(
        child: InkWell(
          onTap: onBuy,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: context.cvColors().main),
            child: Text(
              context.l10n().home_trade,
              style: context.font16().copyWith(
                  color: context.cvColors().textBlack,
                  fontWeight: MSXFontWeightXT.medium),
            ),
          ),
        ),
      ),
    );

    tradeWidgets.add(const SizedBox(width: 16));

    bool isEnableFutures = false;
    bool isEnableLever = false;
    bool isEnableSpot = false;

    switch (marketType) {
      case MSXKlineMarketType.spot:
        isEnableFutures = isFutures;
        isEnableLever = isLever;
        isEnableSpot = false;
        break;
      case MSXKlineMarketType.margin:
        isEnableFutures = isFutures;
        isEnableLever = false;
        isEnableSpot = true;
        break;
      default:
        isEnableFutures = false;
        isEnableLever = false;
        isEnableSpot = false;
        break;
    }

    List<Widget> marketWidgets = [];
    if (isEnableWarning) {
      // marketWidgets.add(const SizedBox(width: 16));
      marketWidgets.add(_iconButton(
        context,
        icon: context.asset(MsximageAsset.assetSvgMsxKEarlyWarning, noDark: true),
        title: context.l10n().early_warning_tab_title,
        onTap: onEarlyWarning,
      ));
    }

    if (isEnableFutures) {
      if (marketWidgets.isEmpty) {
        // marketWidgets.add(const SizedBox(width: 16));
      } else {
        marketWidgets.add(const SizedBox(width: 16));
      }
      marketWidgets.add(_iconButton(
        context,
        icon: context.asset(MsximageAsset.assetSvgMsxKFuturesLogo, noDark: true),
        title: context.l10n().flutter_futures,
        onTap: onFutures,
      ));
    }
    if (isEnableLever) {
      if (marketWidgets.isEmpty) {
        // marketWidgets.add(const SizedBox(width: 16));
      } else {
        marketWidgets.add(const SizedBox(width: 16));
      }
      marketWidgets.add(_iconButton(
        context,
        icon: context.asset(MsximageAsset.assetSvgMsxKLeverLogo),
        title: context.l10n().flutter_margin,
        onTap: onMargin,
      ));
    }
    if (isEnableSpot) {
      if (marketWidgets.isEmpty) {
        // marketWidgets.add(const SizedBox(width: 16));
      } else {
        marketWidgets.add(const SizedBox(width: 16));
      }
      marketWidgets.add(_iconButton(
        context,
        icon: context.asset(MsximageAsset.assetSvgMsxKSpotLogo),
        title: context.l10n().flutter_spot,
        onTap: onSpot,
      ));
    }

    if (marketWidgets.isNotEmpty) {
      marketWidgets.add(const SizedBox(width: 16));
      tradeWidgets.addAll(marketWidgets);
    }

    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        boxShadow: [
          BoxShadow(
            color: context.cvColors().blackShadow,
            offset: const Offset(0, -5),
            blurRadius: 20,
          )
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: tradeWidgets,
            ),
          ),
          Container(height: MediaQuery.of(context).padding.bottom)
        ],
      ),
    );
  }

  Widget _iconButton(BuildContext context,
      {required String icon, required String title, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            icon,
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
                context.cvColors().textFirst, BlendMode.srcATop),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 60),
            child: Text(title,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: context.cvColors().textFirst.s10W400),
          ),
        ],
      ),
    );
  }
}
