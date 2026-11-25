import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_model/msx_latest_trade_model.dart';

/// 最新交易列表item
class MSXOnChainTradeRightItem extends StatelessWidget {
  const MSXOnChainTradeRightItem({
    super.key,
    required this.tradeModel,
    this.callback,
  });

  /// 交易数据itemModel
  final MSXLatestTradeModel? tradeModel;

  /// 点击回调
  final GestureTapCallback? callback;

  @override
  Widget build(BuildContext context) {
    var amount = '--';
    var priceInUsd = '--';
    var isBuy = true;
    if (tradeModel != null) {
      amount = tradeModel!.amount?.onChainQuantityFormat() ?? '--';
      priceInUsd = tradeModel!.priceInUsd?.onChainQuantityFormat() ?? '--';
      isBuy = tradeModel!.act == 1;
    }
    return InkWell(
      onTap: callback,
      child: Row(
        children: [
          Expanded(
            child: Container(
              color: context.cvColors().bgFirst,
              height: 20,
              child: Stack(
                alignment: AlignmentDirectional.centerEnd,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      right: 2, left: 2,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: AutoSizeText(
                            priceInUsd,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            minFontSize: 1,
                            style: context.font12().copyWith(
                                  color: isBuy
                                      ? context.cvColors().positive
                                      : context.cvColors().negative,
                                ),
                          ),
                        ),
                        AutoSizeText(
                          amount,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          minFontSize: 1,
                          style: context.font12().copyWith(
                                color: context.cvColors().textSecond,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
