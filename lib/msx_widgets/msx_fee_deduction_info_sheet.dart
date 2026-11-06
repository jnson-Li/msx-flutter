import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_reminder.dart';

/// 确认页预览目标状态的真实费率；预览本身不修改已保存偏好。
class MSXFeeDeductionInfoSheet {
  static Future<bool?> show(
    BuildContext context, {
    required bool requestedEnabled,
    required MSXFeeDeductionOverview overview,
    required String displayName,
    VoidCallback? onBuyMsx,
  }) async {
    final showZeroBalance =
        Decimal.tryParse(overview.available ?? '') == Decimal.zero;
    var buyMsx = false;
    final colors = context.cvColors();
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.layerModel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.9),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              // 费率弹窗仅展示标题、可用余额、原值与折后值及确认按钮。
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: Container(width: 31, height: 3,
                    decoration: BoxDecoration(color: colors.borderDefault,
                      borderRadius: BorderRadius.circular(99)))),
                  const SizedBox(height: 19),
                  Text(sheetContext.l10n().fee_deduction_info_title(displayName),
                      style: colors.textFirst.s18W500.copyWith(height: 1.3)),
                  const SizedBox(height: 24),
                  if (showZeroBalance && onBuyMsx != null) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        buyMsx = true;
                        Navigator.of(sheetContext).pop();
                      },
                      child: MSXReminder(
                        width: double.infinity,
                        itemIcon: MSXReminderItemIcon.navigation,
                        message: sheetContext.l10n().fee_deduction_zero_balance,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  // 四类交易共用服务端折扣比例，以精确十进制百分比展示，不从费率反推。
                  Text(sheetContext.l10n().fee_deduction_discount_label(
                          overview.discountPercent),
                      style: colors.textSecond.s14W400),
                  const SizedBox(height: 12),
                  _row(sheetContext.l10n().fee_deduction_available_msx,
                      '${overview.availableDisplay} ${overview.currency}', colors),
                  const SizedBox(height: 16),
                  // 现货固定取 buy/sell 的 Maker 原值和折后值；合约仅使用顶层四个费率字段。
                  if (!overview.productLine.endsWith('FUTURES')) ...[
                    _rateRow(sheetContext.l10n().fee_deduction_buy_order,
                        overview.buy.maker(false),
                        overview.buy.maker(true),
                        requestedEnabled, colors, 'buy'),
                    const SizedBox(height: 12),
                    _rateRow(sheetContext.l10n().fee_deduction_sell_order,
                        overview.sell.maker(false),
                        overview.sell.maker(true),
                        requestedEnabled, colors, 'sell'),
                  ] else
                    ..._rates(sheetContext, overview.futuresRates, requestedEnabled, colors),
                  const SizedBox(height: 20),
                  SizedBox(height: 40, child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.textFirst,
                      foregroundColor: colors.bgFirst,
                      shape: const StadiumBorder(), elevation: 0),
                    onPressed: () => Navigator.of(sheetContext).pop(requestedEnabled),
                    child: Text(sheetContext.l10n().confirm),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (buyMsx && context.mounted) onBuyMsx?.call();
    return result;
  }

  // 合约方向名称同样跟随弹框语言，保留 Maker/Taker 的业务含义。
  static List<Widget> _rates(BuildContext context, MSXFeeDirectionRates rates, bool discounted,
      MSXColors colors) => [
    _rateRow(context.l10n().fee_deduction_taker, rates.taker(false), rates.taker(true),
        discounted, colors, 'futures-taker'),
    const SizedBox(height: 12),
    _rateRow(context.l10n().fee_deduction_maker, rates.maker(false), rates.maker(true),
        discounted, colors, 'futures-maker'),
  ];

  // 费率顺序固定为原值、折后值；目标状态决定高亮，非目标值置灰并加删除线。
  // 右侧占满分配宽度后贴右缩放，短占位符也与余额对齐；长费率不截断或改变顺序。
  static Widget _rateRow(String label, String original, String discounted,
      bool requestedEnabled, MSXColors colors, String id) => Row(
    key: ValueKey('fee-rate-$id'),
    children: [
      Expanded(child: Text(label, style: colors.textSecond.s14W400)),
      const SizedBox(width: 12),
      Expanded(child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(original, key: ValueKey('fee-rate-$id-original'),
              style: (requestedEnabled ? colors.textSecond : colors.textFirst)
                  .s14W500.copyWith(decoration: requestedEnabled
                      ? TextDecoration.lineThrough : TextDecoration.none)),
          const SizedBox(width: 8),
          Text(discounted, key: ValueKey('fee-rate-$id-discounted'),
              style: (requestedEnabled ? colors.textFirst : colors.textSecond)
                  .s14W500.copyWith(decoration: requestedEnabled
                      ? TextDecoration.none : TextDecoration.lineThrough)),
        ]),
      )),
    ],
  );

  static Widget _row(String label, String value, MSXColors colors) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: colors.textSecond.s14W400),
      const SizedBox(width: 12),
      Expanded(child: Text(value, style: colors.textFirst.s14W500,
          textAlign: TextAlign.right)),
    ],
  );
}
