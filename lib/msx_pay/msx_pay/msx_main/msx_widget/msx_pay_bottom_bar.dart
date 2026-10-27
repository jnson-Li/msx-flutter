import 'dart:ui';

import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXPayBottomBar extends StatelessWidget {
  static const double totalHeight = 56.0;

  final List<MSXPayBottomBarTabItem> tabs;
  final int selectedIndex;
  final Function(int) onTabSelected;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? backgroundColor;
  final double height;
  final EdgeInsets padding;

  const MSXPayBottomBar({
    Key? key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    this.activeColor = Colors.orange,
    this.inactiveColor,
    this.backgroundColor,
    this.height = 56,
    this.padding = const EdgeInsets.all(4),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // final offset = (MediaQuery.of(context).size.width - 279) * 0.5;
    const double offset = 16;
    return Container(
        margin: const EdgeInsets.fromLTRB(offset, 0, offset, 20),
        height: totalHeight,
        child: ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(35), bottom: Radius.circular(35)),
            child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Stack(children: [
                  Positioned(
                      left: 1,
                      right: 1,
                      top: 1,
                      bottom: 1,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(35), bottom: Radius.circular(35)),
                        child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(35),
                                  bottom: Radius.circular(35),
                                ),
                                border: Border.all(
                                  color: Colors.white.withAlpha(100),
                                  width: 0.5,
                                ),
                              ),
                            )),
                      )),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0x33BDBDBD).withAlpha(100),
                      ),
                    ),
                  ),
                  Container(
                    height: height - 0.5,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(35), bottom: Radius.circular(35)),
                      color: Colors.transparent,
                      border: Border(
                        left: BorderSide(
                          color: Colors.white.withAlpha(65),
                          width: 1,
                        ),
                        bottom: BorderSide(
                          color: Colors.white.withAlpha(65),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0.5,
                    top: 0,
                    height: height - 0.5,
                    child: Container(
                      height: height - 0.5,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                            top: Radius.circular(35), bottom: Radius.circular(35)),
                        color: Colors.transparent,
                        border: Border(
                          right: BorderSide(
                            color: Color(0xFFBDBDBD),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 1,
                    top: 0,
                    height: height - 1,
                    child: Container(
                      height: height - 0.5,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(35), bottom: Radius.circular(35)),
                        color: Colors.transparent,
                        border: Border(
                          right: BorderSide(
                            color: const Color(0x55BDBDBD).withAlpha(100),
                            width: 0.5,
                          ),
                          top: BorderSide(
                            color: const Color(0x55BDBDBD).withAlpha(100),
                            width: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0.5,
                    top: 0,
                    child: Container(
                      height: height * 0.5,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(35), bottom: Radius.circular(0)),
                        color: Colors.transparent,
                        border: Border(
                          left: BorderSide(
                            color: const Color(0xFF000000).withAlpha(90),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0.5,
                    bottom: 1,
                    child: Container(
                      height: height * 0.5 - 1,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(0), bottom: Radius.circular(35)),
                        color: Colors.transparent,
                        border: Border(
                          left: BorderSide(
                            color: const Color(0xFF000000).withAlpha(80),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0.5,
                    top: 0,
                    height: height - 1,
                    child: Container(
                      height: height - 1,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(
                            top: Radius.circular(35), bottom: Radius.circular(35)),
                        color: Colors.transparent,
                        border: Border(
                          left: BorderSide(
                            color: Color(0xAABDBDBD),
                            width: 0.5,
                          ),
                          bottom: BorderSide(
                            color: Color(0xAABDBDBD),
                            width: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    height: height,
                    padding: padding,
                    child: _itemViews(),
                  )
                ]))));
  }

  Widget _itemViews() {
    final inactiveColorValue = inactiveColor ?? Colors.grey[700]!;
    final tmp = tabs[selectedIndex];
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(tabs.length, (index) {
                return _buildTabButton(
                  context,
                  index,
                  tabs[index],
                  inactiveColorValue,
                );
              }),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              left: _calculateIndicatorPosition(constraints.maxWidth),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                width: _getItemWidth(selectedIndex),
                height: height - 9,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Container(
                  // width: 112,
                  // color: Colors.red,
                  padding: const EdgeInsets.only(left: 4, right: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                        context.asset(tmp.iconPath, noDark: true),
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().white,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          tmp.label,
                          style: context.cvColors().white.s14W500,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabButton(
      BuildContext context, int index, MSXPayBottomBarTabItem tab, Color inactiveColor) {
    final isSelected = selectedIndex == index;
    const spacePadding = [Offset(6, 11), Offset(6, 8), Offset(8, 6), Offset(11, 6)];
    return InkWell(
      onTap: () => onTabSelected(index),
      child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          width: _getItemWidth(index),
          height: height - padding.vertical,
          child: !isSelected
              ? Container(
                  width: 54,
                  height: 54,
                  child: ClipOval(
                    child: Center(
                      child: SvgPicture.asset(
                        context.asset(tab.iconPath, noDark: true),
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                )
              : Container(
                  width: 112,
                  // color: Colors.red,
                  padding: EdgeInsets.only(
                      left:
                          selectedIndex >= spacePadding.length ? 6 : spacePadding[selectedIndex].dx,
                      right: selectedIndex >= spacePadding.length
                          ? 6
                          : spacePadding[selectedIndex].dy),
                )),
    );
  }

  double _getItemWidth(int index) {
    return index == selectedIndex ? 112 : 54;
  }

  double _calculateIndicatorPosition(double maxWidth) {
    // 计算每个 tab 的基础宽度和间距
    double baseWidth = .0;
    double expandedWidth = 112.0;
    final tmp = padding.horizontal;
    double availableWidth = maxWidth - padding.horizontal;
    const double start = 4;
    const double end = 4;
    // 计算所有非选中项的总宽度
    double totalBaseWidth = baseWidth * (tabs.length - 1) + expandedWidth;
    double spacing = (availableWidth - totalBaseWidth) / (tabs.length - 1);

    // 计算选中项的位置
    double position = padding.left;
    for (int i = 0; i < selectedIndex; i++) {
      position += baseWidth + spacing;
    }

    const double singleItemW = 54.0;
    const double selectedItemW = 112.0;
    const double margin = 4;
    final double space =
        (maxWidth - (tabs.length - 1) * singleItemW - selectedItemW - margin) / (tabs.length - 1);
    return selectedIndex * (space + singleItemW) + margin * 0.5;
    return position;
  }
}

// ========== TabItem 数据模型 ==========
class MSXPayBottomBarTabItem {
  final String iconPath;
  final String label;

  MSXPayBottomBarTabItem({
    required this.iconPath,
    required this.label,
  });
}
