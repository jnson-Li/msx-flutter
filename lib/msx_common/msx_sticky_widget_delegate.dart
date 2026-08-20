import 'package:flutter/material.dart';

class MSXStickyWidgetDelegate extends SliverPersistentHeaderDelegate {
  MSXStickyWidgetDelegate({required this.child});

  final PreferredSizeWidget child;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  double get maxExtent => child.preferredSize.height;

  @override
  double get minExtent => child.preferredSize.height;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return true;
  }
}
