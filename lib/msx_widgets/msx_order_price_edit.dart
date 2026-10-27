import 'package:flutter/material.dart';

/// 委托价格和编辑图标共用点击区域，沿用调用方的文字、图标与间距布局。
class MSXOrderPriceEdit extends StatelessWidget {
  const MSXOrderPriceEdit({
    super.key,
    required this.price,
    required this.editIcon,
    required this.onTap,
  });

  final Widget price;
  final Widget editIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // 不支持改单时只保留原价格；可改单时整组响应点击，包含两者之间的空隙。
    // 不添加 padding 或最小尺寸，避免影响现有价格对齐、行高及卡片高度。
    if (onTap == null) return price;
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [price, editIcon],
      ),
    );
  }
}
