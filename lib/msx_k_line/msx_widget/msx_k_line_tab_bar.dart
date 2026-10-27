import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXKLineTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabController? controller;
  final List<String> tabs;
  final ValueChanged<int> onChanged;

  const MSXKLineTabBarDelegate({
    this.controller,
    required this.tabs,
    required this.onChanged,
  });

  @override
  double get maxExtent => MSXKLineTabBar.barHeight;

  @override
  double get minExtent => MSXKLineTabBar.barHeight;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return MSXKLineTabBar(
      controller: controller,
      tabs: tabs,
      onChanged: onChanged,
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return true;
  }
}

class MSXKLineTabBar extends StatefulWidget {
  /// 吸顶标签栏整体高度，与 [MSXKLineTabBarDelegate] 的 extent 保持一致
  static const double barHeight = 40.0;

  /// 标签在吸顶区内垂直居中所需的上下留白
  static const double verticalPadding = (barHeight - MSX_TabItem.tabHeight) / 2;

  final TabController? controller;
  final List<String> tabs;
  final ValueChanged<int> onChanged;

  const MSXKLineTabBar({
    super.key,
    this.controller,
    required this.tabs,
    required this.onChanged,
  });

  @override
  State<MSXKLineTabBar> createState() => MSX_KLineTabBarState();
}

class MSX_KLineTabBarState extends State<MSXKLineTabBar> {
  final ValueNotifier<int> _currentIndex = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_handleTabBarChanged);
  }

  @override
  void didUpdateWidget(covariant MSXKLineTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleTabBarChanged);
      widget.controller?.addListener(_handleTabBarChanged);
    }
  }

  void _handleTabBarChanged() {
    if (widget.controller == null) {
      return;
    }
    final indexIsChanging = widget.controller!.indexIsChanging;
    if (indexIsChanging) {
      return;
    }
    final index = widget.controller!.index;
    _currentIndex.value = index;
  }

  @override
  Widget build(BuildContext context) {
    // 标签栏区域：左侧留白 16，标签高 28 且在 40 高的吸顶区内垂直居中，
    // 标签之间间距 16；标签数量变多时可横向滚动，不换行。
    return Container(
      padding: const EdgeInsets.only(
        left: 16,
        top: MSXKLineTabBar.verticalPadding,
        bottom: MSXKLineTabBar.verticalPadding,
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _currentIndex,
        builder: (_, value, __) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Wrap(
              spacing: 16,
              children: List.generate(widget.tabs.length, (index) {
                return MSX_TabItem(
                  title: widget.tabs[index],
                  isSelected: index == value,
                  onTap: () {
                    _currentIndex.value = index;
                    widget.controller?.index = index;
                  },
                );
              }),
            ),
          );
        },
      ),
    );
  }
}

class MSX_TabItem extends StatelessWidget {
  /// 单个标签高度
  static const double tabHeight = 28.0;

  /// 标签左右内边距
  static const double horizontalPadding = 10.0;

  final String title;
  final bool isSelected;
  final GestureTapCallback? onTap;

  const MSX_TabItem({
    super.key,
    required this.title,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 选中态填充组件容器色并保持胶囊圆角，未选中态无底色、文字降到三级色
    final bgColor =
        isSelected ? context.cvColors().container : Colors.transparent;
    final textColor = isSelected
        ? context.cvColors().textFirst
        : context.cvColors().textThird;
    final borderRadius = BorderRadius.circular(tabHeight / 2);
    return UnconstrainedBox(
      child: Material(
        color: bgColor,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Container(
            height: tabHeight,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Text(
              title,
              style: textColor.s12W400,
            ),
          ),
        ),
      ),
    );
  }
}
