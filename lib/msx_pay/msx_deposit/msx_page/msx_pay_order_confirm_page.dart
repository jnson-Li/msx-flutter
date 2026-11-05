import 'package:flutter/material.dart';
import 'package:msx/msx_pay/msx_deposit/msx_controller/msx_pay_deposit_controller.dart';
import 'package:msx/msx_pay/msx_krw/msx_order/msx_pay_krw_confirm_order_page.dart';
import 'package:msx/msx_pay/msx_savo/msx_pages/msx_cexpay_savo_order.dart';
import 'package:msx/msx_pay/msx_vnd/msx_order/msx_pay_vnd_confirm_order_page.dart';
import 'package:msx/msx_pay/msx_deposit/msx_inr/msx_order/msx_pay_inr_confirm_order_page.dart';

import 'package:msx/msx_pay/msx_savo/msx_comoon/msx_commons_params.dart' show ALCHEMY, CV, ALCHEMY_INDIA;

class MSXPayOrderConfirmPage extends StatefulWidget {
  final String? channelCode;
  final dynamic extra;

  const MSXPayOrderConfirmPage({super.key, this.channelCode, this.extra});

  @override
  State<StatefulWidget> createState() => MSXPayOrderConfirmPageState();
}

class MSXPayOrderConfirmPageState extends State<MSXPayOrderConfirmPage> {

  MSXPayDepositController? msxPayDepositController;

  @override
  void initState() {
    if (widget.channelCode?.toUpperCase() == ALCHEMY) {
      ///韩国入金

    } else if (widget.channelCode?.toUpperCase() == CV) {
      ///越南入金，该条件需要改变，目前仅占位

    } else {
      ///
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.channelCode?.toUpperCase() == ALCHEMY) {
      ///韩国入金
      return MSXPayKrwConfirmOrderPage(widget.extra);
    } else if(widget.channelCode?.toUpperCase() == CV){
      ///越南入金
      return MSXPayVndConfirmOrderPage(widget.extra);
    } else if (widget.channelCode?.toUpperCase() == ALCHEMY_INDIA) {
      return MSXPayInrConfirmOrderPage(widget.extra);
    }
    return const MSXPaySavoOrder();
  }
}
