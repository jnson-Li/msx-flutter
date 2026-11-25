
import 'package:flutter/widgets.dart';

extension MSXBuildContextEx on BuildContext {
  void safePop<T>([T? result]) async {
    final Element element = this as Element;
    if (element.debugIsDefunct || element.renderObject == null) return;
    final navigator = Navigator.maybeOf(this);
    if (navigator != null && navigator.mounted) {
      if (navigator.canPop()) {
        navigator.pop<T>(result);
      }
    }
  }
}
