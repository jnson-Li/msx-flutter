import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_utils.dart';
import 'package:json_annotation/json_annotation.dart';
part 'msx_chain_info.g.dart';

//flutter packages pub run build_runner build --delete-conflicting-outputs
enum MSXChainType { evm ,sol, tron }

@JsonSerializable()
class ChainInfo {
  /// chain name
  final String name;

  /// main token symbol
  final String symbol;

  /// main token decimal
  final int decimal;

  /// chain simple spell
  final String chain;

  /// evm chain id
  final int chainId;

  /// [coinTypeForBip32] https://github.com/satoshilabs/slips/blob/master/slip-0044.md
  /// evm 系列统一用eth的值'60'，业内的遗留问题
  final int coinTypeForBip32; // bip32 coin type

  final MSXChainType chainType;

  bool _useEip1559 = false;

  bool get useEip1559 => _useEip1559;

  set useEip1559(support1559) => _useEip1559 = support1559;

  /// 默认配置该链是否是开着的
  final bool switchOn;
  final String tokenProtocol;
  final String browser;
  String icon;
  List<String> rpcList;

  final BigInt minimumGasPrice;
  final String? listChainId;//这个存储全部的chainId

  //是否支持swap
  @JsonKey(defaultValue: false)
  bool swapOn;

  ChainInfo({
    required this.name,
    required this.symbol,
    required this.chain,
    required this.decimal,
    required this.chainId,
    required this.coinTypeForBip32,
    required this.chainType,
    required bool useEip1559,
    required this.switchOn,
    required this.tokenProtocol,
    required this.browser,
    required this.icon,
    required this.rpcList,
    required this.minimumGasPrice,
    required this.swapOn,
    this.listChainId,
  }) {
    this.useEip1559 = useEip1559;
  }

  factory ChainInfo.fromJson(Map<String, dynamic> json) => _$ChainInfoFromJson(json);

  Map<String, dynamic> toJson() => _$ChainInfoToJson(this);

  @JsonKey(includeFromJson: false, includeToJson: false)
  bool get isL2Chain => chain == gMSXChainInfo.chain;
}

extension ChaininfoExt on ChainInfo {
  bool get isEvm => chainType == MSXChainType.evm;
  bool get isSol => chainType == MSXChainType.sol;
  bool get isTron => chainType == MSXChainType.tron;
  bool get isMSXChain => (chain == gMSXTestNetChainInfo.chain || chain == gMSXChainInfo.chain);
  bool isValidAddress(String input) {
    if (isEvm) {
      return isValidEthereumAddress(input);
    } else {
      return false;
    }
  }

  ChainInfo copyWith({String? name, String? icon, List<String>? rpcList}) => ChainInfo(
        name: name ?? this.name,
        symbol: symbol,
        chain: chain,
        decimal: decimal,
        chainId: chainId,
        coinTypeForBip32: coinTypeForBip32,
        chainType: chainType,
        useEip1559: useEip1559,
        switchOn: switchOn,
        tokenProtocol: tokenProtocol,
        browser: browser,
        icon: icon ?? this.icon,
        rpcList: rpcList ?? this.rpcList,
        minimumGasPrice: minimumGasPrice,
        swapOn: swapOn
      );
}
