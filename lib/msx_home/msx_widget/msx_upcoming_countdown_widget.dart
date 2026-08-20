import 'dart:async';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXSystemTimeNotification extends Notification {
  final int currentTime;

  const MSXSystemTimeNotification({required this.currentTime});
}

class MSXUpcomingCountdownWidget extends StatefulWidget {
  const MSXUpcomingCountdownWidget({
    super.key,
    required this.endTime,
    required this.complete,
  });

  final int endTime;
  final VoidCallback complete;

  @override
  State<MSXUpcomingCountdownWidget> createState() =>
      MSXUpcomingCountdownWidgetState();
}

class MSXUpcomingCountdownWidgetState extends State<MSXUpcomingCountdownWidget> {
  Timer? _timer;

  late int _seconds;

  @override
  void initState() {
    super.initState();
    _seconds = (widget.endTime - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
    _startTimer();
    eventBus.on<MSXSystemTimeNotification>().listen((event) {
      _cancelTimer();
      setState(() {
        _seconds = (widget.endTime - event.currentTime) ~/ 1000;
      });
      _startTimer();
    });
  }

  @override
  Widget build(BuildContext context) {
    // 如果倒计时结束，显示等待开盘
    if (_seconds <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        alignment: Alignment.centerRight,
        child: Text(
          context.l10n().trade_listing_wait_open,
          style: TextStyle(
            color: context.cvColors().textSecond,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _countdownTimeWidget(
          context,
          text: _format(_seconds ~/ 86400),
        ),
        _countdownColonWidget(context),
        _countdownTimeWidget(context, text: _format(_seconds % 86400 ~/ 3600)),
        _countdownColonWidget(context),
        _countdownTimeWidget(context, text: _format(_seconds % 3600 ~/ 60)),
        _countdownColonWidget(context),
        _countdownTimeWidget(context, text: _format(_seconds % 60)),
      ],
    );
  }

  Widget _countdownTimeWidget(BuildContext context, {required String text}) {
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: context.cvColors().bgButtonGray,
          borderRadius: BorderRadius.circular(1)),
      child: Text(
        text,
        style: context.h4().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: MSXFontWeightXT.medium),
      ),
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
        _seconds--;
      });
      if (_seconds == 0) {
        widget.complete();
        _cancelTimer();
      }
    });
  }
  Widget _countdownColonWidget(BuildContext context) {
    return Container(
      width: 8,
      alignment: Alignment.center,
      child: Text(':', style: context.h4()),
    );
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

}
