import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

const _preferredTopGap = 100.0;

/// 交易 Tab 的全宽币对弹窗，统一遮罩、拖拽柄和内容安全区。
/// [builder] 只提供搜索和列表内容，拖拽柄由弹窗绘制。
Future<T?> showMSXTradePairSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    barrierColor: Colors.black54,
    backgroundColor: context.cvColors().layerModel,
    showDragHandle: false,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    // 使用路由的实际宽度，避免 Material 3 的默认宽度上限和页面安全区缩窄面板。
    constraints: const BoxConstraints(),
    builder: (context) => LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        width: double.infinity,
        // 矮窗口缩小顶部留白，给搜索和列表至少保留四分之三的高度。
        height: constraints.maxHeight -
            math.min(_preferredTopGap, constraints.maxHeight / 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSXCommonDialogHeaderWidget(),
            Expanded(
              child: SafeArea(top: false, child: Builder(builder: builder)),
            ),
          ],
        ),
      ),
    ),
  );
}
