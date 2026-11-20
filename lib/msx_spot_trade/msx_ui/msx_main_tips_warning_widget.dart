import 'package:flutter/material.dart';

/// 维护提示的ui组件（已按产品要求隐藏，不再展示）
class MSXMainTipsWarningWidget extends StatefulWidget {
  const MSXMainTipsWarningWidget({super.key, this.content});

  final String? content;

  @override
  State<MSXMainTipsWarningWidget> createState() =>
      MSXMainTipsWarningWidgetState();
}

class MSXMainTipsWarningWidgetState extends State<MSXMainTipsWarningWidget> {
  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
