import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 开关确认前展示的费率信息。余额和 maker/taker 费率为临时 mock 值，不发请求。
class MSXFeeDeductionInfoSheet {
  static const mockAvailable = '128.56 MSX';
  static const mockTakerRate = '0.043%';
  static const mockMakerRate = '0.015%';

  /// 点击确定后返回用户刚才选择的状态；下滑或点击遮罩关闭时不改变开关。
  static Future<bool?> show(
    BuildContext context, {
    required bool requestedEnabled,
    required String symbol,
  }) {
    final colors = context.cvColors();
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Figma sheet hierarchy: drag handle, title, three fee rows, primary confirmation.
            SizedBox(
              height: 12,
              width: double.infinity,
              child: Center(
                child: Container(
                  width: 31,
                  height: 3,
                  decoration: BoxDecoration(
                    color: colors.borderDefault,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  sheetContext.l10n().fee_deduction_info_title(symbol),
                  style: colors.textFirst.s18W500,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                children: [
                  _row(
                    sheetContext.l10n().fee_deduction_available_msx,
                    mockAvailable,
                    colors,
                  ),
                  const SizedBox(height: 12),
                  _row('Taker', mockTakerRate, colors),
                  const SizedBox(height: 12),
                  _row('Maker', mockMakerRate, colors),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.textFirst,
                    foregroundColor: colors.bgFirst,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(requestedEnabled),
                  child: Text(sheetContext.l10n().confirm),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _row(String label, String value, MSXColors colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: colors.textSecond.s14W400),
        Text(value, style: colors.textFirst.s14W500),
      ],
    );
  }
}
