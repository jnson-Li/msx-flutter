import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';

typedef WalletSelectWithdrawTypeCallBack = Function(int index);

class MSXWalletSelectWithdrawType extends StatelessWidget {
  final WalletSelectWithdrawTypeCallBack callBack;
  final String currency;
  final bool ifShowEscort;

  const MSXWalletSelectWithdrawType(
      {super.key,
      required this.callBack,
      required this.currency,
      required this.ifShowEscort});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView(
        shrinkWrap: true,
        children: [
          if (ifShowEscort && currency.toLowerCase() == "usdt")
            withdrawType(context, 3),
          if (ifShowEscort && currency.toLowerCase() == "usdt")
            const SizedBox(height: 16),
          withdrawType(context, 0),
          const SizedBox(height: 16),
          withdrawType(context, 1),
          const SizedBox(height: 16)
        ],
      ),
    );
  }

  Widget withdrawType(BuildContext context, int index) {
    return InkWell(
      onTap: () {
        callBack(index);
        context.pop();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: Border.all(color: context.cvColors().divideSecondLine),
        ),
        child: Row(children: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: index == 3
                ? context.wallet45DayEscortImage()
                : index == 0
                    ? context.walletWithdrawImage()
                    : context.walletInternalTransferImage(),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  index == 3
                      ? context.l10n().forty_five_days_escort
                      : index == 0
                          ? context.l10n().wallet_transfer_type_out
                          : context
                              .l10n()
                              .wallet_withdraw_select_interior_title,
                  style: context
                      .font16()
                      .copyWith(fontWeight: MSXFontWeightXT.medium2),
                ),
                const SizedBox(
                  height: 8,
                ),
                Text(
                  index == 3 || index == 0
                      ? context.l10n().wallet_withdraw_blockchain_content
                      : context.l10n().wallet_withdraw_select_interior_content,
                  style: context.font12(),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
