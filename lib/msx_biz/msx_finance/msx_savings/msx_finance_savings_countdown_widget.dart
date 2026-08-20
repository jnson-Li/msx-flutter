import 'dart:async';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';

class MSXFinanceSavingsCountdownWidget extends ConsumerStatefulWidget {
  const MSXFinanceSavingsCountdownWidget({super.key, required this.title, required this.countTime});
  final int countTime;
  final String title;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceSavingsCountdownWidgetState();
}

class MSX_FinanceSavingsCountdownWidgetState extends ConsumerState<MSXFinanceSavingsCountdownWidget> {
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

      setState(() {
      });
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return _countdownWidget();
  }

  // 距申购结束
  Widget _countdownWidget() {
    _seconds = widget.countTime.diffSecondsSinceNow();
    List<int> dhmsList = MSXJCPledgeMineMath.second2DHMS(_seconds);
    if (dhmsList.isEmpty) {
      dhmsList = [0,0,0,0];
    }
    // List<int> values = [3, 20, 35, 23];
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Text("data"),
          rowTwoTitleWidget(
            context: context,
            leftTitle: widget.title,
          ),
          MSXJCCountdownWidget(values: dhmsList),
        ],
      ),
    );
  }
}