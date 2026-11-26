import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

// ──────────────────────────────────────────────
// 【RN 卡券中心】筛选栏（对应 RN 项目 src/views/card-center 的 CardCouponFilterBar）
// 与原生「我的卡券」页（本目录 MSXCouponCenterMainPage 系列）为两套独立实现，请勿混淆。
// ──────────────────────────────────────────────

/// 卡券筛选选项数据结构
class MSXCouponFilterOption {
  final String key;
  final String label;

  const MSXCouponFilterOption({required this.key, required this.label});
}

/// 卡券筛选栏，展示类型和状态两个下拉触发按钮。
///
/// [variant] 为 'center'（卡券页，双按钮）或 'record'（记录页，单按钮）。
/// 按钮样式：圆角边框，含向下箭头，选中时箭头旋转 180°。
class MSXCouponFilterBar extends StatelessWidget {
  /// 'center' = 双按钮（类型+状态），'record' = 单按钮（仅类型）
  final String variant;

  /// 类型筛选标签文字
  final String typeLabel;

  /// 状态筛选标签文字（仅 center 模式显示）
  final String? statusLabel;

  /// 当前展开的 Sheet 标识（'type' / 'status' / null）
  final String? activeSheet;

  /// 点击类型按钮
  final VoidCallback? onPressType;

  /// 点击状态按钮（仅 center 模式）
  final VoidCallback? onPressStatus;

  const MSXCouponFilterBar({
    super.key,
    this.variant = 'center',
    required this.typeLabel,
    this.statusLabel,
    this.activeSheet,
    this.onPressType,
    this.onPressStatus,
  });

  @override
  Widget build(BuildContext context) {
    final isRecord = variant == 'record';

    if (isRecord) {
      // 记录页：仅类型按钮，无水平 padding（外层已有）
      return Row(
        children: [
          _buildTrigger(
            context: context,
            label: typeLabel,
            sheetKey: 'type',
            onPress: onPressType,
          ),
        ],
      );
    }

    // 卡券页：双按钮，带 padding
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          _buildTrigger(
            context: context,
            label: typeLabel,
            sheetKey: 'type',
            onPress: onPressType,
          ),
          const SizedBox(width: 12),
          _buildTrigger(
            context: context,
            label: statusLabel ?? '',
            sheetKey: 'status',
            onPress: onPressStatus,
          ),
        ],
      ),
    );
  }

  /// 构建单个筛选触发按钮
  Widget _buildTrigger({
    required BuildContext context,
    required String label,
    required String sheetKey,
    VoidCallback? onPress,
  }) {
    final isOpen = activeSheet == sheetKey;

    return GestureDetector(
      onTap: onPress,
      child: Container(
        height: 36,
        constraints: const BoxConstraints(minWidth: 96),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          // border: Border.all(color: context.cvColors().bgStrokePrimaryLine),
          borderRadius: BorderRadius.circular(8),
          color: context.cvColors().bgInput,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 筛选文字
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.cvColors().textFirst.s14W500,
              ),
            ),
            const SizedBox(width: 8),
            // 展开箭头，展开时翻转 180°
            AnimatedRotation(
              turns: isOpen ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color: context.cvColors().textFirst,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
