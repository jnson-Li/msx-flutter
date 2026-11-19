import 'package:flutter/material.dart';

/// 原生福利中心页面已废弃，福利中心改由 H5 承载。
/// 此处仅保留页面类占位，不再包含任何业务实现。
class MSXWelfareCenterMainPage extends StatelessWidget {
  const MSXWelfareCenterMainPage({super.key, this.defaultIndex});

  final int? defaultIndex;

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
