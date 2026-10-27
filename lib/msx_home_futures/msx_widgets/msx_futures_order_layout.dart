import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

typedef MSXFuturesOrderPanelBuilder = Widget Function(
  double width,
  MSXJCOrderLayoutType layout,
);

/// 下单表单和盘口只监听布局偏好，缓存页面无需等待路由回调或行情刷新。
class MSXFuturesOrderLayout extends StatelessWidget {
  const MSXFuturesOrderLayout({
    super.key,
    required this.preference,
    required this.formBuilder,
    required this.bookBuilder,
  });

  final ValueListenable<int?> preference;
  final MSXFuturesOrderPanelBuilder formBuilder;
  final MSXFuturesOrderPanelBuilder bookBuilder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: preference,
      builder: (context, value, child) {
        final layout =
            MSXJCOrderLayoutType.fromInt(value) ?? MSXJCOrderLayoutType.left;
        // 保持表单/盘口 35:22 的宽度比例及两侧、中间各 16px 间距。
        // 使用物理左右方向，语言 RTL 设置不会颠倒用户选择的下单位置。
        final contentWidth = MediaQuery.sizeOf(context).width - 16 * 3;
        return Container(
          margin: const EdgeInsets.only(top: 10),
          child: Row(
            textDirection: layout == MSXJCOrderLayoutType.left
                ? TextDirection.ltr
                : TextDirection.rtl,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 16),
              Expanded(
                flex: 35,
                child: formBuilder(contentWidth * 35 / 57, layout),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 22,
                child: bookBuilder(contentWidth * 22 / 57, layout),
              ),
              const SizedBox(width: 16),
            ],
          ),
        );
      },
    );
  }
}
