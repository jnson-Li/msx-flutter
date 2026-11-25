import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_model/msx_latest_trade_model.dart';
import 'package:intl/intl.dart';

/// 最新交易列表item
class MSXRecentlyTradeListItem extends StatelessWidget {
  const MSXRecentlyTradeListItem({super.key, this.data});

  /// 交易数据itemModel
  final MSXLatestTradeModel? data;

  @override
  Widget build(BuildContext context) {
    // 成交时间
    String time = data?.timestamp == null
        ? '--'
        : DateFormat('HH:mm:ss').format(
            DateTime.fromMillisecondsSinceEpoch(data?.timestamp ?? 0),
          );
    // 价格
    String price = data?.priceInUsd?.onChainQuantityFormat() ?? '--';
    // 价格颜色
    Color priceColor = (data?.act == 2 || data?.act == 4)
        ? context.cvColors().negative
        : context.cvColors().positive;
    // 数量
    String amount = data?.amount?.onChainQuantityFormat() ?? '--';

    return Container(
      height: 25,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              alignment: Alignment.centerLeft,
              child: Text(
                time,
                style: context
                    .h5()
                    .copyWith(
                      color: context.cvColors().textFirst,
                    ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              alignment: Alignment.center,
              child: Text(
                price,
                textAlign: TextAlign.center,
                style: context.h5().copyWith(color: priceColor),
              ),
            ),
          ),
          Expanded(
            child: Container(
              alignment: Alignment.centerRight,
              child: Text(
                amount,
                textAlign: TextAlign.end,
                style: context
                    .h5()
                    .copyWith(color: context.cvColors().textFirst),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
