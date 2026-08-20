import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXRankingMarketTab extends StatelessWidget {

  MSXRankingMarketTab({super.key, required this.controller, required this.nameList});

  TabController controller;
  List<String> nameList;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: MediaQuery.of(context).size.width,
      alignment: Alignment.center,
      child: Container(
        margin: EdgeInsets.only(right: 12),
        width: MediaQuery.of(context).size.width,
        height: 24,
        child: TabBar(
          dividerHeight: 0,
          tabAlignment: TabAlignment.start,
          controller: controller,
          isScrollable: true,
          indicator: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.all(Radius.circular(4))),
          labelPadding: EdgeInsets.only(right: 4),
          indicatorWeight: 0,
          labelColor: context.cvColors().textFirst,
          unselectedLabelColor: context.cvColors().textThird,
          labelStyle: context.cvColors().textFirst.s12W500,
          unselectedLabelStyle: context.cvColors().textThird.s12W500,
          tabs: nameList.map((e) => _buildTab(e)).toList(),
        ),
      ),
    );
  }

  Widget _buildTab(String name) {
    return Tab(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(name),
      ),
      height: 24,
    );
  }
}