import 'package:msx/msx_widgets/msx_page_spacing.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';

/// 同一份表单、盘口和图表按窗口宽度重新排列，避免展开时生成第二套交易状态。
class MSXDuoTradeLayout extends StatefulWidget {
  const MSXDuoTradeLayout({
    super.key,
    required this.chartBuilder,
    required this.formBuilder,
    required this.bookBuilder,
    this.formFirst = true,
    this.formFlex = 99,
    this.bookFlex = 73,
    this.gap = 0,
    this.matchBookToFormHeight = false,
  });

  final Widget Function(bool wide) chartBuilder;
  final Widget Function(double width) formBuilder;
  final Widget Function(double width) bookBuilder;
  final bool formFirst;
  final int formFlex;
  final int bookFlex;
  final double gap;
  final bool matchBookToFormHeight;

  @override
  State<MSXDuoTradeLayout> createState() => _MSXDuoTradeLayoutState();
}

class _MSXDuoTradeLayoutState extends State<MSXDuoTradeLayout> {
  final _formKey = GlobalKey();
  final _bookKey = GlobalKey();
  final _chartKey = GlobalKey();

  Widget _pairedPanels({
    required Widget form,
    required Widget book,
    required double formWidth,
    required double bookWidth,
    required double gap,
    required bool formFirst,
  }) {
    final bookSpace = bookWidth + gap;
    // 非定位的表单决定 Stack 高度，盘口在同一轮布局收到这个高度。
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: formFirst ? 0 : bookSpace,
            right: formFirst ? bookSpace : 0,
          ),
          child: SizedBox(width: formWidth, child: form),
        ),
        Positioned(
          left: formFirst ? formWidth + gap : 0,
          width: bookWidth,
          top: 0,
          bottom: 0,
          child: book,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = MSXDuoLayout.twoPane(context, constraints);
      // 内容边距与系统避让分离；旋转、分屏后左右各按当前窗口独立计算。
      final padding = MSXPageSpacing.horizontal(context);
      final width = constraints.maxWidth - padding.horizontal - (wide ? 0 : widget.gap);
      // 展开后的下单区约占 30%，限制在 260–300，保证 K 线宽于下单区；
      // 折叠分支继续沿用原表单/盘口比例，不改变输入或用户布局偏好。
      final formWidth = wide
          ? ((width - 16) * .3).clamp(260.0, 300.0)
          : width * widget.formFlex / (widget.formFlex + widget.bookFlex);
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
      // 展开条件由安全区内实际宽度及字号决定；不能再加更高断点，导致 Duo
      // 回退为图下盘口。盘口独立预留外屏级宽度，不随空数据或挂单数量收缩。
      final bookWidth = wide
          ? (width * .2).clamp(200.0 * scale, 220.0 * scale)
          : width - formWidth;
      final form = KeyedSubtree(
        key: _formKey,
        child: MSXDuoPane(child: widget.formBuilder(formWidth)),
      );
      final book = KeyedSubtree(
        key: _bookKey,
        child: MSXDuoPane(child: widget.bookBuilder(bookWidth)),
      );
      final chart = KeyedSubtree(
        key: _chartKey,
        child: MSXDuoPane(child: widget.chartBuilder(wide)),
      );
      if (widget.matchBookToFormHeight) {
        final panels = _pairedPanels(
          form: form,
          book: book,
          formWidth: formWidth,
          bookWidth: bookWidth,
          gap: wide ? 16 : widget.gap,
          formFirst: !wide && widget.formFirst,
        );
        if (wide) {
          return Padding(
            padding: padding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: chart),
                const SizedBox(width: 16),
                panels,
              ],
            ),
          );
        }
        return Column(
          children: [chart, Padding(padding: padding, child: panels)],
        );
      }
      // 宽内屏按 K 线、盘口、下单排列；盘口沿用外屏上下买卖盘，占独立固定宽度。
      // 最窄展开宽度下图表至少 316；周期和指标栏沿用可横向滚动的控件。
      if (wide) {
        return Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: chart),
              const SizedBox(width: 16),
              SizedBox(width: bookWidth, child: book),
              const SizedBox(width: 16),
              SizedBox(width: formWidth, child: form),
            ],
          ),
        );
      }
      // 折叠后保留用户选择的表单左右位置，图表遵循原迷你 K 线偏好。
      return Column(
        children: [
          chart,
          Padding(
            padding: padding,
            child: Row(
              textDirection: widget.formFirst
                  ? TextDirection.ltr
                  : TextDirection.rtl,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: formWidth, child: form),
                SizedBox(width: widget.gap),
                Expanded(child: book),
              ],
            ),
          ),
        ],
      );
    },
  );
}
