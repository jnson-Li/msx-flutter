import 'package:auto_size_text/auto_size_text.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/**
 *
 * 行情列表右侧 涨跌幅标签
*/

class MSXPercentChangeTag extends StatelessWidget {
  final bool? isOnline; //现货的，isOnline = false 是不可点击状体的颜色，默认true
  final String? change;
  final double? width;
  final double? height;
  final double borderRadius;
  const MSXPercentChangeTag({
    super.key,
    required this.change,
    this.width = 74,
    this.height = 30,
    this.isOnline = true,
    this.borderRadius = 8,
  });

  /// 未上线、0%、`--`、空文案和 null 用禁用灰；下跌用 negative，其余用 positive。
  Color _backgroundColor(BuildContext context) {
    final colors = context.cvColors();
    if (isOnline! == false ||
        msxPercentChangeIsMissing(change) ||
        msxPercentChangeIsZero(change)) {
      return colors.textDisable;
    }
    if (change?.contains('-') == true) {
      return colors.negative;
    }
    return colors.positive;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width!,
      height: height!,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _backgroundColor(context),
        borderRadius: BorderRadius.all(Radius.circular(borderRadius)),
      ),
      child: AutoSizeText(
        msxPercentChangeDisplayText(change),
        minFontSize: 8,
        textAlign: TextAlign.center,
        style: context.font14().copyWith(
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textWhite),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// 弹层涨跌幅文字色。缺失或 0 用 textDisable，下跌用 negative，其余用 positive。
Color msxPopupChangeTextColor(BuildContext context, String? change) {
  final colors = context.cvColors();
  if (msxPercentChangeIsMissing(change) || msxPercentChangeIsZero(change)) {
    return colors.textDisable;
  }
  if (change?.contains('-') == true) {
    return colors.negative;
  }
  return colors.positive;
}

/// 没有可展示的涨跌幅。null、空白和 `--` 这类不含数字的占位都算缺失。
bool msxPercentChangeIsMissing(String? change) {
  if (change == null || change.trim().isEmpty) {
    return true;
  }
  return change.replaceAll(RegExp(r'\D'), '').isEmpty;
}

/// 展示文案是否为 0%。去掉符号、百分号和小数分隔符后只剩 0 才算。
/// `+0.00%`、`0,00%`、`-0.00%` 都算 0；缺失文案不算 0。
bool msxPercentChangeIsZero(String? change) {
  if (change == null || change.isEmpty) {
    return false;
  }
  final digits = change.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) {
    return false;
  }
  return !digits.contains(RegExp(r'[1-9]'));
}

/// 推荐自选卡片上的涨跌幅。缺失和 0 用禁用灰，0 去掉正负号，与行情列表标签一致。
class MSXQuotaChangeLabel extends StatelessWidget {
  const MSXQuotaChangeLabel({
    super.key,
    required this.change,
    this.medium = false,
  });

  final String? change;

  /// 为 true 时使用 12 号中黑，链上和部分首页卡片沿用这个字重。
  final bool medium;

  @override
  Widget build(BuildContext context) {
    final color = msxPopupChangeTextColor(context, change);
    return Text(
      msxPercentChangeDisplayText(change),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: medium ? color.s12W500 : color.s12W400,
    );
  }
}

/// 平盘不展示方向。`+0.00%`、`-0.00%` 显示为 `0.00%`，非 0 和占位文案保持原样。
String msxPercentChangeDisplayText(String? change) {
  final raw = change ?? '--';
  if (!msxPercentChangeIsZero(raw)) {
    return raw;
  }
  return raw.replaceFirst(RegExp(r'^[+-]'), '');
}
