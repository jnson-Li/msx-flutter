import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_controller/msx_on_chain_k_line_controller.dart';
import 'package:msx/msx_k_line/msx_widget/msx_market_info_widget.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_risk_notice_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_ticker_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_token_detail_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:k_chart/flutter_k_chart.dart';

class MSXOnChainHeaderWidget extends StatelessWidget {
  const MSXOnChainHeaderWidget({
    super.key,
    required this.height,
    required this.quote,
  });

  final double height;

  final String quote;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<MSXOnChainKLineController>()) {
      return const SizedBox.shrink();
    }
    MSXOnChainKLineController kLineController = Get.find<MSXOnChainKLineController>();
    return Obx(() {
      MSXOnChainTokenDetailModel? tokenDetail =
          kLineController.tokenDetail.value;
      return Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GetBuilder<MSXOnChainKLineController>(
            id: MSXOnChainKLineController.tickerDataUpdate,
            builder: (c) {
              MSXOnChainTickerModel? tickerModel = c.ticker;
              Color priceColor = context.cvColors().textFirst;
              String? currentPrice = kLineController.currentPrice ??
                  tokenDetail?.latestPriceInUsdF.toString();
              if (kLineController.lastPrice.isNotEmpty) {
                Decimal price = currentPrice?.decimal ?? Decimal.zero;
                Decimal lastPrice = kLineController.lastPrice.decimal;

                if (price > lastPrice) {
                  priceColor = context.cvColors().positive;
                } else if (price < lastPrice) {
                  priceColor = context.cvColors().negative;
                }
              }

              String? eqPrice;
              var unit = MSXConvertRepository().getLegalTenderUnit();
              if (currentPrice != null) {
                eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
                    coin: quote,
                    amount: currentPrice,
                    fiat: MSXConvertRepository().currency);
                eqPrice = '≈$unit${eqPrice?.onChainQuantityFormat()}';
              }
              double rate =
                  tickerModel?.priceChange ?? tokenDetail?.priceChange ?? 0;
              String? rateStr =
                  '${rate < 0 ? '' : '+'}${rate.toDecimalString(minDigits: 2, scale: 2)}%';
              bool showAlert = MSXOnChainRiskNoticeManager.isLowLiquidity(
                tickerModel: tickerModel,
                tokenDetail: tokenDetail,
              );
              return Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2),
                        SizedBox(
                          height: 34,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              currentPrice?.onChainQuantityFormat() ?? '--',
                              style: priceColor.s26W600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        SizedBox(
                          height: 20,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // 法币币价
                              Text(
                                eqPrice ?? '--',
                                style: (eqPrice == null
                                        ? context.cvColors().textDisable
                                        : context.cvColors().textFirst)
                                    .s12W400,
                              ),
                              const SizedBox(width: 4),
                              // 涨跌幅
                              Expanded(
                                  child: AutoSizeText(
                                rateStr,
                                maxLines: 1,
                                minFontSize: 6,
                                style: (rate < 0
                                        ? context.cvColors().negative
                                        : context.cvColors().positive)
                                    .s12W500,
                              ))
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 16,
                          child: _addressWidgets(context, kLineController.address),
                        ),
                      ],
                    ),
                  ),
                  MSXMarketInfoWidget(
                    item1Title: context.l10n().k_line_24h_vol.format([quote]),
                    item1Value: tickerModel?.vol ??
                        tokenDetail?.formattedTradingVolume ??
                        '--',
                    item2Title: '${context.l10n().on_chain_kline_liquidity_label}(USDT)',
                    icon2: showAlert ? SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxKLiquidityWarning, noDark: true),
                      width: 12,
                      height: 12,
                      fit: BoxFit.scaleDown,
                    ) : null,
                    item2Value:  tickerModel?.poolCap ??
                        tokenDetail?.formattedPoolCap ??
                        '--',
                    onTapItem2: (){
                      if (showAlert) {
                        MSXOnChainRiskNoticeManager.showLiquidityDialog(context);
                      }
                    },
                    item3Title:
                    '${context.l10n().k_line_introduction_market_cap}($quote)',
                    item3Value:
                    tickerModel?.marketCap ??
                        tokenDetail?.formattedFullyMarketCap ??
                        '--',
                    item4Title: context.l10n().on_chain_kline_holder_numbers,
                    item4Value:
                    tickerModel?.holders ??
                        tokenDetail?.numberOfHolder?.toString() ??
                        '--',
                  ),
                ],
              );
            },
          ),
        );
      }
    );
  }

  /// 板块/标记价格/净值
  Widget _addressWidgets(BuildContext context, String address) {
    return Row(
      children: [
        Text(
          address.omitAddress(),
          style: context.cvColors().textSecond.s12W400,
        ),
        SizedBox(
          width: 4,
        ),
        InkWell(
          onTap: () {
            Clipboard.setData(ClipboardData(text: address));
            XCMToast.success(context.l10n().copy_success);
          },
          child: SvgPicture.asset(
              width: 12,
              height: 12,
              context.assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletCopy),
              // colorFilter: ColorFilter.mode(
              //     context.cvColors().iconFillColor, BlendMode.srcATop)
          ),
        )
      ],
    );
  }

  Widget infoColumn(BuildContext context, String left, String right,
      {bool showAlert = false}) {
    return SizedBox(
      height: 14,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              left,
              style: context.cvColors().textThird.s10W400,
              maxLines: 1,
            ),
          ),
          SizedBox(
            width: 12,
          ),
          Row(
            children: [
              if (showAlert)
                Image.asset(
                        width: 14,
                        height: 14,
                        fit: BoxFit.contain,
                        context.assetNoDark(MsximageAsset.assetPngMsxKAlert))
                    .marginOnly(right: 2),
              Text(
                right,
                style: context.cvColors().textFirst.s10W500,
                maxLines: 1,
              ),
            ],
          )
        ],
      ),
    );
  }
}
