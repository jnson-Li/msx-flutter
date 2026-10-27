import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_form_view.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

/// 无可用合约配置时的表单适配器：只显示未知数值，不创建交易控制器或订阅。
class MSXFuturesUnavailableForm extends StatelessWidget {
  const MSXFuturesUnavailableForm({
    super.key,
    required this.height,
    this.isRwa = false,
    this.alignLeft = true,
    this.feeDeductionDiscountPercent = 0,
    this.isFeeDeductionEnabled = false,
  });

  final double height;
  final bool isRwa;
  final bool alignLeft;
  final double feeDeductionDiscountPercent;
  final bool isFeeDeductionEnabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: height, child: _futuresForm(context));
  }

  // 缺省态通过统一展示层排列禁用控件；只提供占位值，RWA 未知币种统一显示 --。
  Widget _futuresForm(BuildContext context) {
    final strings = context.l10n();
    final unknownBaseUnit = isRwa ? '--' : 'BTC';
    final colors = context.cvColors();
    return MSXFuturesFormView(
      settings: MSXFuturesFormSettings(
        alignLeft: alignLeft,
        children: [
          MSXFuturesSettingPill(text: isRwa ? strings.full_warehouse : '--'),
          MSXFuturesSettingPill(text: isRwa ? '1X' : '--X'),
        ],
      ),
      positionSelector: const MSXFuturesPositionSelector(isOpen: true),
      fields: [
        _futuresField(context, strings.limit_order,
            height: 28, hasDropdown: true),
        _futuresField(context, strings.price, height: 36, unit: 'USDT'),
        _futuresField(context, strings.count,
            height: 36, unit: unknownBaseUnit),
        const MSXFuturesQuantitySlider(),
        if (isRwa)
          MSXTradeFeeDeduction(
            discountPercent: feeDeductionDiscountPercent,
            symbol: '',
            initialEnabled: isFeeDeductionEnabled,
            showWhenNoDiscount: true,
            isEnabled: false,
          ),
        _unavailableValue(context, strings.available, '-- USDT'),
      ],
      footer: [
        const Spacer(),
        for (final isLong in [true, false]) ...[
          _unavailableValue(
              context,
              isLong ? strings.futures_max : strings.futures_empty,
              '-- $unknownBaseUnit'),
          _unavailableValue(context, strings.futures_margin, '-- USDT'),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: MSXFuturesFormOrderButton(
                title: isLong
                    ? strings.futures_buy_open_long
                    : strings.futures_sell_open_short,
                color: isLong ? colors.positiveA40 : colors.negativeA40,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _futuresField(BuildContext context, String label,
      {required double height, String? unit, bool hasDropdown = false}) {
    final colors = context.cvColors();
    return Container(
      height: height,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration:
          futuresFormInputDecoration(context, radius: height == 28 ? 4 : 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: colors.textThird.s12W400)),
          if (unit != null) Text(unit, style: colors.textThird.s12W400),
          if (hasDropdown)
            Icon(Icons.keyboard_arrow_down, size: 18, color: colors.textThird),
        ],
      ),
    );
  }

  Widget _unavailableValue(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(
            child: Text(label, style: context.cvColors().textThird.s12W400)),
        Text(value, style: context.cvColors().textFirst.s12W400),
      ]),
    );
  }
}

/// 合约配置不可用时保留合约盘口结构，避免 RWA 回退为现货盘口样式。
class MSXFuturesUnavailableBook extends StatelessWidget {
  const MSXFuturesUnavailableBook({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final strings = context.l10n();
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Text('--', style: colors.textThird.s10W400),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 30,
              child: Row(
                children: [
                  Text('${strings.price}\n(USDT)',
                      style: colors.textThird.s10W400),
                  const Spacer(),
                  Text('${strings.count}\n(--)',
                      textAlign: TextAlign.right,
                      style: colors.textThird.s10W400),
                ],
              ),
            ),
            const SizedBox(height: 6),
            for (var index = 0; index < 5; index++)
              Expanded(
                child: _bookRow(context, colors.negative),
              ),
            SizedBox(
              height: 48,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('--', style: colors.textFirst.s18W700),
              ),
            ),
            for (var index = 0; index < 5; index++)
              Expanded(
                child: _bookRow(context, colors.positive),
              ),
            SizedBox(
              height: 28,
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('--  ⌄', style: colors.textThird.s10W400),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookRow(BuildContext context, Color priceColor) {
    final colors = context.cvColors();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('--', style: priceColor.s12W400),
        Text('--', style: colors.textThird.s12W400),
      ],
    );
  }
}
