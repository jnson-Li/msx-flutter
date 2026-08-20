import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_time_utils.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_deposit_record_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/safety_withdraw_list_model.dart';

class MSXSafetyWithdrawRecordItemWidget extends StatelessWidget {
  final SafetyWithdrawListItemModel model;

  final Function(SafetyWithdrawListItemModel) itemClick;

  const MSXSafetyWithdrawRecordItemWidget({
    super.key,
    required this.model,
    required this.itemClick,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
      child: InkWell(
        onTap: () {
          itemClick.call(model);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                        context.l10n().user_center_coin_withdraw,
                        style: context.cvColors().textFirst.s16W500),
                    const SizedBox(
                      width: 4,
                    ),
                    statusWidget(context: context)
                  ],
                ),
                Text(
                  model.tx_time != null
                      ? MSXTimeUtils.formatTimestamp(model.tx_time)
                      : "--",
                  style: context.cvColors().textThird.s14W400,
                )
              ],
            ),
            Text(
              // model.amount! > 0 ? "+${model.amount}" : "-${model.amount}",
              "-${MSXNumberUtils.commonAmountFormatNumber(input: model.amount, decimalDigits: model.token_decimal ?? 8)} ${model.token_name}",
              style: model.status == "2"
                  ? context.cvColors().textFirst.s16W500
                  : context.cvColors().textThird.s16W500,
            ),
          ],
        ),
      ),
    );
  }

  //status 0-进行中，1-成功, 2-失败
  Color? _getBackgroundColor(BuildContext context) {
    switch (model.status) {
      case "3":
        return context.cvColors().redA10;
      case "1":
        return context.cvColors().orangeA10;
      default:
        return null;
    }
  }

  Widget statusWidget({required BuildContext context}) {
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: _getBackgroundColor(context),
        borderRadius: BorderRadius.circular(4),
      ),
      child: statusText(context),
    );
  }

  Widget statusText(BuildContext context) {
    switch (model.status) {
      case "1":
        return Text(context.l10n().safety_wallet_progressing, style: context.cvColors().orange.s11W500);
      case "3":
        return Text(context.l10n().safety_wallet_failed, style: context.cvColors().red.s11W500);
      default:
        return SizedBox();
    }
  }
}
