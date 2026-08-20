import 'dart:async';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_spot_trade/msx_controller/msx_start_timer_controller.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSpotAdvanceOpenWidget extends ConsumerStatefulWidget {
  const MSXSpotAdvanceOpenWidget(
      {super.key,
      required this.currentTime,
      required this.endTime,
      required this.complete,
      required this.controller});

  /// 当前时间
  final int currentTime;

  /// 开盘时间
  final int endTime;

  /// 倒计时结束
  final VoidCallback complete;

  final MSXStartTimerController controller;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXSpotAdvanceOpenWidgetState();
  }
}

class MSXSpotAdvanceOpenWidgetState extends ConsumerState<MSXSpotAdvanceOpenWidget> {
  ///
  Timer? _timer;

  ///
  int seconds = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      if (widget.controller.startTimer == true) {
        seconds = (widget.endTime - widget.currentTime) ~/ 1000;
        if (seconds > 0) {
          _startTimer();
        }
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer();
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
      if (seconds <= -1) {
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

  /// 秒转天时分秒
  List<int> second2DHMS(int sec) {
    List<int> dhmsList = [];
    if (sec > 0) {
      int day = sec ~/ 86400;
      int hour = (sec % 86400) ~/ 3600;
      int minute = (sec % 3600) ~/ 60;
      int second = sec % 60;
      dhmsList = [day, hour, minute, second];
    }
    return dhmsList;
  }

  /// 补零
  String zeroFill(int i) {
    return i >= 10 ? "$i" : "0$i";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxSpotClockLittleIcon,
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
                context.cvColors().textDisable, BlendMode.srcATop),
          ),
          const SizedBox(
            width: 6,
          ),
          Text(context.l10n().opening_countdown, style: context.cvColors().textFirst.s16W400.copyWith(height: 1.1)),
          _timeWidget(),
        ],
      ),
    );
  }

  Widget _timeWidget() {
    /// day, hour, minute, second
    List<int> dhmsList = second2DHMS(seconds);
    if (dhmsList.isEmpty) {
      return Container();
    }
    int day = dhmsList[0];
    int hour = day * 24 + dhmsList[1];
    List<Widget> rowChildren = [];
    if (day > 0) {
      rowChildren = [
        /// 天
        _timePartWidget(value: day),
        _unitWidget(MSXTimeType.day),
      ];
    } else {
      rowChildren = [
        /// 时
        _timePartWidget(value: hour),
        _unitWidget(MSXTimeType.hour),

        /// 分
        _timePartWidget(value: dhmsList[2]),
        _unitWidget(MSXTimeType.minute),

        /// 秒
        _timePartWidget(value: dhmsList[3]),
        _unitWidget(MSXTimeType.second)
      ];
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: rowChildren,
    );
  }

  Widget _timePartWidget({
    required int value,
  }) {
    return Container(
      width: 20,
      height: 20,
      margin: const EdgeInsets.only(left: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().bgButtonGray,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        zeroFill(value),
        style: context.h3().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: MSXFontWeightXT.medium),
      ),
    );
  }

  Widget _unitWidget(MSXTimeType timeType) {
    String content = '';
    switch (timeType) {
      case MSXTimeType.day:
        content = context.l10n().k_line_countdown_day;
        break;
      case MSXTimeType.hour:
        content = context.l10n().k_line_countdown_hour;
        break;
      case MSXTimeType.minute:
        content = context.l10n().k_line_countdown_minute;
        break;
      case MSXTimeType.second:
        content = context.l10n().second;
        break;
    }
    return Padding(
      padding: const EdgeInsets.only(left: 3),
      child: Text(
        content,
        style: context.h4().copyWith(
              fontWeight: MSXFontWeightXT.medium,
              color: context.cvColors().textDisable,
            ),
      ),
    );
  }
}

enum MSXTimeType { day, hour, minute, second }
