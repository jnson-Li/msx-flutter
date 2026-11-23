import 'dart:async';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCFuturesOpenSoonWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesOpenSoonWidget(
      {super.key,
      required this.symbol,
      required this.width,
      required this.currentTime,
      required this.endTime,
      required this.complete});

  ///
  final String symbol;

  /// 容器宽度
  final double width;

  /// 当前时间
  final int currentTime;

  /// 开仓时间
  final int endTime;

  /// 倒计时结束
  final VoidCallback complete;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXJCFuturesOpenSoonWidgetState();
  }
}

class MSXJCFuturesOpenSoonWidgetState
    extends ConsumerState<MSXJCFuturesOpenSoonWidget> {
  ///
  Timer? _countdownTimer;

  ///
  late int seconds;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    seconds = (widget.endTime - widget.currentTime) ~/ 1000;
    _startTimer();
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
    _countdownTimer = Timer.periodic(period, (timer) {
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
    if (_countdownTimer != null) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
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
    final symbolName = widget.symbol.toUpperCase().replaceAll("_", "");
    return Container(
      width: widget.width,
      padding: const EdgeInsets.only(left: 16, right: 16),
      alignment: Alignment.centerLeft,
      child: Container(
        width: double.infinity,
        height: 56 + _timeSize(),
        alignment: Alignment.center,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 20,
              margin: const EdgeInsets.only(
                bottom: 8,
              ),
              alignment: Alignment.centerLeft,
              child: AutoSizeText(
                symbolName,
                maxLines: 1,
                style: context.font16().copyWith(
                      color: context.cvColors().textFirst,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Container(
              height: 20,
              margin: const EdgeInsets.only(
                bottom: 8,
              ),
              alignment: Alignment.centerLeft,
              child: Text(
                context.l10n().futures_open_soon,
                style: context.font15().copyWith(
                      color: context.cvColors().textFirst,
                      height: 1,
                      fontWeight: FontWeight.w400,
                    ),
              ),
            ),
            _timeWidget(),
          ],
        ),
      ),
    );
  }

  Widget _timeWidget() {
    /// day, hour, minute, second
    List<int> dhmsList = second2DHMS(seconds);
    int day = dhmsList[0];
    int hour = day * 24 + dhmsList[1];
    double size = (widget.width - 16 * 2 - 10 * 2) / 3.0;
    List<Widget> rowChildren = [];
    if (day > 0) {
      rowChildren = [
        /// 天
        _timePartWidget(value: day),
        _dayUnitWidget(),
      ];
    } else {
      rowChildren = [
        /// 时
        _timePartWidget(value: hour),
        _timeSpaceWidget(),

        /// 分
        _timePartWidget(value: dhmsList[2]),
        _timeSpaceWidget(),

        /// 秒
        _timePartWidget(value: dhmsList[3]),
      ];
    }
    return SizedBox(
      height: size,
      child: Row(
        children: rowChildren,
      ),
    );
  }

  Widget _timePartWidget({
    required int value,
  }) {
    return Container(
      width: _timeSize(),
      height: _timeSize(),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cvColors().inputBackground,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        zeroFill(value),
        style: context.h3().copyWith(
              color: context.cvColors().textFirst,
            ),
      ),
    );
  }

  Widget _timeSpaceWidget() {
    return Container(
      width: 10,
      alignment: Alignment.center,
      child: Text(
        ":",
        style: context.h4().copyWith(
              color: context.cvColors().blackWhiteA40,
            ),
      ),
    );
  }

  Widget _dayUnitWidget() {
    return Container(
      width: 10,
      alignment: Alignment.center,
      padding: const EdgeInsets.only(left: 5, right: 5),
      child: Text(
        context.l10n().k_line_countdown_day,
        style: context.h4().copyWith(
              color: context.cvColors().blackWhiteA40,
            ),
      ),
    );
  }

  double _timeSize() {
    double size = (widget.width - 16 * 2 - _timeSpaceSize() * 2) / 3.0;
    return size;
  }

  double _timeSpaceSize() {
    return 10;
  }
}
