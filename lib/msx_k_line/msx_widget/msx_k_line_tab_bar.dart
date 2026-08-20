import 'package:flutter/material.dart';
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
  double get maxExtent => 40.0;

  @override
  double get minExtent => 40.0;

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
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: 4,
      ),
      child: ValueListenableBuilder(
        valueListenable: _currentIndex,
        builder: (_, value, __) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Wrap(
              spacing: 4,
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
          return Row(
            mainAxisSize: MainAxisSize.min,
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
          );
        },
      ),
    );
  }
}

class MSX_TabItem extends StatelessWidget {
  final String title;
  final bool isSelected;
  final GestureTapCallback? onTap;

  const MSX_TabItem({
    required this.title,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isSelected ? context.cvColors().bgSecond : Colors.transparent;
    final style = isSelected
        ? context.cvColors().textFirst.s12W500
        : context.cvColors().textThird.s12W500;
    return UnconstrainedBox(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: bgColor,
          ),
          child: Text(
            title,
            style: style,
          ),
        ),
      ),
    );
  }
}
