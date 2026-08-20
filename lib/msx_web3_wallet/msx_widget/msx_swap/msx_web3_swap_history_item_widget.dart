import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_constant_enum/msx_web3_swap_enum.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_swap_detail_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap/msx_web3_swap_history_subitem_widget.dart';

class MSXWeb3SwapHistoryItemWidget extends StatelessWidget {
  const MSXWeb3SwapHistoryItemWidget({super.key, required this.entity, this.itemClickAction, required this.isFirst, required this.isLast});

  final Web3SwapDetailEntity entity;
  final VoidCallback? itemClickAction;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: itemClickAction,
        child: Column(
          children: [
            SizedBox(height: isFirst ? 16 : 20),
            swapDateAndStatusWidget(context),
            MSXWeb3SwapHistorySubitemWidget(
              amount: entity.displayFromAmount,
              chainName: entity.chainName ?? '',
              chainLog: entity.chainLogo ?? '',
              tokenSymbol: entity.fromTokenSymbol ?? '',
              tokenAddress: entity.fromAddress ?? '',
              tokenIcon: entity.fromTokenLogo ?? '',
            ),
            MSXWeb3SwapHistorySubitemWidget(
              amount: entity.displayToAmount,
              chainName: entity.chainName ?? '',
              chainLog: entity.chainLogo ?? '',
              tokenSymbol: entity.toTokenSymbol ?? '',
              tokenAddress: entity.toAddress ?? '',
              tokenIcon: entity.toTokenLogo ?? '',
            ),
            SizedBox(
              height: 20,
            ),
            if (!isLast)
              Container(
                height: 1,
                color: context.cvColors().borderGutter,
              ),
          ],
        ));
  }

  Widget swapDateAndStatusWidget(BuildContext context) {
    return SizedBox(
        height: 32,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 日期
            Text(
              MSXTimeUtils.formatTimestamp(entity.createAt),
              style: context.font12().copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.cvColors().textSecond),
            ),
            SizedBox(width: 8),
            if (entity.swapStatus != MSXSwapDetailStatus.unknow)
              // 状态
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: entity.statusBgColor(context),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
                  child: Text(
                    entity.statusText(context),
                    style: context.font12().copyWith(
                          fontWeight: FontWeight.w400,
                          color: entity.statusTextColor(context),
                        ),
                  ),
                ),
              )
          ],
        ));
  }

}