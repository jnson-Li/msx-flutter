import 'package:flutter/material.dart';

class MSXNoGlowScrollBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child; // 移除安卓边缘发光/半圆效果
  }
}