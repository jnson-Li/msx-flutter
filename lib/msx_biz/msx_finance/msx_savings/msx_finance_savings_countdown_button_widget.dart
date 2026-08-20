import 'dart:async';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_count_down_button_widget.dart';

class MSXFinanceSavingsCountdownButtonWidget extends ConsumerStatefulWidget {
  const MSXFinanceSavingsCountdownButtonWidget({super.key,required this.countTime,required this.onCountdownEnd,});
  final int countTime;

  final VoidCallback onCountdownEnd;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceSavingsCountdownButtonWidgetState();
}

class MSX_FinanceSavingsCountdownButtonWidgetState extends ConsumerState<MSXFinanceSavingsCountdownButtonWidget> {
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
        widget.onCountdownEnd();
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
      width: double.infinity,
      height:  48,
      margin: EdgeInsets.only(top: 14, bottom: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color:  context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(100),
      ),
      child:Center(
        child: MSXCountDownButtonWidget(values: dhmsList),
      )
      ,
    );
  }
}