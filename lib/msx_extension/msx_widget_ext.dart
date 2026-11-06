import 'package:msx/msx_common/msx_common_export.dart';

typedef BoolFunc = bool Function();

extension MSXWidgetExt on Widget {
  Widget extStyle({
    Color? bgColor,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    Decoration? decoration,
    Alignment? alignment,
    Offset? offset,
    double? height,
    double? width,
  }) {
    var current = this;
    if (offset != null) {
      current = Transform.translate(offset: offset, child: current);
    }
    return Container(
      height: height,
      width: width,
      color: bgColor,
      decoration: decoration,
      alignment: alignment,
      padding: padding,
      margin: margin,
      child: current,
    );
  }

  Widget flex({int flex = 1}) {
    return Expanded(flex: flex, child: this);
  }

  Widget flexible({int flex = 1}) {
    return Flexible(flex: flex, child: this);
  }

  Widget positioned(
      {double? left, double? top, double? right, double? bottom}) {
    return Positioned(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      child: this,
    );
  }

  List<Widget> repeat({required int count}) {
    return List.generate(count, (index) => this);
  }

  Widget onTap(GestureTapCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: this,
    );
  }

  Widget onLongTap(GestureLongPressCallback? onLongTap) {
    return GestureDetector(
      onLongPress: onLongTap,
      behavior: HitTestBehavior.opaque,
      child: this,
    );
  }

  Widget onTalInkWall(GestureTapCallback? onTap) {
    return InkWell(
      onTap: onTap,
      child: this,
    );
  }

  Widget onVisible(BoolFunc func) {
    var visible = func.call();
    return Visibility(visible: visible, child: this);
  }

  Widget onOffstage(BoolFunc func) {
    var offstage = func.call();
    return Offstage(offstage: offstage, child: this);
  }

  Widget wrapSliverFillRemaining() {
    return SliverFillRemaining(child: this);
  }

  Widget wrapSliverToBoxAdapter() {
    return SliverToBoxAdapter(child: this);
  }

  Widget wrapScrollView() {
    return SingleChildScrollView(child: this);
  }

  Future<T?> show1ModalBottomSheet<T>(BuildContext context) {
    return showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        context: context,
        backgroundColor: context.cvColors().bgFirst,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
        builder: (context) => this);
  }
}

extension MSXChildrenExt on List<Widget> {
  Row toRow() {
    return Row(
      children: this,
    );
  }

  Column toColumn(
      {CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center}) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: this,
    );
  }

  List<Widget> insertWidget(Widget widget) {
    List<Widget> widgetList = [];
    for (var it in this) {
      widgetList.add(it);
      if (it != last) {
        widgetList.add(widget);
      }
    }
    return widgetList;
  }
}
