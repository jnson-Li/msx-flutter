import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_trade_coins_page.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_add_address_inner_page.dart';
import 'package:msx/msx_wallets/msx_wallets_add_address_outter_page.dart';
import 'package:msx/msx_wallets/msx_wallets_address_page.dart';
import 'package:msx/msx_wallets/msx_wallets_apply_recharge.dart';
import 'package:msx/msx_wallets/msx_wallets_open_fast_setting.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_currency_list.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_fio.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_main.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_question.dart';
import 'package:msx/msx_wallets/msx_wallets_save_address_qr.dart';
import 'package:msx/msx_wallets/msx_wallets_show_more_address.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_currency_list.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_main.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_result.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_select_area.dart';
import 'package:go_router/go_router.dart';

enum MSXRechargeFromAccountType {
  spot("SPOT"),
  futures("FUTURES");

  final String value;

  const MSXRechargeFromAccountType(this.value);

  static MSXRechargeFromAccountType? fromString(dynamic value) =>
      MSXRechargeFromAccountType.values
          .firstOrNullWhere((element) => element.value == value);
}

enum MSXWalletWithdrawType {
  inner("1"), //内部
  outter("0"); //区块链

  final String value;

  const MSXWalletWithdrawType(this.value);

  static MSXWalletWithdrawType? fromString(dynamic value) =>
      MSXWalletWithdrawType.values
          .firstOrNullWhere((element) => element.value == value);
}

///1充值 2提现 3添加地址
enum MSXWalletAddressFunc {
  recharge("1"),
  withdraw("2"),
  addAddress("3"); //添加地址

  final String value;

  const MSXWalletAddressFunc(this.value);

  static MSXWalletAddressFunc? fromString(dynamic value) =>
      MSXWalletAddressFunc.values
          .firstOrNullWhere((element) => element.value == value);
}

class MSXWalletsRouters {
  ///多地址充值
  static const walletShowMoreAddress = '/show-more-address';

  ///充值币种列表
  static const rechargCoinPath = "/recharge-coin-list";

  ///充值主页
  static const rechargeMainPath = "/recharge-main";
  ///添加资金
  static const addFounds = "/add-founds";

  ///FIO注册页面
  static const rechargeFIOPath = '/recharge-fio';

  ///保存地址二维码页面
  static const rechargeSaveAddressQRPath = '/recharge-save-address-qr';

  static const rechargeApplyFastPath = '/recharge-apply-fast';

  static const rechargeQuestionPath = '/recharge-question-list';

  ///提币币种
  static const withdrawCoinPath = '/withdraw-coin-list';

  ///提现主页面
  static const withdrawMainPath = '/withdraw-main';

  static const openFastSetting = '/open-fast-withdraw-setting';

  static const withdrawResultPath = '/withdraw-result';

  static const withdrawSelectAreaPath = '/withdraw-select-area';

  static const withdrawAddressList = '/withdraw-address-list';

  static const withdrawAddAddress = '/withdraw-add-address';
  static const withdrawAddInnerAddress = '/withdraw-add-inner-address';

  static String getFastSetting() {
    return openFastSetting;
  }

  static String rechargeSaveAddressQr(String coin, String name, String chain,
      String memo, String address, String coinUrl) {
    return '$rechargeSaveAddressQRPath?coin=$coin&name=$name&chain=$chain&memo=$memo&address=$address&coinUrl=$coinUrl';
  }

  /// 充值主页面 coin:usdt fromAccount:SPOT,FUTURES
  static String rechargeMain(String coin, MSXRechargeFromAccountType fromAccount) {
    String path =
        '$rechargeMainPath?coin=$coin&fromAccount=${fromAccount.value}';
    return path;
  }

  /// id 币种关联id， domain: 域名jccom
  static String rechargeFIO(String id, String domain) {
    String path = rechargeFIOPath;
    return '$path?id=$id&domain=$domain';
  }

  //申请加速 chainID 链ID
  static String rechargeApplyFast(String coin, String chainID) {
    return "$rechargeApplyFastPath?coin=$coin&chainID=$chainID";
  }

  ///申请加速问题列表
  static String rechargeQuestion(String coin, String chainID) {
    return '$rechargeQuestionPath?coin=$coin&chainID=$chainID';
  }

  ///hiddenAdd = 1表示隐藏添加按钮
  static String rechagreShowMoreAddress(
      String chainID, String id, bool hiddenAdd, String address) {
    return "$walletShowMoreAddress?chainID=$chainID&id=$id&hiddenAdd=${hiddenAdd ? "1" : '0'}&address=$address";
  }

  static String withdrawWithCoinSelectPath(bool pop) {
    String popString = pop ? "1" : "0";
    return "$withdrawCoinPath?pop=$popString";
  }

  static String withdrawResult(
      bool isWhiteList, String amount, String currency, String bizId) {
    return '$withdrawResultPath?isWhiteList=${isWhiteList ? '1' : '0'}&amount=$amount&currency=$currency&bizId=$bizId';
  }

  static String withdrawArea() {
    return withdrawSelectAreaPath;
  }

  ///type = 0是区块链地址 type =1 内部地址
  static String withdrawAddressPage(MSXWalletWithdrawType type, String? coin,
      String? address, String? chainId, String? memo,String? addressId) {
    String router = "$withdrawAddressList?type=${type.value}";
    if (coin != null) {
      router = "$router&coin=$coin";
    }
    if (address != null) {
      if (address.isNotEmpty) {
        router = "$router&address=$address";
      }
    }
    if (chainId != null) {
      router = "$router&chainId=$chainId";
    }
    if (memo != null) {
      router = "$router&memo=$memo";
    }
    if (addressId != null) {
      router = "$router&addressId=$addressId";
    }
    return router;
  }

  /// 币种列表页面， fromAccount:SPOT,FUTURES, pop = 1 代表选择币种后不需要跳转到充值页面, type:1充值 2提现 3添加地址
  static String rechargeCoinList({
    required bool pop,
    MSXRechargeFromAccountType? fromAccount,
    MSXWalletAddressFunc type = MSXWalletAddressFunc.recharge,
    bool hideHotCoin = false,
    bool onlySoftnoteCoin = false,
  }) {
    final hideHotCoinS = hideHotCoin ? '1' : '0';
    final onlySoftnoteCoinS = onlySoftnoteCoin ? '1' : '0';
    if (fromAccount == null) {
      String path =
          '$rechargCoinPath?pop=${pop ? '1' : '0'}&type=${type.value}&hideHotCoin=$hideHotCoinS&onlySoftnoteCoin=$onlySoftnoteCoinS';
      return path;
    }
    String path =
        '$rechargCoinPath?pop=${pop ? '1' : '0'}&fromAccount=${fromAccount.value}&type=${type.value}&hideHotCoin=$hideHotCoinS&onlySoftnoteCoin=$onlySoftnoteCoin';
    return path;
  }

  static String withdrawAddAddres(
      String coin, String? chainId, String? address) {
    String router = withdrawAddAddress;
    router = "$router?coin=$coin";
    if (chainId != null) {
      router = "$router&chainId=$chainId";
    }
    if (address != null) {
      router = '$router&address=$address';
    }
    return router;
  }

  // accountType:1,2,3 为email，phone，userID  userCode：国家区域，address：地址
  static String withdrawInnerAddAddres(MSXWalletsWithdrawAccountType? accountType,
      String? userCode, String? address) {
    String param = '';

    if (accountType != null) {
      param = "accountType=${accountType.httpValue()}";
    }
    if (userCode != null) {
      if (param.isNotEmpty) {
        param = "$param&userCode=$userCode";
      } else {
        param = "userCode=$userCode";
      }
    }
    if (address != null) {
      if (param.isNotEmpty) {
        param = "$param&address=$address";
      } else {
        param = 'address=$address';
      }
    }
    if (param.isNotEmpty) {
      return "$withdrawAddInnerAddress?$param";
    }
    return withdrawAddInnerAddress;
  }

  static final routersList = [
    GoRoute(
      path: rechargCoinPath,
      builder: (context, state) {
        String popS = state.queryParams['pop'] ?? '0';
        String fromAccount = state.queryParams['fromAccount'] ?? 'SPOT';
        String typeS = state.queryParams['type'] ?? '1';
        String hideHotCoinS = state.queryParams['hideHotCoin'] ?? '0';
        String onlySoftnoteCoinS = state.queryParams['onlySoftnoteCoin'] ?? '0';

        bool pop = popS == '0' ? false : true;
        int type = typeS.toIntOrNull() ?? 1;
        bool hideHotCoin = hideHotCoinS == '0' ? false : true;
        bool onlySoftnoteCoin = onlySoftnoteCoinS == '0' ? false : true;
        return MSXWalletsRechargeCurrencyListPage(
          pop: pop,
          fromAccount: fromAccount,
          type: type,
          hideHotCoin: hideHotCoin,
          onlySoftnoteCoin: onlySoftnoteCoin,
        );
      },
    ),
    GoRoute(
      path: rechargeMainPath,
      builder: (context, state) {
        String coin = state.queryParams['coin'] ?? '';
        String fromAccount = state.queryParams['fromAccount'] ?? 'SPOT';
        return MSXWalletsRechargeMainPage(
          coin: coin,
          fromAccount: fromAccount,
        );
      },
    ),
    GoRoute(
      path: addFounds,
      builder: (context,state){
        String? type=state.queryParams['type'];
        return MSXTradeCoinsPage(type:type);
      }
    ),
    GoRoute(
      path: rechargeFIOPath,
      builder: (context, state) {
        String id = state.queryParams['id'] ?? '';
        String domain = state.queryParams['domain'] ?? '';
        return MSXWalletsRechargeFIOPage(
          id: id,
          domain: domain,
        );
      },
    ),
    GoRoute(
      path: rechargeSaveAddressQRPath,
      builder: (context, state) {
        String coin = state.queryParams['coin'] ?? '';
        String name = state.queryParams['name'] ?? '';
        String chain = state.queryParams['chain'] ?? '';
        String memo = state.queryParams['memo'] ?? '';
        String address = state.queryParams['address'] ?? '';
        String coinUrl = state.queryParams['coinUrl'] ?? '';
        return MSXWalletsSaveAddressQr(
            coin: coin,
            name: name,
            chain: chain,
            memo: memo,
            address: address,
            coinUrl: coinUrl);
      },
    ),
    GoRoute(
      path: withdrawCoinPath,
      builder: (context, state) {
        String pop = state.queryParams['pop'] ?? '1'; // 1代表 需要选择区块链和内部转账 0代表不需要

        return MSXWalletWithdrawCurrencyList(
          pop: pop == '1',
        );
      },
    ),
    GoRoute(
      path: withdrawMainPath,
      builder: (context, state) {
        String coin = state.queryParams['coin'] ?? 'USDT';
        String withdrawType = state.queryParams['type'] ?? '0'; //0 代表区块，1代码平台转账

        return MSXWalletsWithdrawMain(
          coin: coin,
          withdrawType: withdrawType,
        );
      },
    ),
    GoRoute(
      path: openFastSetting,
      builder: (context, state) {
        return const MSXWalletsOpenFastSetting();
      },
    ),
    GoRoute(
      path: rechargeApplyFastPath,
      builder: (context, state) {
        String currency = state.queryParams['coin'] ?? 'usdt';
        String chainID = state.queryParams['chainID'] ?? '';

        return MSXWalletsApplyRecharge(currency: currency, chainID: chainID);
      },
    ),
    GoRoute(
      path: rechargeQuestionPath,
      builder: (context, state) {
        String currency = state.queryParams['coin'] ?? 'usdt';
        String chainID = state.queryParams['chainID'] ?? '';
        return MSXWalletsRechargeQuestion(
          currency: currency,
          chainID: chainID,
        );
      },
    ),
    GoRoute(
      path: walletShowMoreAddress,
      builder: (context, state) {
        String chainID = state.queryParams['chainID'] ?? '';

        String id = state.queryParams['id'] ?? '';
        String hiddenAdd = state.queryParams["hiddenAdd"] ?? "0";
        String address = state.queryParams["address"] ?? '';

        return MSXWallteShowMoreAddress(
          chainID: chainID,
          id: id,
          hiddenAdd: hiddenAdd,
          address: address,
        );
      },
    ),
    GoRoute(
      path: withdrawResultPath,
      builder: (context, state) {
        String isWhiteList = state.queryParams["isWhiteList"] ?? '';
        String withdrawAmount = state.queryParams['amount'] ?? '';
        String currency = state.queryParams['currency'] ?? '';
        String bizId = state.queryParams['bizId'] ?? '';
        return MSXWalletsWithdrawResult(
          isWhiteList: isWhiteList,
          withdrawAmount: withdrawAmount,
          currency: currency,
          bizId: bizId,
        );
      },
    ),
    GoRoute(
      path: withdrawSelectAreaPath,
      builder: (context, state) {
        return const MSXWalletsWithdrawSelectArea();
      },
    ),
    GoRoute(
      path: withdrawAddressList,
      builder: (context, state) {
        String type = state.queryParams['type'] ?? '';
        String coin = state.queryParams['coin'] ?? '';
        String? address = state.queryParams['address'];
        String? chainId = state.queryParams['chainId'];
        String? memo = state.queryParams['memo'];
        String? addressId = state.queryParams['addressId'];
        return MSXWalletsWithdrawAddressPage(
          type: type,
          coin: coin,
          address: address,
          chainId: chainId,
          memo: memo,
          addressId: addressId,
        );
      },
    ),
    GoRoute(
      path: withdrawAddAddress,
      builder: (context, state) {
        String coin = state.queryParams['coin'] ?? '';
        String? address = state.queryParams['address'];
        String? chainId = state.queryParams['chainId'];

        return MSXWalletsAddOutterAddressPage(
          coin: coin,
          chainId: chainId,
          address: address,
        );
      },
    ),
    GoRoute(
      path: withdrawAddInnerAddress,
      builder: (context, state) {
        String? accountType = state.queryParams['accountType'];
        String? userCode = state.queryParams['userCode'];
        String? address = state.queryParams['address'];

        return MSXWalletsAddAddressInnerPage(accountType, userCode, address);
      },
    ),
  ];
}
