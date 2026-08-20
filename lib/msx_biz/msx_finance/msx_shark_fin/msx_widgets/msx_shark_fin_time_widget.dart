import 'dart:async';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_current_bug_progress_widget.dart';

class MSXSharkFinTimeWidget extends ConsumerStatefulWidget {
  const MSXSharkFinTimeWidget({
    super.key,
    required this.countTime,
    required this.rightTitle,
    required this.dateText,
    required this.showProgress,
    required this.progress,
    required this.progressTitle,
    
  });
  final int countTime;
  final String rightTitle;
  final String dateText;
  final bool showProgress;
  final num progress;
  final String progressTitle;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_SharkFinTimeWidgetState();
}

class MSX_SharkFinTimeWidgetState extends ConsumerState<MSXSharkFinTimeWidget> {
  int _seconds = 0;
  late Timer _timer;

  @override
  void dispose() {
    // 在组件销毁时取消计时器
    _timer.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _seconds = widget.countTime.diffSecondsSinceNow();
    // 创建一个1秒间隔的计时器
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds > 0) {
        _seconds--;
      } else {
        _timer.cancel(); // 倒计时结束后取消计时器
        return;
      }

      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    _seconds = widget.countTime.diffSecondsSinceNow();
    final dhmsList = _seconds.second2DHMS();
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.l10n().finance_openTime, style: context.h4()),
            Text(widget.rightTitle, style: context.h4()),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
                // '12/14 16:00 ~ 12/15 16:00',
                widget.dateText,
                style: context.h4().copyWith(color: context.cvColors().textFirst)),
            // Text('00 : 00', style: context.h4()),
            MSXJCCountdownWidget(values: dhmsList),
          ],
        ),
        if (widget.showProgress) _currentPurchaseWidget(),
      ],
    );
  }

  /// 当前申购
  Widget _currentPurchaseWidget() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: MSXJCCurrentBugProgressWidget(
        value: widget.progress.toDouble(),
        bottomValue: widget.progressTitle,
      ),
    );
  }
}
