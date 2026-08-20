import 'dart:async';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

///倒计时功能组件
class MSXCountDown extends StatefulWidget {
  MSXCountDown(
      {super.key,
      required this.callback,
      this.textStyle,
      this.textAlign,
      required this.currentTime,
      required this.endTime,
      this.isRefresh = true,
      this.otcCountDown = false});

  final VoidCallback callback;
  final TextStyle? textStyle;
  final TextAlign? textAlign;

  final int currentTime;
  final int? endTime;

  bool isRefresh;

  final bool otcCountDown;
  @override
  State<StatefulWidget> createState() {
    return MSX_CountDownState();
  }
}

class MSX_CountDownState extends State<MSXCountDown> {
  Timer? _timer;
  late int seconds;

  @override
  Widget build(BuildContext context) {
    if (widget.isRefresh) {
      widget.isRefresh = false;
      getSeconds();
    }
    return Text(widget.otcCountDown ? otcCountDownString(seconds):constructTime(seconds),
        style: widget.textStyle, textAlign: widget.textAlign);
  }

  String otcCountDownString(int seconds){
    var times = seconds % 86400;
    int minute = times % 3600 ~/ 60;
    int second = times % 60;
    return '${formatTime(minute)}:${formatTime(second)}';
  }

  String constructTime(int seconds) {
    var times = seconds % 86400;
    int day = seconds ~/ 86400;
    int hour = times ~/ 3600;
    int minute = times % 3600 ~/ 60;
    int second = times % 60;
    return "${formatTime(day)}${context.l10n().day} ${formatTime(hour)}${context.l10n().hour} ${formatTime(minute)}${context.l10n().minute} ${formatTime(second)}${context.l10n().second}";
  }

  //数字格式化，将 0~9 的时间转换为 00~09
  String formatTime(int timeNum) {
    return timeNum < 10 ? "0$timeNum" : timeNum.toString();
  }

  void getSeconds() {
    var startTime = DateTime.fromMillisecondsSinceEpoch(widget.currentTime);
    var endTime = DateTime.fromMillisecondsSinceEpoch(
        widget.endTime ?? DateTime.now().millisecond);
    seconds = DateTimeRange(start: startTime, end: endTime).duration.inSeconds;
    startTimer();
  }

  void startTimer() {
    cancelTimer();
    //设置 1 秒回调一次
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      //更新界面
      setState(() {
        //秒数减一，因为一秒回调一次
        seconds--;
      });
      if (seconds == 0) {
        widget.callback();
        //倒计时秒数为0，取消定时器
        cancelTimer();
      }
    });
  }

  void cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    super.dispose();
    cancelTimer();
  }
}
