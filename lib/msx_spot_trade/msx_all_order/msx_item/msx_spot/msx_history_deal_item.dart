import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_pair_labels.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_common_custom_bottom_sheet.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_widgets/msx_order_summary_row.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stocks_data_controller.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

///历史成交的条目item组件
class MSXHistoryDealItem extends StatelessWidget {
  const MSXHistoryDealItem(
      {super.key,
      this.product = MSXSpotProduct.spot,
      this.itemModel,
      required this.bizType,
      required this.isDetailPage});

  final MSXSpotProduct product;

  /// 历史记录按产品读取缓存，避免 RWA 名称回退为原始 symbol；build 不发请求。
  MSXSpotMarketConfigRepository get marketConfigRepository =>
      MSXSpotMarketConfigRepository.forProduct(product);

  final MSXBizType bizType;

  final MSXSpotDealHistoryItemModel? itemModel;

  final bool isDetailPage;

  String get _roleTitle {
    final role = itemModel?.takerMaker;
    // RWA 接口未提供角色时展示未知，避免把空值误标为 Maker。
    if (product == MSXSpotProduct.rwa && role == null) return '--';
    return role == MSXTakerMaker.taker ? 'Taker' : 'Maker';
  }

  @override
  Widget build(BuildContext context) {
    return isDetailPage ? _getDetailPageBody(context) : _getBody(context);
  }

  Widget _getBody(BuildContext context) {
    MSXSpotMarketConfig? config;
    var itemSymbol = '';
    String quoteCurrency = '';
    String baseCurrency = '';
    String feeCurrency = '';

    if (bizType == MSXBizType.stock) {
      config = stocksDataController.getStockSymbol(itemModel?.symbol ?? '');
      itemSymbol = itemModel?.displayName ?? '';
      quoteCurrency = itemModel?.quoteCurrency?.toUpperCase() ?? '';
      // todo: zoe
      baseCurrency = context.l10n().stock_unit_shares;
      feeCurrency = itemModel?.feeCurrency?.toUpperCase() ?? '';
    } else {
      config = marketConfigRepository
          .peekSpotMarketConfig(symbol: itemModel?.symbol ?? '');
      itemSymbol =
          config?.displayName ?? itemModel?.symbol?.toUpperCase() ?? '';
      // 成交数量和成交额复用当前币对标签，缓存缺少 RWA 时仍保留 AAPL.M。
      // 手续费必须匹配接口的实际扣费币种，不能因买入/卖出方向直接推断。
      final labels = MSXSpotPairLabels(
          config: config, symbol: itemModel?.symbol,
          displayName: itemModel?.displayName);
      quoteCurrency = labels.availableQuoteUnit(MSXCurrencyConfigRepository()
              .getCurrencyConfig(currency: itemModel?.quoteCurrency ?? '')
              ?.displayName);
      baseCurrency = product == MSXSpotProduct.rwa
          ? labels.base
          : labels.availableBaseUnit(MSXCurrencyConfigRepository()
              .getCurrencyConfig(currency: itemModel?.baseCurrency ?? '')
              ?.displayName);
      feeCurrency = _feeCurrencyUnit(labels);
    }

    String side = '';
    Color sideColor;

    if (itemModel?.orderSide == MSXSpotTradeSide.buy.value) {
      side = context.l10n().flutter_buy;
      sideColor = context.cvColors().positive;
    } else {
      side = context.l10n().flutter_sell;
      sideColor = context.cvColors().negative;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().divideSecondLine, width: 0.6))),
      child: Column(
        children: [
          // 交易对：BTC/USDT
          Row(
            children: [
              Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      // 交易对：BTC/USDT or 股票名称
                      itemSymbol,
                      maxLines: 2,
                      style: context.cvColors().textFirst.s14W600,
                    ),
                  ),
                  if (bizType == MSXBizType.stock)
                    Row(
                      children: [
                        const SizedBox(
                          width: 2,
                        ),
                        Text(
                          // 股票代码+类型
                          '${config?.baseCurrency?.toUpperCase() ?? ''}.${config?.market?.toUpperCase()}',
                          style: context.cvColors().textThird.s12W400,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      ],
                    ),
                ],
              )),
              const SizedBox(
                width: 12,
              ),
              Text(
                DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(itemModel?.time ?? 0)),
                style: context.cvColors().textThird.s12W400,
              ),
            ],
          ),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: sideColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                alignment: Alignment.center,
                child: Text(
                  side,
                  style: sideColor.s10W500,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                // 价格（USDT）
                context.l10n().price_with_unit.format([quoteCurrency]),
                style: context.cvColors().textThird.s14W400,
              ),
              Text(
                itemModel?.price?.toDecimalString() ?? '',
                style: context.cvColors().textFirst.s14W400,
              ),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                // 成交数量(%1$s)
                context
                    .l10n()
                    .spot_quantity_with_currency
                    .format([baseCurrency]),
                style: context.cvColors().textThird.s14W400,
              ),
              Text(
                itemModel?.quantity?.toDecimalString() ?? '',
                style: context.cvColors().textFirst.s14W400,
              ),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${context.l10n().fee}($feeCurrency)',
                style: context.cvColors().textThird.s14W400,
              ),
              Text(
                itemModel?.fee ?? '',
                style: context.cvColors().textFirst.s14W400,
              ),
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${context.l10n().total}($quoteCurrency)',
                style: context.cvColors().textThird.s14W400,
              ),
              Text(
                itemModel?.quoteQty?.toDecimalString() ?? '',
                style: context.cvColors().textFirst.s14W400,
              ),
            ],
          ),
          if (bizType != MSXBizType.stock)
            Column(
              children: [
                const SizedBox(
                  height: 8,
                ),
                rowTwoTitleWidget(
                  context: context,
                  leftTitle: context.l10n().spot_role,
                  rightTitle: _roleTitle,
                  leftTitleStyle: context.cvColors().textThird.s14W400,
                  rightTitleStyle: context.cvColors().textFirst.s14W400,
                  onTapTitle: () {
                    _showRoleDialog(context);
                  },
                ),
              ],
            ),

        ],
      ),
    );
  }

  void _showRoleDialog(BuildContext context) {
    showCommonCustomBottomSheetDialog(context,
        title: context.l10n().spot_role,
        custom: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n().fee_dialog_title_1,
              style: context.cvColors().textFirst.s14W500,
            ),
            const SizedBox(
              height: 15,
            ),
            Text(
              context.l10n().fee_dialog_content_1,
              style: context.cvColors().textSecond.s14W400,
            ),
            const SizedBox(
              height: 15,
            ),
            Text(context.l10n().fee_dialog_title_2,
                style: context.cvColors().textFirst.s14W500),
            const SizedBox(
              height: 15,
            ),
            Text(context.l10n().fee_dialog_content_2,
                style: context.cvColors().textSecond.s14W400),
          ],
        ));
  }

  String _feeCurrencyUnit(MSXSpotPairLabels labels) {
    final currency = itemModel?.feeCurrency;
    final cachedName = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: currency ?? '')?.displayName;
    return labels.unitForCurrency(currency, cachedDisplayName: cachedName);
  }

  Widget _getDetailPageBody(BuildContext context) {
    final labels = MSXSpotPairLabels(
        config: marketConfigRepository
            .peekSpotMarketConfig(symbol: itemModel?.symbol ?? ''),
        symbol: itemModel?.symbol, displayName: itemModel?.displayName);
    final feeCurrency = _feeCurrencyUnit(labels);

    // 成交明细与上方订单信息对齐：左右留白20，标签及数值统一14号中等字重，行间净距18。
    // 普通现货和RWA现货共用此布局，保留各产品原有币种标签及角色说明交互。
    return Container(
      margin: const EdgeInsetsDirectional.only(start: 16, top: 12, end: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().copytrade_date_time,
                style: context.cvColors().textSecond.s14W500,
              ),
              Text(
                DateFormat('yyyy-MM-dd HH:mm:ss').format(
                    DateTime.fromMillisecondsSinceEpoch(itemModel?.time ?? 0)),
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          ),
          const SizedBox(
            height: 18,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().price,
                style: context.cvColors().textSecond.s14W500,
              ),
              Text(
                itemModel?.price?.toDecimalString() ?? '',
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          ),
          const SizedBox(
            height: 18,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().wallet_fiat_deposit_amount,
                style: context.cvColors().textSecond.s14W500,
              ),
              Text(
                itemModel?.quantity?.toDecimalString() ?? '',
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          ),
          const SizedBox(
            height: 18,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().spot_entrust_amount_title,
                style: context.cvColors().textSecond.s14W500,
              ),
              Text(
                itemModel?.quoteQty?.toDecimalString() ?? '',
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          ),
          const SizedBox(
            height: 18,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().fee_softnote,
                style: context.cvColors().textSecond.s14W500,
              ),
              Text(
                '${itemModel?.fee} $feeCurrency',
                style: context.cvColors().textFirst.s14W500,
              ),
            ],
          ),
          Offstage(
            offstage: itemModel?.symbolType != 'nft',
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().softnote_serial,
                    style: context.cvColors().textSecond.s14W500,
                  ),
                  Text(
                    itemModel?.nftId ?? '',
                    style: context.cvColors().textFirst.s14W500,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(
            height: 18,
          ),
          rowTwoTitleWidget(
            context: context,
            leftTitle: context.l10n().spot_role,
            rightTitle: _roleTitle,
            leftTitleStyle: context.cvColors().textSecond.s14W500,
            rightTitleStyle: context.cvColors().textFirst.s14W500,
            onTapTitle: () {
              _showRoleDialog(context);
            },
          ),
        ],
      ),
    );
  }
}
