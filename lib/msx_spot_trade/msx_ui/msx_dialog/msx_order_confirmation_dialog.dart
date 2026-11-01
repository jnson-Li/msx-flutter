import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_pair_labels.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_dialog/msx_order_type_select_dialog.dart';

Future showOrderConfirmationDialog(BuildContext context,
    {String? symbol,
    MSXSpotMarketConfig? symbolConfig,
    int? state,
    required MSXSpotDoOrderModel orderType,
    String? triggerPrice,
    String? price,
    String? amount,
    String? volume,
    String? fee,
    String? total,
    String? serialId,
    String? esFee, //预估手续费，弹框不再展示，保留入参避免调用方改动
    required int amountIndex,
    required MSXJCFuturesTrackType trackType,
    String? trackTypeValue, //回调幅度的值
    String? activationPrice //激活价格
    }) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MSXOrderConfirmationDialog(
            symbol: symbol,
            symbolConfig: symbolConfig,
            state: state,
            orderType: orderType,
            triggerPrice: triggerPrice,
            price: price,
            amount: amount,
            volume: volume,
            fee: fee,
            esFee: esFee,
            total: total,
            serialId: serialId,
            amountIndex: amountIndex,
            trackType: trackType,
            activationPrice: activationPrice,
            trackTypeValue: trackTypeValue);
      });
}

class MSXOrderConfirmationDialog extends StatefulWidget {
  final String? symbol; //市场名称

  final int? state; //买入，卖出
  final MSXSpotDoOrderModel orderType; //限价单，市价单,止盈止损，跟踪委托
  final String? triggerPrice; //触发价
  final String? price; //委托价格
  final String? amount; //数量
  final String? volume; //成交额
  final String? fee; //手续费

  final String? total; //总计
  final String? serialId; //id
  final String? esFee; //预估手续费，弹框不再展示
  final MSXSpotMarketConfig? symbolConfig;

  final int amountIndex;
  //跟踪委托
  final MSXJCFuturesTrackType trackType; //跟踪委托类型

  final String? activationPrice; //激活价格
  final String? trackTypeValue; //回调幅度的值
  const MSXOrderConfirmationDialog(
      {super.key,
      this.symbol,
      this.symbolConfig,
      this.state,
      required this.orderType,
      this.triggerPrice,
      this.price,
      this.amount,
      this.volume,
      this.fee,
      this.total,
      this.serialId,
      this.esFee,
      required this.amountIndex,
      required this.trackType,
      this.activationPrice,
      this.trackTypeValue});

  @override
  State<StatefulWidget> createState() => MSXOrderConfirmationDialogState();
}

class MSXOrderConfirmationDialogState
    extends State<MSXOrderConfirmationDialog> {
  bool checkBox = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 父页面已传入当前产品的交易对配置，不再用普通现货币种缓存拼名称。
    final labels = MSXSpotPairLabels(config: widget.symbolConfig, symbol: widget.symbol);
    final baseCurrency = labels.base;
    final quoteCurrency = labels.quote;
    final isBuy = widget.state == 0;
    final isTracking = widget.orderType == MSXSpotDoOrderModel.tracking;
    final isProfitLoss = widget.orderType == MSXSpotDoOrderModel.profitLoss;
    final isLimitOrProfit =
        widget.orderType == MSXSpotDoOrderModel.limit || isProfitLoss;

    // 确认单仅展示交易对与委托字段；抵扣设置统一在交易页面修改，行距为 8。
    final infoRows = <Widget>[
      _symbolRow(colors, baseCurrency, quoteCurrency, isBuy),
      _infoRow(
        colors,
        context.l10n().jc_type,
        (widget.symbolConfig?.isCallAuction ?? false)
            ? context.l10n().trade_listing_title
            : widget.orderType.getTypeName(context),
      ),
      if (isTracking)
        _infoRow(
          colors,
          context.l10n().futures_callback_amplitude,
          widget.trackType == MSXJCFuturesTrackType.ratio
              ? '${widget.trackTypeValue}%'
              : '${widget.trackTypeValue} $quoteCurrency',
        ),
      if (isProfitLoss)
        _infoRow(
          colors,
          context.l10n().jc_trigger_price,
          '${widget.triggerPrice} $quoteCurrency',
        ),
      if (!isTracking)
        _infoRow(
          colors,
          context.l10n().jc_order_price,
          widget.orderType != MSXSpotDoOrderModel.market
              ? '${widget.price} $quoteCurrency'
              : context.l10n().market_price,
        ),
      if (isLimitOrProfit || widget.amountIndex == 0)
        _infoRow(
          colors,
          context.l10n().count,
          '${widget.amount} $baseCurrency',
        ),
      if (isLimitOrProfit || widget.amountIndex == 1)
        _infoRow(
          colors,
          context.l10n().spot_entrust_amount_title,
          '${isLimitOrProfit ? widget.volume : widget.amount} $quoteCurrency',
        ),
      if (widget.activationPrice != null)
        _infoRow(
          colors,
          context.l10n().futures_activate_price,
          '${widget.activationPrice} $quoteCurrency',
        ),
    ];

    return MSXModal(
      title: context.l10n().jc_order_confirmation,
      showDragHandle: true,
      showClose: false,
      showFooter: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.spacing16,
              0,
              MSXUIConstants.spacing16,
              MSXUIConstants.spacing16,
            ),
            child: Column(
              children: [
                for (int i = 0; i < infoRows.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  infoRows[i],
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.spacing16,
              MSXUIConstants.spacing8,
              MSXUIConstants.spacing16,
              MSXUIConstants.spacing16,
            ),
            child: Column(
              children: [
                MSXCheckboxView(
                  value: checkBox,
                  size: 16,
                  paddingTop: 0,
                  onChanged: (value) {
                    setState(() {
                      checkBox = value!;
                    });
                  },
                  title: context.l10n().no_tips_reset,
                  textStyle: colors.textFirst.s14W400.copyWith(height: 1.3),
                  isAutoSize: true,
                ),
                const SizedBox(height: MSXUIConstants.spacing16),
                MSXGeneralButton(
                  label: context.l10n().jc_sure,
                  style: MSXGeneralButtonStyle.primary,
                  size: MSXGeneralButtonSize.s40,
                  maxRadius: true,
                  expanded: true,
                  onTap: () {
                    Navigator.of(context).pop({'isChecked': checkBox});
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _symbolRow(
    MSXColors colors,
    String baseCurrency,
    String quoteCurrency,
    bool isBuy,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$baseCurrency/$quoteCurrency',
            style: colors.textFirst.s16W500.copyWith(height: 1.3),
          ),
          const SizedBox(width: 4),
          Container(
            height: 16,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isBuy ? colors.bgGreen : colors.bgRed,
              borderRadius: BorderRadius.circular(2),
            ),
            child: Text(
              isBuy ? context.l10n().flutter_buy : context.l10n().flutter_sell,
              style: (isBuy ? colors.tradeBuy : colors.tradeSell)
                  .s10W500
                  .copyWith(height: 1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(MSXColors colors, String title, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: colors.textSecond.s14W400.copyWith(height: 1.3),
          ),
        ),
        Text(
          value,
          style: colors.textFirst.s14W500.copyWith(height: 1.3),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
  }
}
