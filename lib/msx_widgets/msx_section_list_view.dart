import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

///抽象封装
class MSXSectionListView<H, E> extends StatefulWidget {
  /// 表头背景色
  final Color? headerColor;

  /// 内边距
  final EdgeInsetsGeometry? headerPadding;

  final List<H> headerList;

  final List<List<E>> itemList;

  final Widget Function(H e) headerBuilder;

  final Widget Function(int section, int row, E e) itemBuilder;

  final ScrollController? controller;

  const MSXSectionListView({
    Key? key,
    this.headerColor,
    this.headerPadding =
        const EdgeInsets.only(top: 10, bottom: 8, left: 15, right: 15),
    this.headerList = const [],
    required this.headerBuilder,
    this.itemList = const [],
    required this.itemBuilder,
    this.controller,
  })  : assert(itemList.length == headerList.length),
        super(key: key);

  @override
  State<StatefulWidget> createState() {
    return MSX_SectionListViewState<H, E>();
  }
}

class MSX_SectionListViewState<H, E> extends State<MSXSectionListView<H, E>> {
  List<Widget> slivers = [];

  @override
  Widget build(BuildContext context) {
    _updateSlivers();
    return _buildBody();
  }

  Widget _buildBody() {
    return CustomScrollView(
      controller: widget.controller,
      slivers: slivers,
    );
  }

  Widget _buildHeader({required int section, required Widget child}) {
    return SliverToBoxAdapter(
      child: Container(
        color: context.cvColors().bgFirst,
        padding: widget.headerPadding,
        child: child,
      ),
    );
  }

  Widget _buildSliverList({required int section, required List<E> list}) {
    final items = widget.itemList[section];
    return SliverList(
      delegate: SliverChildBuilderDelegate(
          (_, int index) => widget.itemBuilder(section, index, items[index]),
          childCount: items.length,
      ),
    );
  }

  _updateSlivers() {
    slivers = [];
    for (int i = 0; i < widget.headerList.length; i++) {
      var headerItem = widget.headerList[i];
      var items = widget.itemList[i];
      slivers.add(_buildHeader(
        section: i,
        child: widget.headerBuilder(headerItem),
      ));
      slivers.add(
          _buildSliverList(section: i, list: items.whereType<E>().toList()));
    }
    // setState(() {});
  }
}
