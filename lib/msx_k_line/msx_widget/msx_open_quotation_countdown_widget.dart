import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_widget/msx_upcoming_countdown_widget.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:intl/intl.dart';

class MSXOpenQuotationCountdownWidget extends StatefulWidget {
  const MSXOpenQuotationCountdownWidget(
      {super.key,
      required this.endTime,
      required this.complete,
      this.isCallAuction});

  final int endTime;
  final VoidCallback complete;

  /// 是否是集合竞价
  final bool? isCallAuction;

  @override
  State<MSXOpenQuotationCountdownWidget> createState() =>
      MSX_OpenQuotationCountdownWidgetState();
}

class MSX_OpenQuotationCountdownWidgetState
    extends State<MSXOpenQuotationCountdownWidget> {
  Timer? _timer;
  late int seconds;

  /// 是否超出了时间
  bool get isBeyondTheEnd {
    return widget.endTime < DateTime.now().millisecondsSinceEpoch;
  }

  String get getNameStr {
    if ((widget.isCallAuction ?? false) && isBeyondTheEnd) {
      return context.l10n().trade_listing_wait_open;
    }

    if ((widget.isCallAuction ?? false)) {
      return context.l10n().trade_listing_title;
    }
    return context.l10n().k_line_open_soon;
  }

  String get getOpenTimeStr {
    if ((widget.isCallAuction ?? false) && isBeyondTheEnd) {
      return context.l10n().trade_listing_tips3;
    } else if (widget.isCallAuction ?? false) {
      // 集合竞价状态下不显示开盘时间
      return '';
    } else {
      return context.l10n().k_line_open_time.format([
        DateFormat('yyyy-MM-dd HH:mm:ss')
            .format(DateTime.fromMillisecondsSinceEpoch(widget.endTime))
      ]);
    }
  }

  @override
  void initState() {
    super.initState();
    seconds = (widget.endTime - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
    _startTimer();
    eventBus.on<MSXSystemTimeNotification>().listen((event) {
      _cancelTimer();
      setState(() {
        seconds = (widget.endTime - event.currentTime) ~/ 1000;
      });
      _startTimer();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 38),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(getNameStr, style: context.cvColors().textFirst.s16W600),
                const SizedBox(height: 8),
                Visibility(
                  visible: !isBeyondTheEnd,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: context.cvColors().borderGutter, width: 1),
                        ),
                        child: Text(
                          _format(seconds ~/ 86400),
                          style: context.boldNumber().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: MSXFontWeightXT.medium2),
                        ),
                      ),
                      Text(
                        /// 天
                        context.l10n().k_line_countdown_day,
                        style: context
                            .h4()
                            .copyWith(color: context.cvColors().textSecond),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: context.cvColors().borderGutter, width: 1),
                        ),
                        child: Text(
                          _format(seconds % 86400 ~/ 3600),
                          style: context
                              .boldNumber()
                              .copyWith(fontWeight: MSXFontWeightXT.medium2),
                        ),
                      ),
                      Text(
                        /// 小时
                        context.l10n().k_line_countdown_hour,
                        style: context
                            .h4()
                            .copyWith(color: context.cvColors().textSecond),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: context.cvColors().borderGutter, width: 1),
                        ),
                        child: Text(
                          _format(seconds % 3600 ~/ 60),
                          style: context
                              .boldNumber()
                              .copyWith(fontWeight: MSXFontWeightXT.medium2),
                        ),
                      ),
                      Text(
                        context.l10n().k_line_countdown_minute,
                        style: context
                            .h4()
                            .copyWith(color: context.cvColors().textSecond),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: context.cvColors().borderGutter, width: 1),
                        ),
                        child: Text(
                          _format(seconds % 60),
                          style: context
                              .boldNumber()
                              .copyWith(fontWeight: MSXFontWeightXT.medium2),
                        ),
                      ),
                    ],
                  ),
                ),
                if (getOpenTimeStr.isNotEmpty) ...[
                  SizedBox(height: !isBeyondTheEnd ?  8 : 0),
                  Text(
                    getOpenTimeStr,
                    style: context.cvColors().textSecond.s12W400,
                  )
                ]
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _format(int value) {
    if (value > 99) {
      return '99';
    }
    if (value < 10) {
      return '0$value';
    }
    return value.toString();
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    // 每秒执行一次
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      setState(() {
        seconds--;
      });
      if (seconds == 0) {
        widget.complete();
        _cancelTimer();
      }
    });
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer();
  }
}
