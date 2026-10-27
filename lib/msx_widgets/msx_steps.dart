import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// Steps 形态，对应设计稿 Type；horizontal 对应独立水平条
enum MSXStepsType {
  /// 28 图标 + 16 标题，完整步骤
  standard,

  /// 6×12 圆点 + 14 标题，紧凑进度
  dot,

  /// 3 高圆角分段条
  horizontal,
}

/// 步骤状态，对应设计稿 Status
enum MSXStepsStatus {
  /// 已完成
  success,

  /// 进行中
  process,

  /// 尚未开始
  wait,

  /// 业务异常
  error,
}

/// 垂直步骤的一条数据
class MSXStepItem {
  const MSXStepItem({
    this.status = MSXStepsStatus.process,
    this.title,
    this.description,
    this.number,
    this.showLine,
    this.showSmallLine = false,
  });

  final MSXStepsStatus status;
  final String? title;
  final String? description;

  /// Process / Wait 圆圈内数字；空则用列表下标 + 1
  final int? number;

  /// 是否画向下连接线；列表最后一项默认关闭
  final bool? showLine;

  /// 图标上方 4px 短线，对应 Small Line
  final bool showSmallLine;
}

/// 由 Type / Status 推导出的颜色和尺寸，供渲染与单测共用
class MSXStepsVisual {
  const MSXStepsVisual({
    required this.indicatorWidth,
    required this.gap,
    required this.titleSize,
    required this.titleColor,
    required this.descriptionColor,
    required this.lineColor,
    required this.dotColor,
    required this.numberFill,
    required this.numberColor,
    required this.numberBorder,
    required this.icon,
    required this.iconColor,
  });

  final double indicatorWidth;
  final double gap;
  final double titleSize;
  final Color titleColor;
  final Color descriptionColor;
  final Color lineColor;
  final Color dotColor;
  final Color numberFill;
  final Color numberColor;
  final Color? numberBorder;
  final String? icon;
  final Color iconColor;

  static MSXStepsVisual resolve({
    required MSXColors colors,
    required MSXStepsType type,
    required MSXStepsStatus status,
  }) {
    final isDot = type == MSXStepsType.dot;
    final isError = status == MSXStepsStatus.error;
    final isWait = status == MSXStepsStatus.wait;
    final isSuccess = status == MSXStepsStatus.success;
    final active = isSuccess || status == MSXStepsStatus.process;
    final Color titleColor;
    if (isError) {
      titleColor = colors.textError;
    } else if (!isDot && isWait) {
      titleColor = colors.textThird;
    } else {
      titleColor = colors.textFirst;
    }
    final Color lineColor;
    if (isDot) {
      lineColor = isSuccess ? colors.textFirst : colors.borderStrong;
    } else {
      lineColor = active ? colors.textFirst : colors.borderStrong;
    }
    String? icon;
    if (!isDot && isSuccess) {
      icon = MSXSteps.successIcon;
    } else if (!isDot && isError) {
      icon = MSXSteps.errorIcon;
    }
    return MSXStepsVisual(
      indicatorWidth: isDot ? MSXUIConstants.px_6 : MSXUIConstants.px_28,
      gap: isDot ? MSXUIConstants.spacing8 : MSXUIConstants.spacing12,
      titleSize: isDot ? MSXUIConstants.textSize14 : MSXUIConstants.textSize16,
      titleColor: titleColor,
      descriptionColor: colors.textThird,
      lineColor: lineColor,
      dotColor: isError
          ? colors.textError
          : isWait
              ? colors.textThird
              : colors.textFirst,
      numberFill: colors.textFirst,
      numberColor: colors.textInverseMain,
      numberBorder: isWait ? colors.textThird : null,
      icon: icon,
      iconColor: isError ? colors.textError : colors.textFirst,
    );
  }
}

/// 设计系统 Steps 步骤条，还原 Figma MSX Steps
///
/// 垂直默认 Type=Default、宽 350；水平默认 5 段、当前第 0 段 Active。
/// 展示型原子组件，不处理点击。
class MSXSteps extends StatelessWidget {
  const MSXSteps({
    super.key,
    this.type = MSXStepsType.standard,
    this.items = const [MSXStepItem()],
    this.stepCount = 5,
    this.currentStep = 0,
    this.showDescription = true,
    this.width = defaultWidth,
  });

  /// Default / Dot / 水平条
  final MSXStepsType type;

  /// 垂直步骤；空时使用一条 Process 占位
  final List<MSXStepItem> items;

  /// 水平分段数
  final int stepCount;

  /// 水平当前段，从 0 起；小于 0 时全部 Inactive
  final int currentStep;

  /// 垂直描述，对应 Description
  final bool showDescription;

  /// 垂直默认 350；水平传 [double.infinity] 拉满
  final double width;

  static const itemKeyPrefix = 'msx_steps_item_';
  static const titleKey = Key('msx_steps_title');
  static const descriptionKey = Key('msx_steps_description');
  static const iconKey = Key('msx_steps_icon');
  static const numberKey = Key('msx_steps_number');
  static const dotKey = Key('msx_steps_dot');
  static const lineKey = Key('msx_steps_line');
  static const horizontalKey = Key('msx_steps_horizontal');

  static Key itemKey(int index) => Key('$itemKeyPrefix$index');

  static Key horizontalItemKey(int index) =>
      Key('msx_steps_horizontal_item_$index');

  static const defaultWidth = 350.0;
  static const defaultTitle = 'Steps title';
  static const defaultDotTitle = 'Steps text';
  static const defaultDescription = 'Description';

  static const successIcon = 'assets/images/icon/circle_filled_success.svg';
  static const errorIcon = 'assets/images/icon/circle_filled_error.svg';

  int get _safeStepCount => stepCount < 1 ? 1 : stepCount;

  @override
  Widget build(BuildContext context) {
    if (type == MSXStepsType.horizontal) {
      return _horizontal(context.cvColors());
    }
    final steps = items.isEmpty ? const [MSXStepItem()] : items;
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < steps.length; index++)
            _verticalItem(
              context,
              steps[index],
              index,
              steps.length,
            ),
        ],
      ),
    );
  }

  /// 水平条：3 高、圆角 2、段间距 2，当前及之前的段为 Active
  Widget _horizontal(MSXColors colors) {
    return SizedBox(
      key: horizontalKey,
      width: width == defaultWidth ? double.infinity : width,
      child: Row(
        children: [
          for (var index = 0; index < _safeStepCount; index++) ...[
            if (index > 0) const SizedBox(width: MSXUIConstants.spacing2),
            Expanded(
              child: Container(
                key: horizontalItemKey(index),
                height: MSXUIConstants.px_3,
                decoration: BoxDecoration(
                  color: index <= currentStep
                      ? colors.textFirst
                      : colors.borderDefault,
                  borderRadius: BorderRadius.circular(MSXUIConstants.radius2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _verticalItem(
    BuildContext context,
    MSXStepItem item,
    int index,
    int total,
  ) {
    final colors = context.cvColors();
    final visual = MSXStepsVisual.resolve(
      colors: colors,
      type: type,
      status: item.status,
    );
    final showLine = item.showLine ?? (total == 1 || index != total - 1);
    final title = item.title ??
        (type == MSXStepsType.dot ? defaultDotTitle : defaultTitle);
    final description = item.description ?? defaultDescription;
    final number = item.number ?? index + 1;
    // 垂直一步：左侧指示列与文案间距 12/8，文案底留 24 给连接线
    return IntrinsicHeight(
      key: itemKey(index),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: visual.indicatorWidth,
            child: _indicatorColumn(visual, item, number, showLine),
          ),
          SizedBox(width: visual.gap),
          Expanded(
            child: _textColumn(visual, title, description, index),
          ),
        ],
      ),
    );
  }

  Widget _indicatorColumn(
    MSXStepsVisual visual,
    MSXStepItem item,
    int number,
    bool showLine,
  ) {
    return Column(
      children: [
        if (item.showSmallLine)
          Container(
            width: 1,
            height: MSXUIConstants.spacing4,
            color: visual.lineColor,
          ),
        _indicator(visual, item.status, number),
        if (showLine)
          Expanded(
            child: Container(
              key: lineKey,
              width: 1,
              color: visual.lineColor,
            ),
          ),
      ],
    );
  }

  Widget _indicator(MSXStepsVisual visual, MSXStepsStatus status, int number) {
    if (type == MSXStepsType.dot) {
      return SizedBox(
        key: dotKey,
        width: MSXUIConstants.px_6,
        height: MSXUIConstants.px_12,
        child: Center(
          child: Container(
            width: MSXUIConstants.px_6,
            height: MSXUIConstants.px_6,
            decoration: BoxDecoration(
              color: visual.dotColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    if (visual.icon != null) {
      return SizedBox(
        key: iconKey,
        width: MSXUIConstants.px_28,
        height: MSXUIConstants.px_28,
        child: SvgPicture.asset(
          visual.icon!,
          width: MSXUIConstants.px_28,
          height: MSXUIConstants.px_28,
          fit: BoxFit.contain,
          theme: SvgTheme(currentColor: visual.iconColor),
        ),
      );
    }
    // Process / Wait：28 热区里居中 23 数字圆
    return SizedBox(
      key: numberKey,
      width: MSXUIConstants.px_28,
      height: MSXUIConstants.px_28,
      child: Center(
        child: Container(
          width: MSXUIConstants.px_23,
          height: MSXUIConstants.px_23,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: visual.numberBorder == null
                ? visual.numberFill
                : Colors.transparent,
            border: visual.numberBorder == null
                ? null
                : Border.all(
                    color: visual.numberBorder!,
                    width: MSXUIConstants.px_1_5,
                  ),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: (visual.numberBorder == null
                    ? visual.numberColor
                    : visual.numberBorder!)
                .s16W600
                .copyWith(height: 1.3),
          ),
        ),
      ),
    );
  }

  Widget _textColumn(
    MSXStepsVisual visual,
    String title,
    String description,
    int index,
  ) {
    final titleStyle = type == MSXStepsType.dot
        ? visual.titleColor.s14W400.copyWith(height: 1.3)
        : visual.titleColor.s16W500.copyWith(height: 1.3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            bottom: type == MSXStepsType.standard ? MSXUIConstants.spacing4 : 0,
          ),
          child: Text(
            title,
            key: index == 0 ? titleKey : Key('msx_steps_title_$index'),
            style: titleStyle,
          ),
        ),
        if (showDescription) ...[
          if (type == MSXStepsType.dot)
            const SizedBox(height: MSXUIConstants.px_2),
          Text(
            description,
            key: index == 0
                ? descriptionKey
                : Key('msx_steps_description_$index'),
            style: visual.descriptionColor.s12W400.copyWith(height: 1.3),
          ),
        ],
        const SizedBox(height: MSXUIConstants.px_24),
      ],
    );
  }
}
