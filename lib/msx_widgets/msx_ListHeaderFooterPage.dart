import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

typedef HeaderWidgetBuild = Widget Function(BuildContext context, int position);

typedef ItemWidgetBuild = Widget Function(BuildContext context, int position);

typedef FooterWidgetBuild = Widget Function(BuildContext context, int position);

class MSXListHeaderFooterPage extends StatefulWidget {
  List listData;
  List? headerList;
  List? footerList;
  ItemWidgetBuild? itemWidgetCreator;
  HeaderWidgetBuild? headerCreator;
  FooterWidgetBuild? footerCreator;

  MSXListHeaderFooterPage(this.listData,
      {Key? key,
      this.headerList,
      this.footerList,
      required this.itemWidgetCreator,
      this.headerCreator,
      this.footerCreator})
      : super(key: key);

  @override
  MSXListHeaderFooterPageState createState() {
    return MSXListHeaderFooterPageState();
  }
}

class MSXListHeaderFooterPageState extends State<MSXListHeaderFooterPage> {
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
        itemBuilder: (BuildContext context, int position) {
          return buildItemWidget(context, position);
        },
        itemCount: _getListCount());
  }

  int _getListCount() {
    int itemCount = widget.listData.length;
    return getHeaderCount() + getFootCount() + itemCount;
  }

  int getHeaderCount() {
    if (widget.headerList != null && widget.headerList?.isNotEmpty == true) {
      return widget.headerList!.length;
    } else {
      return 0;
    }
  }

  int getFootCount() {
    if (widget.footerList != null && widget.footerList?.isNotEmpty == true) {
      return widget.footerList!.length;
    } else {
      return 0;
    }
  }

  Widget _headerItemWidget(BuildContext context, int index) {
    if (widget.headerCreator != null) {
      return widget.headerCreator!(context, index);
    } else {
      return GestureDetector(
        child: Padding(
            padding: const EdgeInsets.all(10.0), child: Text("Header Row $index")),
        onTap: () {
        },
      );
    }
  }

  Widget _footerItemWidget(BuildContext context, int index) {
    if (widget.footerCreator != null) {
      return widget.footerCreator!(context, index);
    } else {
      return GestureDetector(
        child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Text("Footer Row $index")
        ),
        onTap: () {

        },
      );
    }
  }

  Widget buildItemWidget(BuildContext context, int index) {
    if (index < getHeaderCount()) {
      return _headerItemWidget(context, index);
    } else if (index >= (getHeaderCount() + widget.listData.length)) {
      return _footerItemWidget(context, index);
    } else {
      int pos = index - getHeaderCount();
      return _itemBuildWidget(context, pos);
    }
  }

  Widget _itemBuildWidget(BuildContext context, int index) {
    if (widget.itemWidgetCreator != null) {
      return widget.itemWidgetCreator!(context, index);
    } else {
      return GestureDetector(
        child: Padding(
            padding: const EdgeInsets.all(10.0), child: Text("Row $index")),
        onTap: () {
          if (kDebugMode) {
          }
        },
      );
    }
  }
}
