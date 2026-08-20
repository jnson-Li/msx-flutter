import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_controller.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_constant/msx_web3_constant.dart';
import 'package:vpn_connection_detector/vpn_connection_detector.dart';
import 'package:msx/msx_common/logger.dart';

//connect_type (连接方式: hotlist/recommended/manual_input)
enum MSXOpenDappType {
  hotlist('hotlist'),
  recommended('recommended'),
  manual_input('manual_input');

  final String value;
  const MSXOpenDappType(this.value);
}

enum MSXWeb3AssetType {
  native('native'),
  token('token');

  const MSXWeb3AssetType(this.value);
  final String value;
}

enum MSXWeb3TransactionType {
  swap('swap'),
  send('send'),
  receive('receive');

  const MSXWeb3TransactionType(this.value);
  final String value;
}

enum MSXWeb3TransactionStatus {
  broadcast('broadcast'),
  success('success'),
  pending('pending'),
  failed('failed');

  const MSXWeb3TransactionStatus(this.value);
  final String value;
}

enum MSXWeb3TransactionDetailTxType {
  //1: 接收, 2: 发送, 3: 交易, 4: 交易失败, 5: 合约交互
  sent('sent'),
  received('received'),
  transaction('transaction'),
  transactionFailed('transaction_failed'),
  pending('pending'),
  contractInteraction('contract_interactive');

  const MSXWeb3TransactionDetailTxType(this.value);
  final String value;
}

enum MSXWeb3TransferEntryPoint {
  asset_detail_page('asset_detail_page'),
  home_quick_send('home_quick_send');

  const MSXWeb3TransferEntryPoint(this.value);
  final String value;

  /// 从字符串值创建Web3TransferEntryPoint枚举实例
  static MSXWeb3TransferEntryPoint from(String value) =>
      MSXWeb3TransferEntryPoint.values.firstWhere(
        (element) => element.value == value,
        orElse: () => MSXWeb3TransferEntryPoint.asset_detail_page,
      );
}

class MSXWeb3EventsTrackUtil {
  static track(String eventName, {Map<String, dynamic>? properties}) {
    Map<String, dynamic> params = {};
    if (properties != null) {
      params.addAll(properties);
    }
    final walletVc = Get.find<MSXWalletController>();
    params[MSXConstants.WEB3_IS_VPN_OR_PROXY] = walletVc.isVPNActive.value;
    MSXEventsTrackUtil.track(eventName, properties: params);
  }

  /// 交易通用属性
  /// [chainId] 链ID
  /// [txHash] 交易哈希
  /// [assetType] 资产类型  // 例：native (原生代币), erc20, erc721, erc1155
  /// [amount] 转账金额
  /// [tokenSymbol] 代币符号
  /// [value_usdt] USDT价值
  /// [estimated_gas_fee] 估计的Gas费用主币为单位
  /// [tokenContractAddress] 代币合约地址
  /// [transactionType] 交易类型 例：Swap，Send，Revieve
  /// [nonce] 交易nonce
  /// [status] 交易状态
  /// [entry_point] 入口点
  /// [from_address] 付款地址
  /// [to_address] 收款地址
  static Map<String, dynamic> getTrackTransferCommonProperty({
    required String chainId,
    required String txHash,
    required MSXWeb3AssetType assetType,
    required String amount,
    required String tokenSymbol,
    required String estimated_gas_fee,
    String? value_usdt,
    required String tokenContractAddress,
    required MSXWeb3TransactionType transactionType,
    required String nonce,
    required MSXWeb3TransactionStatus status,
    required String entry_point,
    required String from_address,
    required String to_address,
  }) {
    var params = {
      'chain_id': chainId,
      'transaction_hash': txHash,
      'asset_type': assetType.value,
      'token_symbol': tokenSymbol,
      'amount': amount,
      'value_usdt': value_usdt,
      'estimated_gas_fee': estimated_gas_fee,
      'token_contract_address': tokenContractAddress,
      'transaction_type': transactionType.value,
      'nonce': nonce,
      'status': status.value,
      'entry_point': entry_point,
    };
    if (value_usdt != null) {
      params['value_usdt'] = value_usdt;
    }
    return params;
  }

  /// 转账流程开始
  /// [entry_point] 入口点
  static trackTransferStart({
    required MSXWeb3TransferEntryPoint entry_point,
  }) {
    var params = {
      MSXConstants.Web3TrackPropertyEntryPoint: entry_point.value,
    };
    MSXWeb3EventsTrackUtil.track(
      MSXConstants.WEB3_EVENT_TRANSFER_START,
      properties: params,
    );
    return params;
  }

  /// 转账确认页
  ///chain_id (链ID),
  ///asset_type (资产类型)
  static trackTransferConfirmPage({
    required String chainId,
    required MSXWeb3AssetType assetType,
  }) {
    var params = {
      MSXConstants.WEB3_CHAIN_ID: chainId,
      MSXConstants.WEB3_ASSET_TYPE: assetType.value,
    };
    MSXWeb3EventsTrackUtil.track(
      MSXConstants.WEB3_PAGE_TRANSFER_CONFIRM,
      properties: params,
    );
    return params;
  }

  ///转账交易签名请求
  static trackTransferSignRequest({
    required String chainId,
    required String txHash,
    required MSXWeb3AssetType assetType,
    required String amount,
    required String tokenSymbol,
    num? value_usdt,
    String? tokenContractAddress,
    required String from_address,
    required String to_address,
    required String estimated_gas_fee,
    num? nonce,
    required MSXWeb3TransactionType transactionType,
    MSXWeb3TransferEntryPoint? entry_point,
  }) {
    Map<String, dynamic> properties = {
      MSXConstants.WEB3_CHAIN_ID: chainId,
      MSXConstants.Web3TrackPropertyTransactionHash: txHash,
      MSXConstants.WEB3_ASSET_TYPE: assetType.value,
      MSXConstants.Web3TrackPropertyAmount: amount,
      MSXConstants.Web3TrackPropertyTokenSymbol: tokenSymbol,
      MSXConstants.Web3TrackPropertyFromAddress: from_address,
      MSXConstants.Web3TrackPropertyToAddress: to_address,
      MSXConstants.Web3TrackPropertyEstimatedGasFee: estimated_gas_fee,
      MSXConstants.Web3TrackPropertyTransactionType: transactionType.value,
    };

    if (nonce != null) {
      properties[MSXConstants.Web3TrackPropertyNonce] = nonce;
    }

    if (value_usdt != null) {
      properties[MSXConstants.Web3TrackPropertyValueUsdt] = value_usdt;
    }
    if (tokenContractAddress != null) {
      properties[MSXConstants.Web3TrackPropertyTokenContractAddress] =
          tokenContractAddress;
    }

    if (entry_point != null) {
      properties[MSXConstants.Web3TrackPropertyEntryPoint] = entry_point.value;
    }

    MSXWeb3EventsTrackUtil.track(
      MSXConstants.WEB3_EVENT_TRANSFER_SIGN_REQUEST,
      properties: properties,
    );
    return properties;
  }

  ///转账交易已广播
  ///transaction_hash,
  /// signed_tx_data (已签名的交易数据)
  static trackTransferBroadcast({
    required String transaction_hash,
    required String signed_tx_data,
  }) {
    final params = {
      MSXConstants.Web3TrackPropertyTransactionHash: transaction_hash,
      MSXConstants.Web3TrackPropertySignedTxData: signed_tx_data,
    };

    MSXWeb3EventsTrackUtil.track(
      MSXConstants.WEB3_EVENT_TRANSFER_BROADCAST,
      properties: params,
    );
    return params;
  }

  /// 交易历史
  static trackTransactionHistory() {
    MSXWeb3EventsTrackUtil.track(
      MSXConstants.WEB3_PAGE_TRANSACTION_HISTORY,
    );
  }

  /// 交易详情埋点
  ///chain_id (链ID),
  ///tx_type (交易类型: sent/received/transaction/transaction_failed/contract_interactive),
  ///token_symbol (代币符号),
  ///amount (金额),
  ///transaction_hash (交易哈希)
  static trackTransactionDetail({
    required String chainId,
    required MSXWeb3TransactionDetailTxType txType,
    required String amount,
    required String tokenSymbol,
    required String transactionHash,
  }) {
    MSXWeb3EventsTrackUtil.track(
      MSXConstants.WEB3_PAGE_TRANSACTION_HISTORY_DETAIL,
      properties: {
        MSXConstants.WEB3_CHAIN_ID: chainId,
        MSXConstants.WEB3_TX_TYPE: txType.value,
        MSXConstants.Web3TrackPropertyAmount: amount,
        MSXConstants.Web3TrackPropertyTokenSymbol: tokenSymbol,
        MSXConstants.Web3TrackPropertyTransactionHash: transactionHash,
      },
    );
  }

  ///dapp签名页面
  static trackSignPage({
    required String dappUrl,
    required String dappHost,
    String? connectType,
  }) {
    var map = <String, dynamic>{};
    if (connectType != null) {
      map[MSXConstants.WEB3_CONNECT_TYPE] = connectType;
    }

    map[MSXConstants.WEB3_DAPP_URL] = dappUrl;
    map[MSXConstants.WEB3_DAPP_DOMAIN] = dappHost;

    return map;
  }

  ///签名类型
  static trackSignProperties({
    required String signType,
    required String signMsg,
  }) {
    return {
      MSXConstants.WEB3_SIGN_TYPE: signType,
      MSXConstants.WEB3_SIGN_MESSAGE: signMsg,
    };
  }
}

class MSXVPNChecker {
  static MSXVPNChecker? _instance;
  VpnConnectionDetector? vpnDetector;
  factory MSXVPNChecker() {
    _instance ??= MSXVPNChecker._();
    return _instance!;
  }

  MSXVPNChecker._() {
    vpnDetector = VpnConnectionDetector();
  }

  static Future<bool> isVPNActive() async {
    // final connectivityResult = await Connectivity().checkConnectivity();
    // if (connectivityResult == ConnectivityResult.vpn) {
    //   return true;
    // }
    // return false;
    bool isVpnConnected = await VpnConnectionDetector.isVpnActive();
    return isVpnConnected;
  }

  // 实时监听网络状态变化
  Stream<bool> get vpnStatusStream {
    return vpnDetector!.vpnConnectionStream.map((state) {
      return state == VpnConnectionState.connected;
    });
    // return Connectivity().onConnectivityChanged.map((result) {
    //   return result == ConnectivityResult.vpn;
    // });
  }
}
