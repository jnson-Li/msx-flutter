import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsWithdrawConfirmOrderItem {
  String arriveAmount; //到账数量
  String withdrawAmount; //提现数量
  String feeAmount; //手续费
  String address; //地址
  String currency; //币种
  String? chain; //链
  String arriveCovertAmount;
  String? userID;
  String? nickName;
  String? memo;
  String? chainId; //币种
  String? feeCurrency;
  bool? isNeedMemo;
  String? transactionType;

  MSXWalletsWithdrawConfirmOrderItem(
      {required this.arriveAmount,
      required this.withdrawAmount,
      required this.feeAmount,
      required this.address,
      required this.currency,
      required this.chain,
      required this.chainId,
      required this.arriveCovertAmount,
      required this.userID,
      required this.nickName,
      required this.memo,
      required this.feeCurrency,
      required this.isNeedMemo,
      this.transactionType});
}

class MSXWalletsWithdrawOrderConfirm extends StatefulWidget {
  const MSXWalletsWithdrawOrderConfirm(
      {super.key, required this.item, required this.sureBack});

  final MSXWalletsWithdrawConfirmOrderItem item;
  final VoidCallback sureBack;

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsWithdrawOrderConfirm();
  }
}

class MSX_WalletsWithdrawOrderConfirm extends State<MSXWalletsWithdrawOrderConfirm> {
  bool confirm = false;

  bool hasWithdraw = true;

  @override
  void initState() {
    if (widget.item.userID == null) {
      MSXWithdrawRepository()
          .addressHasWithdraw(
              widget.item.address, widget.item.chainId ?? '', widget.item.memo)
          .then((value) {
        setState(() {
          hasWithdraw = value;
          confirm = hasWithdraw;
        });
      });
    }
    if (widget.item.userID != null) {
      confirm = true;
    }

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().arrive_amount,
            style: context
                .h8()
                .copyWith(color: context.cvColors().textDisable),
          ),
          const SizedBox(
            height: 4,
          ),
          Row(
            children: [
              Text(
                '${widget.item.arriveAmount.toDecimalString()} ${widget.item.currency.toUpperCase()}',
                style: context
                    .h7()
                    .copyWith(color: context.cvColors().textFirst),
              ),
              Text(
                " ≈ ${widget.item.arriveCovertAmount}",
                style: context
                    .h7()
                    .copyWith(color: context.cvColors().textDisable),
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: context.cvColors().bgInputBoxBg,
                borderRadius: BorderRadius.circular(4)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n().wallet_withdraw_account,
                      style: context.h8().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                    Text(context.l10n().wallet_spot_account,
                        style: context.h8().copyWith(
                            color: context.cvColors().textFirst)),
                  ],
                ),
                const SizedBox(
                  height: 10,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n().wallet_total_amount,
                      style: context.h8().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                    Text(
                        '${widget.item.withdrawAmount} ${widget.item.currency}',
                        style: context.h8().copyWith(
                            color: context.cvColors().textFirst)),
                  ],
                ),
                const SizedBox(
                  height: 10,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n().wallet_withdraw_fee_amount_only,
                      style: context.h8().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                    Text(
                        '${widget.item.feeAmount} ${widget.item.feeCurrency?.toUpperCase() ?? ''}',
                        style: context.h8().copyWith(
                            color: context.cvColors().textFirst)),
                  ],
                ),
                const SizedBox(
                  height: 10,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n().wallet_withdraw_address,
                      style: context.h8().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                    const SizedBox(
                      width: 50,
                    ),
                    Expanded(
                      child: Text(
                        widget.item.address,
                        style: context.h8().copyWith(
                            color: context.cvColors().textFirst),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
                if (widget.item.isNeedMemo == true)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Memo',
                          style: context.h8().copyWith(
                              color: context.cvColors().textDisable),
                        ),
                        const SizedBox(
                          width: 50,
                        ),
                        Expanded(
                          child: Text(
                            (widget.item.memo ?? '').isEmpty
                                ? '--'
                                : widget.item.memo ?? '',
                            style: context.h8().copyWith(
                                color:
                                    context.cvColors().textFirst),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(
                  height: 10,
                ),
                widget.item.chain == null
                    ? const SizedBox()
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n().withdraw_transfer_network_title,
                            style: context.h8().copyWith(
                                color:
                                    context.cvColors().textDisable),
                          ),
                          Container(
                            padding: const EdgeInsets.only(left: 6, right: 6),
                            decoration: BoxDecoration(
                                color: context.cvColors().mainA10,
                                borderRadius: BorderRadius.circular(3)),
                            child: Text(
                              widget.item.chain!,
                              style: context
                                  .h8()
                                  .copyWith(color: context.cvColors().main),
                            ),
                          )
                        ],
                      ),
                widget.item.nickName == null
                    ? const SizedBox()
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n().futures_nickname,
                            style: context.h8().copyWith(
                                color:
                                    context.cvColors().textDisable),
                          ),
                          Text('${widget.item.nickName}',
                              style: context.h8().copyWith(
                                  color: context
                                      .cvColors()
                                      .textFirst)),
                        ],
                      ),
                const SizedBox(
                  height: 10,
                ),
                widget.item.userID == null
                    ? const SizedBox()
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            context.l10n().wallet_withdraw_user_id,
                            style: context.h8().copyWith(
                                color:
                                    context.cvColors().textDisable),
                          ),
                          Text('${widget.item.userID}',
                              style: context.h8().copyWith(
                                  color: context
                                      .cvColors()
                                      .textFirst)),
                        ],
                      )
              ],
            ),
          ),
          widget.item.userID != null
              ? const SizedBox()
              : Column(
                  children: [
                    const SizedBox(
                      height: 20,
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      decoration: BoxDecoration(
                          color: context.cvColors().redA10,
                          borderRadius: BorderRadius.circular(4)),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: SvgPicture.asset(
                                width: 13,
                                height: 13,
                                MsximageAsset.assetSvgMsxWalletsWithdrawOrderItemAlert),
                          ),
                          const SizedBox(
                            width: 6,
                          ),
                          Expanded(
                            child: Text(
                              context.l10n().wallet_withdraw_tips,
                              style: context
                                  .h4()
                                  .copyWith(color: context.cvColors().red),
                            ),
                          )
                        ],
                      ),
                    ),
                  ],
                ),
          const SizedBox(
            height: 20,
          ),
          (widget.item.userID == null && hasWithdraw == false)
              ? checkBox()
              : const SizedBox(),
          MSXCommonButton(
            context.l10n().confirm,
            onTap: () {
              if (!confirm) {
                XCMToast.error(context.l10n().wallets_confirm_order);
                return;
              }
              widget.sureBack.call();
            },
          ),
          const SizedBox(
            height: 10,
          ),
        ],
      ),
    );
  }

  Widget checkBox() {
    final imagePath = !confirm ? MsximageAsset.assetWebpMsxIconsWalletIconCheckBoxNot : MsximageAsset.assetWebpMsxIconsWalletIconCheckBoxYes;
    final noDark = !confirm ? false : true; //对勾没有夜间图片
    return InkWell(
      onTap: () {
        setState(() {
          confirm = !confirm;
        });
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(
          // crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              context.asset(imagePath,noDark: noDark),
              width: 14,
              height: 14,
            ),
            const SizedBox(
              width: 8,
            ),
            Expanded(
                child: Text(
              context.l10n().wallet_withdraw_confirm_tips,
              style: context
                  .h5()
                  .copyWith(color: context.cvColors().textFirst),
            ))
          ],
        ),
      ),
    );
  }
}
