import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 合约表单的统一展示层：只编排控件和样式，不读取账户、币对或交易状态。
/// 正式表单传入交互控件；无配置表单传入禁用控件，沿用相同的层级与间距。
class MSXFuturesFormView extends StatelessWidget {
  const MSXFuturesFormView({
    super.key,
    required this.settings,
    required this.positionSelector,
    required this.fields,
    required this.footer,
  });

  final Widget settings;
  final Widget positionSelector;
  final List<Widget> fields;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        settings,
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: positionSelector,
        ),
        ...fields,
        ...footer,
      ],
    );
  }
}

/// 保证金模式与杠杆区：明确物理左右对齐，不受祖先文字方向影响。
class MSXFuturesFormSettings extends StatelessWidget {
  const MSXFuturesFormSettings({
    super.key,
    this.alignLeft = true,
    required this.children,
  });

  final bool alignLeft;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      textDirection: TextDirection.ltr,
      mainAxisAlignment:
          alignLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: [
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          children[index],
        ],
      ],
    );
  }
}

/// 正常与未知数值共用按钮边框；未提供回调时显示为禁用状态。
class MSXFuturesSettingPill extends StatelessWidget {
  const MSXFuturesSettingPill({
    super.key,
    required this.text,
    this.onTap,
  });

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: colors.borderStrong, width: 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text,
            style:
                (onTap == null ? colors.textThird : colors.textFirst).s12W400),
      ),
    );
  }
}

/// 开平仓选择统一使用同一分段控件；配置不可用时禁用点击并保留选中样式。
class MSXFuturesPositionSelector extends StatelessWidget {
  const MSXFuturesPositionSelector({
    super.key,
    required this.isOpen,
    this.onChanged,
  });

  final bool isOpen;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final strings = context.l10n();
    return IgnorePointer(
      ignoring: onChanged == null,
      child: CustomSlidingSegmentedControl<int>(
        height: 28,
        isStretch: true,
        initialValue: isOpen ? 0 : 1,
        children: {
          for (final open in [true, false])
            open ? 0 : 1: Padding(
              padding: const EdgeInsets.all(2),
              child: AutoSizeText(
                open
                    ? strings.flutter_futures_open_position
                    : strings.flutter_futures_close_position,
                minFontSize: 8,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: context.font14().medium().copyWith(
                    color:
                        isOpen == open ? colors.textFirst : colors.textSecond),
              ),
            ),
        },
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: colors.container,
        ),
        thumbDecoration: BoxDecoration(
          color: colors.layerActive,
          borderRadius: BorderRadius.circular(4),
        ),
        onValueChanged: (value) => onChanged?.call(value == 0),
      ),
    );
  }
}

/// 正式输入框与缺省输入框共用主题底色、圆角。
BoxDecoration futuresFormInputDecoration(BuildContext context,
    {double radius = 6}) {
  return BoxDecoration(
    color: context.cvColors().bgInput,
    borderRadius: BorderRadius.circular(radius),
  );
}

/// 数量滑杆统一沿用合约节点样式；无回调时不响应手势、不显示百分比气泡。
class MSXFuturesQuantitySlider extends StatelessWidget {
  const MSXFuturesQuantitySlider(
      {super.key, this.width, this.sliderKey, this.onChanged});

  final double? width;
  final GlobalKey<MSXJCDiamondNodeSlisderState>? sliderKey;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: LayoutBuilder(builder: (context, constraints) {
        return Center(
          child: IgnorePointer(
            ignoring: onChanged == null,
            child: MSXJCDiamondNodeSlisder(
              key: sliderKey,
              width: width ??
                  (constraints.maxWidth - 14).clamp(0, double.infinity),
              bubbleUnit: '%',
              isEnabled: onChanged != null,
              isShowBubble: onChanged != null,
              valueChanged: (value) => onChanged?.call(value),
            ),
          ),
        );
      }),
    );
  }
}

/// 合约下单按钮的统一外观；业务层负责登录、权限及提交校验。
/// 无配置时不传回调，保留胶囊形和标题并在语义层标记为禁用。
class MSXFuturesFormOrderButton extends StatelessWidget {
  const MSXFuturesFormOrderButton({
    super.key,
    required this.title,
    required this.color,
    this.onPressed,
    this.subtitle,
  });

  final String title;
  final Color color;
  final VoidCallback? onPressed;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final white = context.cvColors().white;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          width: double.infinity,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(title, style: white.s14W500.copyWith(height: 1.3)),
              if (subtitle != null) subtitle!,
            ],
          ),
        ),
      ),
    );
  }
}
