import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_bill_list_total.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_mxc_wallet_bill_type.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletSpotBillItemWidget extends StatelessWidget {
  final MSXWalletBillListItem item;

  const MSXWalletSpotBillItemWidget({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    MSXWalletsBillType type =
        MSXWalletsBillTypeExtension.getType(item.type ?? 'SYSTEM');

    var date = DateTime.fromMillisecondsSinceEpoch(item.timestamp ?? 0);
    var formatter = DateFormat('yyyy/MM/dd HH:mm:ss');
    String time = formatter.format(date);

    String amount = '';
    TextStyle style = context.font14();
    if (item.side == "SUB") {
      amount = "-${(item.amount ?? '').toDecimalString()}";
      style = context.cvColors().negative.s14W500.copyWith(
          height: 1.4
      );
    } else {
      amount = "+${(item.amount ?? '').toDecimalString()}";
      style = context.cvColors().positive.s14W500.copyWith(
        height: 1.4
      );
    }

    String remark = '';
    bool haveDetail = false;
    var title = type.desc(context);
    switch (type) {
      case MSXWalletsBillType.transfer_in:
        haveDetail = false;
        MSXTransferAccountTag from =
            MSXTransferAccountTag.fromString(item.from ?? '') ??
                MSXTransferAccountTag.Spot;
        MSXTransferAccountTag to = MSXTransferAccountTag.fromString(item.to ?? '') ??
            MSXTransferAccountTag.Spot;
        remark = '${from.name(context)}>${to.name(context)}';
        break;
      case MSXWalletsBillType.transfer_out:
        haveDetail = false;
        MSXTransferAccountTag from =
            MSXTransferAccountTag.fromString(item.from ?? '') ??
                MSXTransferAccountTag.Spot;
        MSXTransferAccountTag to = MSXTransferAccountTag.fromString(item.to ?? '') ??
            MSXTransferAccountTag.Spot;
        remark = '${from.name(context)}>${to.name(context)}';
        break;
      case MSXWalletsBillType.finance:
        haveDetail = false;
        final fType = item.remark?.replaceAll("Finance_", "");
        remark =
            MSXJCFinanceProductType.fromValue(fType)?.remarkText(context) ?? "";
        break;
      case MSXWalletsBillType.finance_interest:
        haveDetail = false;
        final fType = item.remark?.replaceAll("Finance_", "");
        remark =
            MSXJCFinanceProductType.fromValue(fType)?.remarkText(context) ?? "";
        break;
      case MSXWalletsBillType.finance_redeem:
        final fType = item.remark?.replaceAll("Finance_", "");
        remark =
            MSXJCFinanceProductType.fromValue(fType)?.remarkText(context) ?? "";
        haveDetail = false;
        break;
      case MSXWalletsBillType.finance_subscribe:
        final fType = item.remark?.replaceAll("Finance_", "");
        remark =
            MSXJCFinanceProductType.fromValue(fType)?.remarkText(context) ?? "";
        haveDetail = false;
        break;
      case MSXWalletsBillType.otc:
        remark = item.remark ?? '';
        haveDetail = false;
        break;
      case MSXWalletsBillType.otc_buy:
        remark = item.remark ?? '';
        haveDetail = false;
        break;
      case MSXWalletsBillType.otc_sell:
        remark = item.remark ?? '';
        haveDetail = false;
        break;
      case MSXWalletsBillType.launchpad:
      case MSXWalletsBillType.ieoAdd:
      case MSXWalletsBillType.ieoSub:
      case MSXWalletsBillType.exceedAdd:
      case MSXWalletsBillType.exceedSub:
      case MSXWalletsBillType.exceedRefund:
        haveDetail = false;
        MSXLaunchpadFundType.fromString(item.remark)
            ?.name(context)
            .let((self) => title = self);
        break;
      case MSXWalletsBillType.fee:
        haveDetail = false;
        remark = item.remark ?? '';
        break;
      case MSXWalletsBillType.borrowing:
        haveDetail = false;
        remark =
            MSXStakingLendingTypeTag.fromString(item.remark)?.name(context) ?? "";
        break;
      case MSXWalletsBillType.airdropAdd:
        haveDetail = false;
        remark = item.remark ?? '';
        break;
      default:
        haveDetail = true;
        remark = item.remark ?? '';
        break;
    }

    return InkWell(
      onTap: () {
        MSXCurrencyConfig? currency = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: item.currency ?? '');
        if (!haveDetail) {
          return;
        }
        if (type == MSXWalletsBillType.deposit) {
          context.push(MSXWalletMainRouters.spotBillDetailPage(
              '1', item.bizId ?? '',
              fromHistory: false));
        } else if (type == MSXWalletsBillType.system_add ||
            type == MSXWalletsBillType.system_frozen_reduce ||
            type == MSXWalletsBillType.system_sub) {
          String router = MSXWalletMainRouters.spotBillDistruteNFTPage(
              type: "3",
              amount: item.amount ?? '',
              currency: item.currency ?? '',
              side: item.side ?? '',
              timeMS: item.timestamp?.toString() ?? '',
              remark: remark);
          context.push(router);
        } else if (type == MSXWalletsBillType.withdraw) {
          context.push(MSXWalletMainRouters.spotBillDetailPage(
            '2',
            item.bizId ?? '',
            fromHistory: false,
          ));
        } else if (type == MSXWalletsBillType.otc ||
            type == MSXWalletsBillType.otc_buy ||
            type == MSXWalletsBillType.otc_sell) {
          // openP2PTradingDetail(item.bizId ?? '');
        }
      },
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro,right: MSXUIConstants.commonPageMarginPro,top: MSXUIConstants.px_12,bottom: MSXUIConstants.px_12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.cvColors().textFirst.s14W500,
                    ),
                    const SizedBox(
                      height: MSXUIConstants.px_10,
                    ),
                    Text(
                      time,
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          amount,
                          style: style,
                          textAlign: TextAlign.center,
                        ),
                        haveDetail
                            ? const SizedBox(
                                width: 4,
                              )
                            : const SizedBox(),
                        haveDetail
                            ? SvgPicture.asset(context.asset(
                                MsximageAsset.assetSvgMsxWalletsWalletBillRightArrow))
                            : const SizedBox()
                      ],
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Text(
                      remark,
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
