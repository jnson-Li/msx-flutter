import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_private_key_dialog_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_web3_wallet/msx_router/msx_web3_wallets_routers.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

enum MSXChainType { create, import, other }

class MSXCommonUtils {
  //显示钱6位和后6位
  static String formatLongString(String input) {
    if (input == null || input.isEmpty) {
      return '--';
    }
    if (input.length <= 12) {
      return input;
    }
    return '${input.substring(0, 6)}...${input.substring(input.length - 6)}';
  }

  //输入框下面的按钮是否可以点击
  static bool isButtonEnable(String input) {
    // return input.isNotEmpty&&
    //     MSXJCRegexp.loginPassword.regexp.hasMatch(input);
    return input.trim().isNotEmpty && input.trim().length >= 8;
  }

  static MSXChainType operateChainType(String chain) {
    if (chain.contains("create")) {
      return MSXChainType.create;
    } else if (chain.contains("importByPriKey")) {
      //私钥创建
      return MSXChainType.import;
    } else {
      return MSXChainType.other;
    }
  }

  //转utc+8时间
  static String timestampToUTC8(dynamic timestamp, {bool isMillis = true}) {
    var time;
    if (timestamp is String) {
      time = int.parse(timestamp);
    } else {
      time = timestamp;
    }

    final utcDateTime = DateTime.fromMillisecondsSinceEpoch(
      isMillis ? time : time * 1000,
      isUtc: true,
    );

    // 或者显式添加8小时
    final localDateTime = utcDateTime.add(Duration(hours: 8));

    return DateFormat('yyyy-MM-dd HH:mm:ss').format(localDateTime);
  }

  static String timestampToUTC2(dynamic timestamp) {
    var time;
    if (timestamp is String) {
      time = int.parse(timestamp);
    } else {
      time = timestamp;
    }

    if (time.toString().length == 10) {
      time = time * 1000;
    }

    final utcDateTime = DateTime.fromMillisecondsSinceEpoch(
      time,
      isUtc: true,
    );

    final localDateTime = utcDateTime.add(Duration(hours: 8));
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(localDateTime);
  }

  //获取交易类型
  // 0:外层主链币转移
  // 1:合约内层主链币转移
  // 2:token转移
  static String getDealTitle(
      {required BuildContext context,
      required String txType,
      bool isJuChain = false}) {
    // if (isJuChain) {
    //   if (txType == "1") {
    //     return context.l10n().transfer;
    //   }
    //   return context.l10n().contract_request;
    // } else {
    //   if (txType == "0" || txType == "1" || txType == "2") {
    //     return context.l10n().transfer;
    //   }
    //   return context.l10n().contract_request;
    // }

    if (txType == "1") {
      return context.l10n().transfer;
    } else if (txType == "2") {
      return context.l10n().contract_request;
    } else {
      return context.l10n().contract_request;
    }
  }

  //获取交易类型
  // 0:外层主链币转移
  // 1:合约内层主链币转移
  // 2:token转移
  static String getDealAddress(
      {required String txType,
      String contractAddress = "",
      String transferAddress = ""}) {
    if (txType == "0") {
      return formatLongString(transferAddress);
    } else if (txType == "1") {
      return formatLongString(contractAddress);
    } else if (txType == "2") {
      return formatLongString(transferAddress);
    }
    return "";
  }

  static Future<bool> checkPsw(
      BuildContext context, String chain, String psw) async {
    if (operateChainType(chain) == MSXChainType.import) {
      try {
        await MSXWeb3AccountService.ins.getPrivateKey(pwd: psw);
        return true;
      } catch (e) {
        XCMToast.error(context.l10n().error_psw);
        return false;
      }
    } else {
      try {
        await MSXWeb3AccountService.ins.getMnemonic(pwd: psw);
        return true;
      } catch (e) {
        XCMToast.error(context.l10n().error_psw);
        return false;
      }
    }
  }

  //根据助记词或者是私钥，进行跳转
  static Future toNext(BuildContext context, String chain, String psw,
      {bool isBackups = false}) async {
    if (operateChainType(chain) == MSXChainType.import) {
      WalletEntity data = await MSXWeb3AccountService.ins.getWallet();
      return context.push(MSXWeb3WalletsRouters.WEB3_SHOW_PRIVATE_KEY, extra: {
        MSXWeb3WalletsRouters.PSW_KEY: psw,
        MSXWeb3WalletsRouters.WALLET_INFO: data
      });
    } else {
      return MSXCommonDialogWidget.show(
              context: context,
              child: MSXPrivateKeyDialogWidget(
                  type: MSXPrivateKeyDialogWidgetType.showMnemonic))
          .then((value) {
        if (value == true) {
          context.push(MSXWeb3WalletsRouters.web3WalletViewMnemonic, extra: {
            MSXWeb3WalletsRouters.PSW_KEY: psw,
            MSXWeb3WalletsRouters.IS_TO_BACKUPS: isBackups,
            MSXWeb3WalletsRouters.IS_VAULT:false});
        }
      });
    }
  }

  ///获取数据库内初始创建的名字，用于对外比较
  static String compareTheDaoWalletName(BuildContext context, String name) {
    if (name.startsWith("[[account]]")) {
      return name.replaceFirst(
          "[[account]]", context.l10n().wallet_fiat_account);
    }
    return name;
  }

  static bool isTimeDifferenceExceededDays(int timestamp1, int timestamp2,
      {int days = 60}) {
    final difference = (timestamp1 - timestamp2).abs();
    final daysInMilliseconds = days * 24 * 60 * 60 * 1000;
    return difference > daysInMilliseconds;
  }

  static Color limitPriceStrColor(BuildContext context, String? input) {
    if (input == null || input.contains("--")) {
      return context.cvColors().textFirst;
    } else if (input.contains("+")) {
      return context.cvColors().positive;
    } else if (input.contains("-")) {
      return context.cvColors().negative;
    }
    return context.cvColors().textFirst;
  }

  static Color limitPriceColor(
      BuildContext context, dynamic before, dynamic after) {
    num? beforeNumber;
    num? afterNumber;
    if (before is num) {
      beforeNumber = before;
    } else if (before is String) {
      beforeNumber = num.tryParse(before);
    } else {
      return context.cvColors().textFirst;
    }
    ;

    if (after is num) {
      afterNumber = after;
    } else if (after is String) {
      afterNumber = num.tryParse(after);
    } else {
      return context.cvColors().textFirst;
    }

    if (beforeNumber == null || afterNumber == null) {
      return context.cvColors().textFirst;
    }

    if (beforeNumber > afterNumber) {
      return context.cvColors().negative;
    } else {
      return context.cvColors().positive;
    }
  }

  static String limitPriceTxt(dynamic before, dynamic after) {
    num? beforeNumber;
    num? afterNumber;
    if (before is num) {
      beforeNumber = before;
    } else if (before is String) {
      beforeNumber = num.tryParse(before);
    } else {
      return "";
    }
    ;

    if (after is num) {
      afterNumber = after;
    } else if (after is String) {
      afterNumber = num.tryParse(after);
    } else {
      return "";
    }

    if (beforeNumber == null || afterNumber == null) {
      return "";
    }

    if (beforeNumber > afterNumber) {
      return "-${beforeNumber - afterNumber}";
    } else {
      return "+${beforeNumber + afterNumber}";
    }
  }

  //1: 接收, 2: 发送, 3: 交易, 4: 交易失败, 5: 合约交互
  static String dealTypeStr(BuildContext context, int? type) {
    switch (type) {
      case 2:
        return context.l10n().receive;
      case 1:
        return context.l10n().send;
      case 3:
        return context.l10n().jupay_transaction;
      case 4:
        return context.l10n().deal_fail;
      case 5:
        return context.l10n().contract_request;
      case 0:
        return context.l10n().web3_home_tab_pending;
      default:
        return context.l10n().jupay_other;
    }
  }

  //1: 接收, 2: 发送, 3: 交易, 4: 交易失败, 5: 合约交互
  static MSXWeb3TransactionDetailTxType getWeb3TxType(int? type) {
    switch (type) {
      case 2:
        return MSXWeb3TransactionDetailTxType.received;
      case 1:
        return MSXWeb3TransactionDetailTxType.sent;
      case 3:
        return MSXWeb3TransactionDetailTxType.transaction;
      case 4:
        return MSXWeb3TransactionDetailTxType.transactionFailed;
      case 5:
        return MSXWeb3TransactionDetailTxType.contractInteraction;
      case 0:
        return MSXWeb3TransactionDetailTxType.pending;
      default:
        return MSXWeb3TransactionDetailTxType.pending;
    }
  }

  static String dealTypeSplit(int? type) {
    switch (type) {
      case 1:
        return "-";
      case 2:
        return "+";
      default:
        return "";
    }
  }

  static Color dealTypeColor(BuildContext context, int? type) {
    switch (type) {
      case 1:
        return context.cvColors().positive;
      case 2:
        return context.cvColors().negative;
      default:
        return context.cvColors().textFirst;
    }
  }

  static bool isNumberThan0(String? input) {
    if (input == null || input.trim().isEmpty) return false;
    double? number = double.tryParse(input);
    return number != null && number > 0;
  }

  //获取host
  static String extractHost(String url) {
    try {
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'https://$url';
      }

      Uri uri = Uri.parse(url);
      return uri.host;
    } catch (e) {
      return '';
    }
  }
}
