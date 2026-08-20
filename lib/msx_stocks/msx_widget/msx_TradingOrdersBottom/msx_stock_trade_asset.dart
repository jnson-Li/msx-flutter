import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_apis/msx_config/msx_stocks_market_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_stock_controller.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_balance_model.dart';

///现货交易页面中的资产页面
class MSXStockTradeAsset extends StatefulWidget {
  const MSXStockTradeAsset({super.key, this.bean, this.currentSymbolConfig});

  ///资产
  final MSXStockAsset? bean;

  ///当前市场和当前市场的配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  @override
  State<StatefulWidget> createState() {
    return MSXStockTradeAssetState();
  }
}

class MSXStockTradeAssetState extends State<MSXStockTradeAsset> {

  @override
  Widget build(BuildContext context) {
    var bean = widget.bean;
    final market = bean?.market?.toUpperCase() == "HK" ? "hkdj": "usdt";
    var config = stocksDataController.getStockCurrency(bean?.currency ?? "--");
    final symbol = "${bean?.currency ?? "--"}_${market}";
    String currencyName = config?.displayNameFirst ?? '';
    bool pledgable = bean?.isStake == 1;
    int maxPrecision = 2;
    return GestureDetector(
      onTap: () {
        final item = MSXStockHoldingItemViewData(
            config?.displayName ?? "--",
            bean?.isStake == 1,
            "${bean?.currency?.toUpperCase() ?? "--"}.${bean?.market ?? "--"}",
            bean?.totalAmount ?? "0",
            bean?.marketValue ?? "0",
            market.toUpperCase(),
            bean?.availableAmount ?? "0",
            bean?.stakeFrozenNum ?? "0.0000",
            bean?.frozenAmount ?? "0",
            symbol);
        context.push(MSXWalletMainRouters.walletStockBillPagePath, extra: item);
      },
      child: Container(
        padding: const EdgeInsets.only(left: 16, top: 16, right: 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          // 股票名称
                          currencyName,
                          style: context.cvColors().textFirst.s14W600,
                        ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Text(
                        // 股票代码+类型
                        '${config?.currency?.toUpperCase() ?? ''}.${config?.market?.toUpperCase()}',
                        style: context.cvColors().textThird.s12W400,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(width: MSXUIConstants.px_4),
                      if (pledgable)
                        Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: MSXUIConstants.px_4,
                                vertical: MSXUIConstants.px_2),
                            decoration: BoxDecoration(
                                color: context
                                    .cvColors()
                                    .textSuccess
                                    .withValues(alpha: 0.08),
                                borderRadius:
                                BorderRadius.circular(MSXUIConstants.px_4)),
                            child: Text(context.l10n().can_stack,
                                style: context
                                    .cvColors()
                                    .textSuccess
                                    .s10W500
                                    .copyWith(height: 1.2))),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: MSXUIConstants.px_8),
                  child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn)),
                )
              ],
            ),
            const SizedBox(
              height: 12,
            ),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    context.l10n().wallet_total_asset,
                    textAlign: TextAlign.start,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    context.l10n().freeze,
                    textAlign: TextAlign.start,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    context.l10n().wallets_avaliable,
                    textAlign: TextAlign.end,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 2,
            ),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AutoSizeText(
                    bean?.totalAmount?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.start,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: AutoSizeText(
                    bean?.frozenAmount?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.start,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: AutoSizeText(
                    bean?.availableAmount
                            ?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.end,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 16,
            ),
            Divider(
              height: 0.5,
              color: context.cvColors().borderSubtle,
            ),
          ],
        ),
      ),
    );
  }
}
