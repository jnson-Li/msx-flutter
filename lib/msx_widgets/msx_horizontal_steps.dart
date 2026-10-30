import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// 水平进度流程组件，用于页面顶部如"选择持卡人 - 绑定卡片 - 绑定成功"等场景。
class MSXHorizontalSteps extends StatelessWidget {
  const MSXHorizontalSteps({
    super.key,
    required this.steps,
    required this.currentStep,
    this.maxLines = 1,
  });

  /// 步骤名称列表
  final List<String> steps;

  /// 当前处于的步骤，从0开始
  final int currentStep;

  /// 步骤名称最大显示行数（默认 1 行，文案较长时可传 2 行）
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double stepWidth = width / steps.length;
        final colors = context.cvColors();

        return Stack(
          children: [
            // 背景连接线
            Positioned(
              top: 11, // 24 / 2 - 1
              left: stepWidth / 2,
              right: stepWidth / 2,
              child: Row(
                children: List.generate(steps.length - 1, (index) {
                  final isCompleted = currentStep > index;
                  return Expanded(
                    child: Container(
                      height: 2,
                      color:
                          isCompleted ? colors.textFirst : colors.borderDefault,
                    ),
                  );
                }),
              ),
            ),
            // 步骤节点（顶部对齐，保证多行标题与单行标题混排时圆圈始终在同一水平线上）
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(steps.length, (index) {
                return SizedBox(
                  width: stepWidth,
                  child: _buildStepItem(context, index, colors),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStepItem(BuildContext context, int index, MSXColors colors) {
    final isCompleted = index < currentStep;
    final isActive = index == currentStep;

    Widget circleContent;
    Color circleColor;

    if (isCompleted) {
      circleColor = colors.textFirst;
      circleContent = Icon(
        Icons.check,
        size: 14,
        color: colors.layerModel,
      );
    } else if (isActive) {
      circleColor = colors.textFirst;
      circleContent = Text(
        '${index + 1}',
        style: TextStyle(
          color: colors.layerModel,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: "Switzer",
        ),
      );
    } else {
      circleColor = colors.borderDefault;
      circleContent = Text(
        '${index + 1}',
        style: TextStyle(
          color: colors.textThird,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: "Switzer",
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
          ),
          child: circleContent,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            steps[index],
            textAlign: TextAlign.center,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textFirst,
              fontSize: 12,
              fontWeight:
                  isActive || isCompleted ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
