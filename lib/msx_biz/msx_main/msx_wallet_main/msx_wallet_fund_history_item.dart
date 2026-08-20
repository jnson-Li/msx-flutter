import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_asset_bill_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:intl/intl.dart';

class MSXWalletFundHistoryItem extends StatelessWidget {
  const MSXWalletFundHistoryItem({super.key, required this.billModel});

  final MSXWalletAssetBillModel billModel;

  @override
  Widget build(BuildContext context) {
    Color bgColor = context.cvColors().green;
    ///操作类型 1划转 2交易 3划转费用 4交易费用

    String typeName = '';
    if (billModel.opCode == 1) {
      typeName = context.l10n().transfer;
    } else if (billModel.opCode == 2) {
      typeName = context.l10n().home_trade;
    } else if (billModel.opCode == 3) {
      typeName = '';
    } else if (billModel.opCode == 4) {
      typeName = context.l10n().on_chain_trade_order_trading_fee;
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(
              left: MSXUIConstants.commonPageMargin,
              top: MSXUIConstants.px_14,
              right: MSXUIConstants.commonPageMargin,
              bottom: MSXUIConstants.px_6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(billModel.symbol ?? '',
                  style: context.font16().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500)),
              Text(typeName,
                  style: context.font14().copyWith(
                      color: context.cvColors().textSecond))
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
              left: MSXUIConstants.commonPageMargin,
              right: MSXUIConstants.commonPageMargin,
              bottom: MSXUIConstants.px_14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                  DateFormat('yyyy-MM-dd HH:mm:ss').format(
                      DateTime.fromMillisecondsSinceEpoch(
                          int.parse(billModel.time ?? '0'))),
                  style: context.font14().copyWith(
                      color: context.cvColors().textSecond)),
              Text(billModel.formatAmount ?? '',
                  style: context.font16().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500))
            ],
          ),
        ),
        MSXCommonDividerLine(
          color: context.cvColors().divideSecondLine,
        )
      ],
    );
  }
}
