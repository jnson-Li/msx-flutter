import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 合约资金费率的Widget
class MSXFundingCountDownWidget extends StatefulWidget {
  final VoidCallback? onFinish;

  const MSXFundingCountDownWidget(
      {Key? key,
      required this.fundingFee,
      required this.countDownTotal,
      this.onFinish})
      : super(key: key);

  final String fundingFee;
  final int countDownTotal;

  @override
  State<MSXFundingCountDownWidget> createState() => MSX_FundingCountDownWidgetState();
}

class MSX_FundingCountDownWidgetState extends State<MSXFundingCountDownWidget> {
  var _count = 0;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_count < widget.countDownTotal) {
        setState(() {
          _count++;
        });
      } else {
        widget.onFinish?.call();
        _timer.cancel();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(children: [
        Text(
          "Funding/MSXCountDown",
          style: TextStyle(
              color: MSXAppTheme.of(context).colors.textDisable, fontSize: 10),
        ),
        Text(countDownTimeFormat(widget.countDownTotal - _count),
            style: TextStyle(
              color: MSXAppTheme.of(context).colors.textFirst,
              fontSize: 10,
            ))
      ]),
    );
  }
}
