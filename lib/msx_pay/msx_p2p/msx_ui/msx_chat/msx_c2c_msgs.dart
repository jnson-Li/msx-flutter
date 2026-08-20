import 'package:collection/collection.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_chat/msx_msg_item_page.dart';

class MSXC2cMsgs extends StatefulWidget {
  const MSXC2cMsgs({super.key});

  @override
  State<StatefulWidget> createState() {
    return MSXC2cMsgsState();
  }
}

class MSXC2cMsgsState extends State<MSXC2cMsgs> with SingleTickerProviderStateMixin {
  List<MSXC2cOrderStatus> orderStatusHead = [];

  late TabController _tabController;
  int _mTabSelect = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _mTabSelect = _tabController.index;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initHead();
  }

  void _initHead() {
    orderStatusHead = [
      MSXC2cOrderStatus(id: 100, name: context.l10n().all),
      MSXC2cOrderStatus(
          id: MSXP2pOrderStatus.waitReceive.value,
          name: context.l10n().c2c_pending_orders),
      MSXC2cOrderStatus(
          id: MSXP2pOrderStatus.waitPay.value,
          name: context.l10n().otc_order_pay_status_two),
      MSXC2cOrderStatus(
          id: MSXP2pOrderStatus.waitConfirm.value,
          name: context.l10n().c2c_wait_confirm),
      MSXC2cOrderStatus(
          id: MSXP2pOrderStatus.appealing.value,
          name: context.l10n().otc_order_pay_status_five),
      MSXC2cOrderStatus(id: -1, name: context.l10n().c2c_time_out),
      MSXC2cOrderStatus(
          id: MSXP2pOrderStatus.done.value,
          name: context.l10n().copytrade_confirm),
      MSXC2cOrderStatus(
          id: MSXP2pOrderStatus.cancel.value,
          name: context.l10n().wallet_deposit_cancel)
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TabBar(
          padding: EdgeInsets.only(left: 20),
          isScrollable: true,
          dividerHeight: 0,
          tabAlignment: TabAlignment.start,
          labelPadding: EdgeInsets.fromLTRB(0, 0, MSXUIConstants.px_8, 0),
          labelStyle: TextStyle(
              color: context.cvColors().textFirst,
              fontSize: MSXUIConstants.textSize12,
              fontWeight: FontWeight.w500),
          unselectedLabelStyle: TextStyle(
              backgroundColor: context.cvColors().bgFirst,
              color: context.cvColors().textThird,
              fontSize: MSXUIConstants.textSize12,
              fontWeight: FontWeight.w500),
          indicator: MSXJCCustomIndicator(indHeight: 0, indWidth: 0),
          controller: _tabController,
          tabs: orderStatusHead
              .mapIndexed((index, e) => getTab(e.name, index))
              .toList()),
      body: TabBarView(
          controller: _tabController,
          physics: const NeverScrollableScrollPhysics(),
          children:
              orderStatusHead.map((e) => MSXMsgItemPage(status: e.id!)).toList()),
    );
  }

  Widget getTab(String? title, int index) {
    return Padding(
      padding: const EdgeInsets.only(top: 7.0, bottom: 7),
      child: Container(
        height: 22,
        padding: const EdgeInsets.fromLTRB(6, 3, 6, 3),
        decoration: BoxDecoration(
            color: _mTabSelect == index
                ? context.cvColors().bgThird
                : context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(4)),
        child: Tab(
          height: 22,
          child: Text(title ?? ''),
        ),
      ),
    );
  }
}
