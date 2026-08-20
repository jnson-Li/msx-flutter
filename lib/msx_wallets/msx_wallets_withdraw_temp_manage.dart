import 'package:flutter/material.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_ui/msx_safety_home_asset_page.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

class MSXWalletsWithdrawTempManage {
  String? amount;
  String? address;
  String? chainID;
  String? type;
  String? memo;
  int? flag;
  String? currency;

  String? currencyId;
  String? countryCode;
  String? accountType;
  bool? outter;
  bool? isWhiteList;

  bool? isNeedMemo;

  bool? isSafetyWallet;
  String? transactionType;

  MSXWalletsWithdrawTempManage._internal();

  static final MSXWalletsWithdrawTempManage _singleton =
      MSXWalletsWithdrawTempManage._internal();

  factory MSXWalletsWithdrawTempManage() => _singleton;

  setData(
      String amount,
      String address,
      String chainID,
      String type,
      String memo,
      int flag,
      String currency,
      bool isWhiteList,
      bool isNeedMemo,
      String? transactionType) {
    this.amount = amount;
    this.address = address;
    this.chainID = chainID;
    this.type = type;
    this.memo = memo;
    this.flag = flag;
    this.currency = currency;
    outter = true;
    this.isWhiteList = isWhiteList;
    this.isNeedMemo = isNeedMemo;
    isSafetyWallet = false;
    this.transactionType = transactionType;
  }

  setInnerData(
      String address,
      String amount,
      String currencyId,
      String? countryCode,
      int flag,
      String accountType,
      String currency,
      bool isWhiteList) {
    this.address = address;
    this.amount = amount;
    this.currencyId = currencyId;
    this.countryCode = countryCode;
    this.flag = flag;
    this.accountType = accountType;
    this.currency = currency;
    outter = false;
    this.isWhiteList = isWhiteList;
    this.isSafetyWallet = false;
  }

  setSafetyWalletData(
      String amount,
      String address,
      String chainID,
      String type,
      String memo,
      int flag,
      String currency,
      bool isWhiteList,
      bool isNeedMemo) {
    this.amount = amount;
    this.address = address;
    this.chainID = chainID;
    this.type = type;
    this.memo = memo;
    this.flag = flag;
    this.currency = currency;
    outter = true;
    this.isSafetyWallet = true;
    this.isWhiteList = isWhiteList;
    this.isNeedMemo = isNeedMemo;
  }

  clearData() {
    amount = null;
    address = null;
    chainID = null;
    type = null;
    memo = null;
    flag = null;
    currency = null;
    outter = null;
    countryCode = null;
    accountType = null;
    currencyId = null;
    isWhiteList = null;
    isNeedMemo = null;
    isSafetyWallet = null;
  }

  withdrawCurrency(String? faResultId, BuildContext context) {
    if (outter == null) {
      return;
    }
    if (outter == true) {
      if (isSafetyWallet == true) {
        withdrawSafetyWalletCurrency(faResultId, context);
      } else {
        withdrawChainCurrency(faResultId, context);
      }
    } else {
      withdrawInnerCurrency(faResultId, context);
    }
  }

  withdrawInnerCurrency(String? faResultId, BuildContext context) {
    MSXLoading.show();
    MSXWithdrawRepository().withdrawInnerCurrency(
        address ?? '',
        amount ?? '',
        faResultId ?? '',
        currencyId ?? '',
        countryCode,
        flag.toString(),
        accountType ?? '', (error) {
      MSXLoading.dismiss();
      clearData();
      if (error.mc == withdrawFreezeCode) {
        eventBus.fire(showFreezeError);
      } else {
        final maList = error.ma.map((it) => it.toString()).toList();
        var value = MSXLocalizationUtils.getString(context, error.mc,
            args: maList);
        XCMToast.error(value);
      }
      context.pop();
      return true;
    }).then((value) {
      String withdrawAmount = amount ?? '';
      String withdrawCurrency = currency ?? '';

      String router = MSXWalletsRouters.withdrawResult(isWhiteList ?? false,
          withdrawAmount, withdrawCurrency, value['id'] ?? '');
      context.replace(router);
      MSXLoading.dismiss();
      clearData();
    });
  }

  withdrawChainCurrency(String? faResultId, BuildContext context) {
    MSXLoading.show();

    MSXWithdrawRepository().withdrawChainCurrency(
        address ?? '',
        amount ?? '',
        faResultId ?? '',
        chainID ?? '',
        type ?? '',
        memo,
        flag.toString(),
        transactionType, (error) {
      clearData();
      MSXLoading.dismiss();
      if (error.mc == withdrawFreezeCode) {
        eventBus.fire(showFreezeError);
      } else {
        final maList = error.ma.map((it) => it.toString()).toList();
        var value = MSXLocalizationUtils.getString(context, error.mc,
            args: maList);
        XCMToast.error(value);
      }
      context.pop();
      return true;
    }).then((value) {
      String withdrawAmount = amount ?? '';
      String withdrawCurrency = currency ?? '';

      String router = MSXWalletsRouters.withdrawResult(isWhiteList ?? false,
          withdrawAmount, withdrawCurrency, value['id'] ?? '');
      context.replace(router);
      MSXLoading.dismiss();
      clearData();
    });
  }

  withdrawSafetyWalletCurrency(String? faResultId, BuildContext context) {
    MSXLoading.show();

    MSXWithdrawRepository().withdrawSafetyWalletCurrency(
        address ?? '',
        amount ?? '',
        faResultId ?? '',
        chainID ?? '',
        type ?? '',
        memo,
        flag.toString(), (error) {
      clearData();
      MSXLoading.dismiss();
      if (error.mc == withdrawFreezeCode) {
        eventBus.fire(showFreezeError);
      } else {
        final maList = error.ma.map((it) => it.toString()).toList();
        var value = MSXLocalizationUtils.getString(context, error.mc,
            args: maList);
        XCMToast.error(value);
      }
      context.pop();
      return true;
    }).then((value) {
      XCMToast.success(context.l10n().safety_wallet_deposit_action_success);
      MSXLoading.dismiss();
      String router =
          MSXWalletMainRouters.walletSpotSafetyWalletHomeAssetPagePath;
      context.popUntil(router);
      clearData();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      XCMToast.error(error.toString());
      clearData();
    });
  }
}
