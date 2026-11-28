import 'package:msx/msx_widgets/msx_duo_trade_layout.dart';
import 'package:msx/msx_widgets/msx_page_spacing.dart';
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
    this.chartBuilder,
  });

  final Widget Function(bool wide)? chartBuilder;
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
        if (chartBuilder != null) {
          return MSXDuoTradeLayout(
            chartBuilder: chartBuilder!,
            formFirst: layout == MSXJCOrderLayoutType.left,
            formFlex: 35,
            bookFlex: 22,
            gap: 16,
            matchBookToFormHeight: true,
            formBuilder: (width) => formBuilder(width, layout),
            bookBuilder: (width) => bookBuilder(width, layout),
          );
        }
        // 表单/盘口保持 35:22 和中间 16 间距，外边距按左右安全区独立调整；
        // 边距放在 Row 外，切换表单左右位置时不会把物理左右的留白颠倒。
        return LayoutBuilder(
          builder: (context, constraints) {
            final padding = MSXPageSpacing.horizontal(context);
            final contentWidth = constraints.maxWidth - padding.horizontal - 16;
            return Container(
              margin: const EdgeInsets.only(top: 10),
              child: Padding(
                padding: padding,
                child: Row(
                  textDirection: layout == MSXJCOrderLayoutType.left
                      ? TextDirection.ltr
                      : TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 35,
                      child: formBuilder(contentWidth * 35 / 57, layout),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 22,
                      child: bookBuilder(contentWidth * 22 / 57, layout),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
