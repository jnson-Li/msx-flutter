// 加载中列表
import 'package:msx/msx_common/msx_basic_extension.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_coin_item_widget.dart';

class MSXStakingLendingListShimmerView extends ConsumerStatefulWidget {
  const MSXStakingLendingListShimmerView({
    super.key,
    this.num = 10,
  });

  final int num;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_StakingLendingListShimmerViewState();
  }
}

class MSX_StakingLendingListShimmerViewState
    extends ConsumerState<MSXStakingLendingListShimmerView> {
  @override
  Widget build(BuildContext context) {
    List<Widget> list = [];
    for (var i = 0; i < widget.num; i++) {
      list.add(const MSXFinanceCoinItemShimmer(height: 56));
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }
}
