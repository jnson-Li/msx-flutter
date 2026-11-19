import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_detail_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_bill_shimmer.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_withdraw_step.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_widgets/msx_dash_underline_text.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_common/msx_common_repository.dart';

// 充值/提币详情中暂时隐藏“确认数”行；改为 true 即可恢复展示。
const bool _kShowConfirmations = false;

// 充值详情底部暂时隐藏“资金状态”行；改为 true 即可恢复展示。
const bool _kShowFundUnlockStatus = false;

class MSXWalletSpotBillDetail extends StatefulWidget {
  const MSXWalletSpotBillDetail(
      {super.key,
      required this.type,
      this.bizId,
      this.amount,
      this.currency,
      this.side,
      this.timeMS,
      this.remark,
      this.fromHistory,
      this.neepPopRoot});

  final String? bizId;
  final String type;
  final String? currency;
  final String? amount;
  final String? side;
  final String? remark;
  final String? timeMS;
  final bool? neepPopRoot;
  final bool? fromHistory;

  @override
  State<StatefulWidget> createState() {
    return MSXWalletSpotBillDetailState();
  }
}

class MSXWalletSpotBillDetailState extends State<MSXWalletSpotBillDetail> {
  MSXWalletsBillWithdrawDetailModel? withdrawDetail;
  MSXWalletsBillDetailModel? detail;

  //提现取消原因
  late String? cancelReason = "";

  late MSXBillDetailEnum detailType;
  late bool containAddress;
  late bool fromHistory;

  RefreshController refreshController = RefreshController();
  Timer? _timer;

  @override
  void initState() {
    fromHistory = widget.fromHistory ?? false;
    containAddress = true;
    detailType = MSXBillDetailEnum.fromString(widget.type) ??
        MSXBillDetailEnum.deposite;

    super.initState();
  }

  void cancelTimer() {
    _timer?.cancel();
  }

  void _startTimer() {
    const Duration duration = Duration(seconds: 5);
    cancelTimer();

    _timer = Timer.periodic(duration, (timer) {
      fetchWithdrawDetail();
    });
  }

  @override
  Widget build(BuildContext context) {
    String title = '';
    switch (detailType) {
      case MSXBillDetailEnum.deposite:
        title = context.l10n().wallet_recharge_detail;
        break;
      case MSXBillDetailEnum.withdrawl:
        title = context.l10n().wallet_withdraw_detail;
        break;
      case MSXBillDetailEnum.distribute:
        title = context.l10n().wallet_distribute_detail;
        break;
      default:
    }
    // SmartRefresher(controller: refreshController,)
    return PageViewLifecycleWrapper(
      onLifecycleEvent: (event) {
        if (event == LifecycleEvent.visible) {
          switch (detailType) {
            case MSXBillDetailEnum.deposite:
              fetchRechargeDetail();
              break;
            case MSXBillDetailEnum.withdrawl:
              _startTimer();
              fetchWithdrawDetail();
              break;
            default:
          }
        } else if (event == LifecycleEvent.inactive ||
            event == LifecycleEvent.invisible ||
            event == LifecycleEvent.pop) {
          if (detailType == MSXBillDetailEnum.withdrawl) {
            cancelTimer();
          }
        }
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          onWillPop: () {
            if (widget.neepPopRoot ?? true) {
              String bill = MSXWalletMainRouters.walletSpotBillPagePath;
              if (!context.canPoPLocation(bill)) {
                context.popToRoot();
              } else {
                context.popUntil(bill);
              }
            } else {
              context.pop();
            }

            return false;
          },
          title: title,
        ),
        body: SafeArea(
          bottom: true,
          child: Column(
            children: [
              Expanded(
                child: SmartRefresher(
                  controller: refreshController,
                  onRefresh: () {
                    switch (detailType) {
                      case MSXBillDetailEnum.deposite:
                        fetchRechargeDetail();
                        break;
                      case MSXBillDetailEnum.withdrawl:
                        _startTimer();
                        fetchWithdrawDetail();
                        break;
                      default:
                    }
                  },
                  child: getBillDetail(),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                // color: context.cvColors().red,
                child: getBottomButtons(),
              ),
            ],
          ),
        ),
      ),
    );
  }

/*

*/
  saveAddress() async {
    if (withdrawDetail!.accountType == null) {
      String router = MSXWalletsRouters.withdrawAddAddres(
          withdrawDetail!.currency ?? '',
          withdrawDetail!.chainId?.toString(),
          withdrawDetail!.address ?? '');
      final re = await context.push(router);
      if (re != null) {
        Future.delayed(const Duration(seconds: 1)).then((value) {
          XCMToast.success(context.l10n().withdraw_add_success);
        });
      }
    } else {
      final re = await context.push(MSXWalletsRouters.withdrawInnerAddAddres(
          MSXWalletsWithdrawAccountTypeExtension.getType(
              withdrawDetail!.accountType ?? 1),
          withdrawDetail!.countryCode,
          withdrawDetail!.address));
      if (re != null) {
        Future.delayed(const Duration(seconds: 1)).then((value) {
          XCMToast.success(context.l10n().withdraw_add_success);
        });
      }
    }
  }

  cancelWithdraw() {
    showBasicDialog(
      context: context,
      content: context.l10n().wallets_cancle_withdraw_tips,
      title: context.l10n().jc_notices,
      positiveText: context.l10n().wallets_continue_withdraw,
      negativeText: context.l10n().wallets_cancel_withdraw,
      negativeOnPressed: () {
        Navigator.of(context).pop();

        MSXWalletRepository()
            .cancleWithdraw(withdrawDetail!.id ?? '')
            .then((value) {
          fetchWithdrawDetail();
        }, onError: (error) {});
      },
    );
  }

  Widget getBottomButtons() {
    if (withdrawDetail == null) {
      return const SizedBox();
    }
    int statusValue = withdrawDetail!.status ?? -1;
    MSXWithdrawStatus status =
        MSXWithdrawStatusExtension.value(statusValue);

    bool showCancel = (status == MSXWithdrawStatus.audit ||
            status == MSXWithdrawStatus.submit ||
            status == MSXWithdrawStatus.review)
        ? true
        : false;
    bool showSave = !containAddress;
    List<Widget> list = [];

    Widget cancelButton = Expanded(
      child: MSXGeneralButton(
        label: context.l10n().wallet_cancel_withdraw,
        style: MSXGeneralButtonStyle.secondary,
        expanded: true,
        onTap: cancelWithdraw,
      ),
    );

    Widget saveButton = Expanded(
      child: MSXGeneralButton(
        label: context.l10n().wallet_save_address,
        expanded: true,
        onTap: saveAddress,
      ),
    );

    if (showCancel && showSave) {
      list.add(cancelButton);
      list.add(const SizedBox(
        width: 10,
      ));
      list.add(saveButton);
    } else if (!showCancel && showSave) {
      list.add(saveButton);
    } else if (showCancel && !showSave) {
      list.add(cancelButton);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [...list],
      ),
    );
  }

  Future<void> fetchWithdrawDetail() async {
    MSXWalletRepository()
        .getWithdrawDetail(widget.bizId ?? '', fromHistory)
        .then((value) {
      setState(() {
        withdrawDetail = value;
        containAddreeButton();
      });
      refreshController.refreshCompleted();

      /// 判断是否有failReason，有需要请求翻译接口
      if (withdrawDetail?.failReason != null &&
          withdrawDetail?.failReason != "") {
        getWithdrawCancelReason();
      }
    });
  }

  Future<void> fetchRechargeDetail() async {
    MSXWalletRepository().getDepositDetail(widget.bizId!).then((value) {
      setState(() {
        detail = value;
      });
      refreshController.refreshCompleted();
    }, onError: (error) {});
  }

  getWithdrawCancelReason() {
    MSXCommonRepository()
        .getTranslate(withdrawDetail?.failReason ?? '')
        .then((value) {
      setState(() {
        cancelReason = value;
      });
    });
  }

  Future<void> containAddreeButton() async {
    MSXWithdrawRepository()
        .getWithdrawAddressList(
            null,
            withdrawDetail!.currency,
            withdrawDetail!.address ?? '',
            1,
            100,
            withdrawDetail!.accountType == null
                ? MSXWalletsWithdrawType.outter
                : MSXWalletsWithdrawType.innnrt)
        .then((value) {
      List<MSXWalletsAddressListItem> addressList = value.items ?? [];

      List<MSXWalletsAddressListItem> filter = addressList.filter((element) {
        if (withdrawDetail!.chain == null) {
          return withdrawDetail!.address?.toUpperCase() ==
              element.address?.toUpperCase();
        } else {
          return (withdrawDetail!.address?.toUpperCase() ==
                  element.address?.toUpperCase()) &&
              (element.chain?.toUpperCase() ==
                  withdrawDetail!.chain?.toUpperCase());
        }
      }).toList();

      setState(() {
        containAddress = filter.isNotEmpty;
      });
    });
  }

  Widget getDistributeDetail() {
    bool add = widget.side?.toUpperCase() == "ADD";
    String addType = !add
        ? context.l10n().wallet_system_reduction
        : context.l10n().wallet_system_add;
    var date = DateTime.fromMillisecondsSinceEpoch(
        widget.timeMS?.removeGroupingSeparator()?.toIntOrNull() ?? 0);
    var formatter = DateFormat('yyyy/MM/dd HH:mm:ss');
    String saveData = formatter.format(date);
    String addSymbol = add ? "" : "-";

    List<MSXCustomWalletsBillDetailItemMode> items = [
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_type, addType, false, false),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfrom_coin,
          widget.currency?.toUpperCase() ?? '',
          false,
          false),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_recharge_save_data, saveData, false, false),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_remark, widget.remark ?? '', false, false),
    ];
    return Column(
      children: [
        const SizedBox(
          height: 20,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          // crossAxisAlignment: CrossAxisAlignment.baseline,
          children: [
            Text(
              addSymbol +
                  ((widget.amount ?? '')
                          .removeGroupingSeparator()
                          ?.toDouble()
                          .abs()
                          .toDecimalString() ??
                      ''),
              style:
                  context.font28().copyWith(fontWeight: MSXFontWeightXT.medium),
            ),
            const SizedBox(
              width: 6,
            ),
            Text(
              (widget.currency ?? '').toUpperCase(),
              style:
                  context.font28().copyWith(fontWeight: MSXFontWeightXT.medium),
            ),
          ],
        ),
        const SizedBox(
          height: 8,
        ),
        Text(
          context.l10n().wallet_withdraw_can_amount_title,
          style:
              context.font14().copyWith(color: context.cvColors().textSecond),
        ),
        const SizedBox(
          height: 30,
        ),
        const MSXCommonDividerLine(),
        const SizedBox(
          height: 20,
        ),
        ...items.map((e) => getDepositeItem(e)).toList()
      ],
    );
  }

  Widget getBillDetail() {
    switch (detailType) {
      case MSXBillDetailEnum.deposite:
        return getDepositeDetail();
      case MSXBillDetailEnum.distribute:
        return getDistributeDetail();
      case MSXBillDetailEnum.withdrawl:
        return SingleChildScrollView(child: getWithdrawDetail());
      default:
        return Container();
    }
  }

  Widget getWithdrawDetail() {
    if (withdrawDetail == null) {
      return const MSXBillDepositeShimmer();
    }

    int statusValue = withdrawDetail!.status ?? -1;
    Widget header = const SizedBox();
    MSXWithdrawStatus status =
        MSXWithdrawStatusExtension.value(statusValue);
    if (!(status == MSXWithdrawStatus.success ||
        status == MSXWithdrawStatus.failure ||
        status == MSXWithdrawStatus.cancel)) {
      header = MSXWalletWithdrawStep(detailModel: withdrawDetail!);
    } else {
      header = Column(
        children: [
          const SizedBox(
            height: 20,
          ),
          SizedBox(
            width: 40,
            height: 40,
            child: status.image(),
          ),
          const SizedBox(
            height: 4,
          ),
          Text(
            status.text(context),
            style: context.h8().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium2),
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                (withdrawDetail?.getWithdrawAmount() ?? '').toDecimalString() ??
                    '',
                style: context
                    .display3()
                    .copyWith(fontWeight: MSXFontWeightXT.medium2),
              ),
              const SizedBox(
                width: 4,
              ),
              Text(
                (withdrawDetail?.currency ?? '').toUpperCase(),
                style: context
                    .display3()
                    .copyWith(fontWeight: MSXFontWeightXT.medium2),
              ),
            ],
          ),
          const SizedBox(
            height: 4,
          ),
          Text(
            context.l10n().wallet_withdraw_can_amount_title,
            style: context.h4(),
          ),
          Visibility(
              visible: cancelReason != null && cancelReason != "",
              child: getCancelWithdrawal()),
          // getQuestionWidget(status),
          const SizedBox(
            height: 30,
          ),
          Container(
            height: 6,
            color: context.cvColors().inputBackground,
          ),
          const SizedBox(
            height: 20,
          ),
        ],
      );
    }

    List<MSXCustomWalletsBillDetailItemMode> items = [];
    String type = (withdrawDetail!.type == 1 &&
            withdrawDetail!.accountType != null)
        ? context.l10n().wallet_transfer_type_in
        : (withdrawDetail!.isEscort != null && withdrawDetail!.isEscort == 1)
            ? context.l10n().forty_five_days_escort_title
            : context.l10n().wallet_transfer_type_out;
    var date =
        DateTime.fromMillisecondsSinceEpoch(withdrawDetail?.createdTimes ?? 0);
    var formatter = DateFormat('yyyy/MM/dd HH:mm:ss');
    String saveData = formatter.format(date);

    if (withdrawDetail!.type == 0) {
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfrom_coin,
          withdrawDetail!.currency?.toUpperCase() ?? '',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().withdraw_type_title, type, false, false));

      if (_kShowConfirmations) {
        items.add(MSXCustomWalletsBillDetailItemMode(
            context.l10n().wallet_confirmations_number,
            "${withdrawDetail!.confirmations?.toString() ?? ''}/${withdrawDetail!.maxConfirmations?.toString() ?? ''}",
            false,
            false));
      }
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfer_network,
          withdrawDetail!.chain ?? '',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_address,
          withdrawDetail!.address ?? '',
          true,
          true));
      if (withdrawDetail!.isNeedMemo == 1) {
        String memo = withdrawDetail?.memo ?? '';
        items.add(MSXCustomWalletsBillDetailItemMode('Memo',
            memo.isEmpty ? '--' : memo, memo.isEmpty ? false : true, false));
      }

      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_amount,
          '${withdrawDetail!.amount?.toDecimalString() ?? ''} ${withdrawDetail!.currency?.toUpperCase() ?? ''}',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_fee_amount_only,
          '${withdrawDetail!.fee?.toDecimalString() ?? ''} ${withdrawDetail!.feeCurrency?.toUpperCase() ?? ''}',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_recharge_save_data, saveData, false, false));
      if (status == MSXWithdrawStatus.success) {
        // 交易哈希插在提币地址之后；确认数隐藏时前面少一项，位置随之前移。
        items.insert(
            _kShowConfirmations ? 5 : 4,
            MSXCustomWalletsBillDetailItemMode(
                context.l10n().wallet_transaction_hashing,
                withdrawDetail!.transactionId ?? '',
                true,
                true));
      }
    } else if (withdrawDetail!.type == 1 &&
        withdrawDetail!.internalTransferType == 0) {
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfrom_coin,
          withdrawDetail!.currency?.toUpperCase() ?? '',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().withdraw_type_title, type, false, false));

      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfer_network,
          withdrawDetail!.chain ?? '',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_address,
          withdrawDetail!.address ?? '',
          true,
          true));
      if (withdrawDetail!.isNeedMemo == 1) {
        String memo = withdrawDetail?.memo ?? '';
        items.add(MSXCustomWalletsBillDetailItemMode('Memo',
            memo.isEmpty ? '--' : memo, memo.isEmpty ? false : true, false));
      }
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_amount,
          '${withdrawDetail!.amount?.toDecimalString() ?? ''} ${withdrawDetail!.currency?.toUpperCase() ?? ''}',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_fee_amount_only,
          '${withdrawDetail!.fee?.toDecimalString() ?? ''} ${withdrawDetail!.feeCurrency?.toUpperCase() ?? ''}',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_recharge_save_data, saveData, false, false));
    } else if (withdrawDetail!.type == 1 &&
        withdrawDetail!.internalTransferType == 1) {
      String countryCode = withdrawDetail!.countryCode ?? '';
      String account = countryCode.isEmpty
          ? withdrawDetail!.address ?? ''
          : '+${withdrawDetail!.countryCode ?? ''} ${withdrawDetail!.address ?? ''}';
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfrom_coin,
          withdrawDetail!.currency?.toUpperCase() ?? '',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().withdraw_type_title, type, false, false));

      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_receiving_account,
          account,
          true,
          false));

      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().withdraw_account_id,
          withdrawDetail!.toUserId?.toString() ?? '',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_amount,
          '${withdrawDetail!.amount?.toDecimalString() ?? ''} ${withdrawDetail!.currency?.toUpperCase() ?? ''}',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_fee_amount_only,
          '${withdrawDetail!.fee?.toDecimalString() ?? ''} ${withdrawDetail!.feeCurrency?.toUpperCase() ?? ''}',
          false,
          false));
      items.add(MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_recharge_save_data, saveData, false, false));
    }

    return Column(
      children: [header, ...items.map((e) => getDepositeItem(e)).toList()],
    );
  }

  Widget getDepositeDetail() {
    if (detail == null) {
      return const MSXBillDepositeShimmer();
    }
    int statusValue = detail!.status ?? -1;
    bool showUnderLine = (detail?.type == 0 || detail?.accountType == null);
    // 转出地址：优先使用 fromAddr（转出方），为空时退回 address。
    String account = detail!.depositFromDisplay;
    String currency = detail?.currency ?? '';
    String fee = (detail?.fee?.toString().toDecimalString() ?? '0') +
        currency.toUpperCase();
    var date = DateTime.fromMillisecondsSinceEpoch(detail?.createdTimes ?? 0);
    var formatter = DateFormat('yyyy/MM/dd HH:mm:ss');
    String saveData = formatter.format(date);
    num? unLockConfirmations = detail?.unLockConfirmations ?? 0;
    num? unLockMaxConfirmations = detail?.unLockMaxConfirmations ?? 0;
    String unlockTile = unLockConfirmations >= unLockMaxConfirmations
        ? context.l10n().deposite_has_unlock
        : context.l10n().deposite_has_not_unlock;
    // 充值账户：USDT 入资金账户，RWA 代币入 RWA 现货，与充值页规则一致。
    final depositAccount = MSXWithdrawBalanceSource.depositAccountName(
        detail?.currency, context.l10n());

    List<MSXCustomWalletsBillDetailItemMode> items = [
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfrom_coin,
          detail?.currency?.toUpperCase() ?? '',
          false,
          false),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transfer_network,
          detail?.chain ?? '',
          false,
          false),
      if (_kShowConfirmations)
        MSXCustomWalletsBillDetailItemMode(
            context.l10n().wallet_confirmations_number,
            "${detail?.confirmations ?? 0}/${detail?.maxConfirmations ?? 0}",
            false,
            false),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_top_up_account,
          depositAccount,
          false,
          false),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_deposit_from_address,
          account,
          true,
          showUnderLine),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_transaction_hashing,
          detail?.transactionId ?? '',
          true,
          showUnderLine),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_withdraw_fee_amount_only, fee, false, false),
      MSXCustomWalletsBillDetailItemMode(
          context.l10n().wallet_recharge_save_data, saveData, false, false),
    ];
    if (detail!.type == 1) {
      if (detail!.accountType == null) {
        items = [
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_transfrom_coin,
              detail?.currency?.toUpperCase() ?? '',
              false,
              false),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_top_up_account,
              depositAccount,
              false,
              false),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_transfer_network,
              detail?.chain ?? '',
              false,
              false),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_deposit_from_address,
              account,
              true,
              showUnderLine),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_transaction_hashing,
              detail?.transactionId ?? '',
              true,
              false),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_recharge_save_data, saveData, false, false),
        ];
      } else {
        items = [
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_transfrom_coin,
              detail?.currency?.toUpperCase() ?? '',
              false,
              false),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_top_up_account,
              depositAccount,
              false,
              false),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_deposit_internal_account,
              account,
              true,
              showUnderLine),
          // 用户内部转账暂时隐藏“交易哈希”行；需要恢复时取消下面注释即可。
          // MSXCustomWalletsBillDetailItemMode(
          //     context.l10n().wallet_transaction_hashing,
          //     detail?.transactionId ?? '',
          //     true,
          //     showUnderLine),
          MSXCustomWalletsBillDetailItemMode(
              context.l10n().wallet_recharge_save_data, saveData, false, false),
        ];
      }
    }

    ///解锁数量
    if (_kShowFundUnlockStatus) {
      items.add(
        MSXCustomWalletsBillDetailItemMode(
            context.l10n().deposite_wallets_status,
            '$unlockTile(${unLockConfirmations.toString()}/${unLockMaxConfirmations.toString()})',
            false,
            false),
      );
    }

    MSXDepositStatus status = MSXDepositStatusExtension.value(statusValue);
    return Column(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.center,
      // mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          height: 20,
        ),
        SizedBox(
          width: 40,
          height: 40,
          child: status.image(),
        ),
        const SizedBox(
          height: 4,
        ),
        Text(
          status.text(context),
          style: context.h8().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: MSXFontWeightXT.medium2),
        ),
        const SizedBox(
          height: 10,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          // crossAxisAlignment: CrossAxisAlignment.baseline,
          children: [
            Text(
              (detail?.amount ?? '').toDecimalString() ?? '',
              style: context
                  .display3()
                  .copyWith(fontWeight: MSXFontWeightXT.medium2),
            ),
            const SizedBox(
              width: 4,
            ),
            Text(
              (detail?.currency ?? '').toUpperCase(),
              style: context
                  .display3()
                  .copyWith(fontWeight: MSXFontWeightXT.medium2),
            ),
          ],
        ),
        const SizedBox(
          height: 4,
        ),
        Text(
          context.l10n().wallet_withdraw_can_amount_title,
          style: context.h4(),
        ),
        const SizedBox(
          height: 30,
        ),
        Container(
          height: 6,
          color: context.cvColors().inputBackground,
        ),
        const SizedBox(
          height: 20,
        ),
        ...items.map((e) => getDepositeItem(e)).toList()
      ],
    );
  }

  Widget getDepositeItem(MSXCustomWalletsBillDetailItemMode item) {
    double sWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 100,
            child: item.title == context.l10n().deposite_wallets_status
                ? InkWell(
                    onTap: () {
                      showBasicDialog(
                          context: context,
                          title: context.l10n().hint,
                          positiveText: context.l10n().confirm,
                          content: context.l10n().deposite_wallets_status_desc);
                    },
                    child: MSXDashedUnderlineText(
                      text: item.title,
                      style: context
                          .h8()
                          .copyWith(color: context.cvColors().textSecond),
                    ),
                  )
                : Text(
                    item.title,
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textSecond),
                  ),
          ),
          const SizedBox(
            width: 30,
          ),
          Expanded(
            child: InkWell(
              onTap: () {
                // 提币地址（提币详情）与转出地址（充值详情）均可点击跳转区块浏览器；
                // 用户内部转账的“收款账号”没有区块链地址，不跳转。
                if (item.title == context.l10n().wallet_withdraw_address ||
                    item.title == context.l10n().wallet_deposit_from_address) {
                  if (detailType == MSXBillDetailEnum.deposite) {
                    String? url = detail?.completeBlockLink;

                    pushToWebView(url: url);
                  } else if (detailType == MSXBillDetailEnum.withdrawl) {
                    String? url = withdrawDetail?.completeBlockLink;
                    pushToWebView(url: url);
                  }
                } else if (item.title ==
                    context.l10n().wallet_transaction_hashing) {
                  if (detailType == MSXBillDetailEnum.deposite) {
                    String? url = detail?.completeTradeLink;
                    pushToWebView(url: url);
                  } else if (detailType == MSXBillDetailEnum.withdrawl) {
                    String? url = withdrawDetail?.completeTradeLink;
                    pushToWebView(url: url);
                  }
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                // mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  item.showCopy
                      ? InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: item.value));
                            XCMToast.success(context.l10n().copy_success);
                          },
                          child: SvgPicture.asset(
                              width: 16,
                              height: 16,
                              // colorFilter: ColorFilter.mode(
                              //     context.cvColors().iconFillColor, BlendMode.srcATop),
                              context.assetNoDark(MsximageAsset.assetSvgMsxThirdPayP2p)),
                        )
                      : const SizedBox(),
                  const SizedBox(
                    width: 4,
                  ),
                  Flexible(
                    // fit: FlexFit.tight,
                    child: Text(
                      softWrap: true,
                      textAlign: TextAlign.end,
                      item.value,
                      style: context.font14().copyWith(
                          decoration: item.showUnderLine
                              ? TextDecoration.underline
                              : null),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget getDepositeQuestionWidget(MSXDepositStatus status) {
    if (status == MSXDepositStatus.success ||
        status == MSXDepositStatus.failure) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: InkWell(
          onTap: () {
            String lan = MSXAppInfoManager().getZendeskLang();
            final url =
                "https://jcwork.zendesk.com/hc/$lan/articles/4415753597465-%E6%8F%90%E7%8F%BE%E6%9C%AA%E5%88%B0%E8%B3%AC";
            pushToWebView(url: url);
          },
          child: Text(
            context.l10n().wallet_withdrawals_not_arrived,
            style: context.h4().copyWith(
                  color: context.cvColors().main,
                  decoration: TextDecoration.underline,
                ),
          ),
        ),
      );
    }
    return const SizedBox();
  }

  ///wallet_withdrawals_not_arrived
  Widget getQuestionWidget(MSXWithdrawStatus status) {
    if (status == MSXWithdrawStatus.success ||
        status == MSXWithdrawStatus.failure) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: InkWell(
          onTap: () {
            String lan = MSXAppInfoManager().getZendeskLang();
            final url =
                "https://jcwork.zendesk.com/hc/$lan/articles/4415753597465-%E6%8F%90%E7%8F%BE%E6%9C%AA%E5%88%B0%E8%B3%AC";
            pushToWebView(url: url);
          },
          child: Text(
            context.l10n().wallet_withdrawals_not_arrived,
            style: context.h4().copyWith(
                  color: context.cvColors().main,
                  decoration: TextDecoration.underline,
                ),
          ),
        ),
      );
    }
    return const SizedBox();
  }

  ///wallet_withdrawals_cancel
  Widget getCancelWithdrawal() {
    return Padding(
      padding: const EdgeInsets.only(top: 9, left: 16, right: 16),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min, // 使Row的宽度最小化，适应内容
          children: [
            // 图标
            SvgPicture.asset(
              context.asset(
                  MsximageAsset.assetSvgMsxWalletsWithdrawCancelReason,
                  noDark: true),
              width: 15,
              height: 15,
            ),
            const SizedBox(width: 3),
            // 文本
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  cancelReason ?? "",
                  style: context.h4().copyWith(
                        fontWeight: MSXFontWeightXT.medium2,
                        color: context.cvColors().red,
                        height: 1.0,
                      ),
                  textAlign: TextAlign.left, // 文案左对齐
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
