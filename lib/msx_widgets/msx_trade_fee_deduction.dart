import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_fee_deduction_info_sheet.dart';

/// 下单面板的手续费抵扣展示，状态由业务层保存并接入下单请求。
class MSXTradeFeeDeduction extends StatefulWidget {
  const MSXTradeFeeDeduction({
    super.key,
    required this.discountPercent,
    required this.symbol,
    this.initialEnabled = false,
    this.mockFallback = false,
    this.showWhenNoDiscount = false,
    this.isEnabled = true,
    this.onChanged,
  });

  final double discountPercent;
  final String symbol;
  final bool initialEnabled;
  final bool mockFallback;
  final bool showWhenNoDiscount;
  final bool isEnabled;
  final ValueChanged<bool>? onChanged;

  @override
  State<MSXTradeFeeDeduction> createState() => _MSXTradeFeeDeductionState();
}

class _MSXTradeFeeDeductionState extends State<MSXTradeFeeDeduction> {
  late bool _enabled = widget.initialEnabled;

  @override
  void didUpdateWidget(covariant MSXTradeFeeDeduction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialEnabled != widget.initialEnabled) {
      _enabled = widget.initialEnabled;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final percent = widget.discountPercent > 0
        ? widget.discountPercent
        : (widget.mockFallback ? 10.0 : widget.discountPercent);
    // 正式比例可用时优先展示接口值；测试期无数据时仅此入口回退 mock 10%。
    final hasDiscount = percent.isFinite && percent > 0 && percent <= 100;
    if (!hasDiscount && !widget.showWhenNoDiscount) {
      return const SizedBox.shrink();
    }
    final percentText = !hasDiscount
        ? null
        : percent == percent.roundToDouble()
        ? percent.toInt().toString()
        : percent.toString();
    final label = context.l10n().trade_fee_deduction;
    final badge = percentText == null
        ? null
        : context.l10n().trade_fee_discount_percent(percentText);

    // 左侧文案和荧光绿标签整体按可用宽度缩放，右侧固定紧凑开关；
    // 狭窄下单面板及较长翻译均不挤占盘口，不触发父面板重建。
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Text(label,
                        style:
                            TextStyle(fontSize: 12, color: colors.textSecond)),
                    if (badge != null) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 3, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB5FF28),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(badge,
                            style: const TextStyle(
                                fontSize: 10, color: Colors.black)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Semantics(
            label: badge == null ? label : '$label $badge',
            child: SizedBox(
              width: 32,
              height: 28,
              child: FittedBox(
                child: CupertinoSwitch(
                  value: _enabled,
                  activeTrackColor: const Color(0xFFB5FF28),
                  inactiveTrackColor: colors.bgThird,
              onChanged: widget.isEnabled
                  ? (value) async {
                    // 普通合约的开关与现货共用费率确认弹窗，取消时不更新本地开关。
                    final confirmed = await MSXFeeDeductionInfoSheet.show(
                      context,
                      requestedEnabled: value,
                      symbol: widget.symbol,
                    );
                    if (!mounted || confirmed == null) return;
                    setState(() => _enabled = confirmed);
                    widget.onChanged?.call(confirmed);
                    }
                  : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
