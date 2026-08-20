import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:go_router/go_router.dart';

enum MSXWalletShowFreezeType {
  withdraw,
  sendRed,
  p2p,
}

extension MSXWalletShowFreezeTypeExtension on MSXWalletShowFreezeType {
  getTitle(BuildContext context) {
    switch (this) {
      case MSXWalletShowFreezeType.withdraw:
        return context.l10n().withdraw_limit;
      case MSXWalletShowFreezeType.sendRed:
      case MSXWalletShowFreezeType.p2p:
        return context.l10n().withdraw_unlocked_freeze_amount;
      default:
        return context.l10n().withdraw_limit;
    }
  }

  String getDescForP2P(BuildContext context) {
    switch (this) {
      case MSXWalletShowFreezeType.withdraw:
        return context.l10n().withdraw_unlocked_T_limit_content_fait;
      case MSXWalletShowFreezeType.sendRed:
        return context.l10n().send_red_unlocked_T_limit_content_fait;
      case MSXWalletShowFreezeType.p2p:
        return context.l10n().p2p_unlocked_T_limit_content_fait;
      default:
        return context.l10n().withdraw_unlocked_T_limit_content_fait;
    }
  }

  String getDescForDesposit(BuildContext context) {
    switch (this) {
      case MSXWalletShowFreezeType.withdraw:
        return context.l10n().withdraw_unlocked_deposit_lock_content;
      case MSXWalletShowFreezeType.sendRed:
      case MSXWalletShowFreezeType.p2p:
        return context.l10n().send_red_unlocked_deposit_lock_content;
      default:
        return context.l10n().withdraw_unlocked_deposit_lock_content;
    }
  }

  String getDescForSendRed(BuildContext context) {
    switch (this) {
      case MSXWalletShowFreezeType.withdraw:
        return context.l10n().withdraw_unlocked_T_limit_content_red_packet;
      case MSXWalletShowFreezeType.sendRed:
        return context.l10n().send_red_unlocked_T_limit_content_red_packet;
      case MSXWalletShowFreezeType.p2p:
        return context.l10n().p2p_unlocked_T_limit_content_red_packet;
      default:
        return context.l10n().withdraw_unlocked_T_limit_content_red_packet;
    }
  }
}

class MSXWalletShowFreezePage extends StatelessWidget {
  final MSXRiskFreezeTotal risk;
  final MSXWalletShowFreezeType type;

  const MSXWalletShowFreezePage(
      {super.key, required this.risk, required this.type});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: freezeDetail(context),
    );
  }

  Widget freezeDetail(BuildContext context) {
    List<MSXRiskFreezeTotalDetail> details = risk.details ?? [];
    return Column(
      children: [
        const SizedBox(
          height: 10,
        ),
        Text(
          type.getTitle(context),
          style: context
              .h3()
              .copyWith(color: context.cvColors().textSecond),
        ),
        const SizedBox(
          height: 8,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              (risk.toUsdtTotalAmountView ?? '').toDecimalString() ?? '',
              style: context.h1(),
            ),
            const SizedBox(
              width: 6,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'USDT',
                style: context
                    .h3()
                    .copyWith(color: context.cvColors().textFirst),
              ),
            )
          ],
        ),
        const SizedBox(
          height: 10,
        ),
        ...details.map((e) => freezeDetailItem(e, context)).toList(),
        const SizedBox(
          height: 4,
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n().withdraw_unlocked_other_tips,
                style: context.h6(),
              ),
            ),
          ],
        ),
        const SizedBox(
          height: 20,
        ),
        InkWell(
          onTap: () {
            context.pop();
          },
          child: Container(
              height: 40,
              decoration: BoxDecoration(
                  color: context.cvColors().main,
                  borderRadius: BorderRadius.circular(5)),
              child: Center(
                child: Text(
                  context.l10n().confirm,
                  style: context.h2().copyWith(
                      fontWeight: MSXFontWeightXT.medium2,
                      color: context.cvColors().textBlack),
                ),
              )),
        ),
        const SizedBox(
          height: 12,
        ),
      ],
    );
  }

  Widget freezeDetailItem(MSXRiskFreezeTotalDetail deatil, BuildContext context) {
    String title = '';
    String desc = '';

    switch (deatil.type) {
      case 0: // otc
        title = context.l10n().withdraw_unlocked_nex_limit;
        desc = type
            .getDescForP2P(context)
            .format([deatil.unLockTime?.toString().toTimeString() ?? '']);
        break;
      case 1: //充值
        String currencys = deatil.dList
            .map((e) =>
                "${e.amount?.toDecimalString() ?? ''} ${e.currency?.toUpperCase() ?? ''}")
            .join('、');
        title = context.l10n().withdraw_unlocked_deposit_lock;
        desc = type.getDescForDesposit(context) +
            context.l10n().withdraw_unlock_confirm_assets.format([currencys]);
        break;
      case 2: // 红包
        title = context.l10n().withdraw_unlocked_nex_limit;
        desc = type
            .getDescForSendRed(context)
            .format([deatil.unLockTime?.toString().toTimeString() ?? '']);
        break;
      default:
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
          color: context.cvColors().bgInputBoxBg,
          borderRadius: BorderRadius.circular(5)),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                title,
                style: context.h3().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium2),
              ),
              Text(
                context
                    .l10n()
                    .withdraw_unlocked_T_limit_amount
                    .format([deatil.toUsdtTotalAmountView ?? '']),
                style: context.h4().copyWith(
                    color: context.cvColors().textSecond),
              )
            ],
          ),
          const SizedBox(
            height: 6,
          ),
          Text(
            desc,
            style: context
                .h4()
                .copyWith(color: context.cvColors().textSecond),
          )
        ],
      ),
    );
  }
}
