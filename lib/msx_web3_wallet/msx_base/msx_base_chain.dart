import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';

/// 支持的链信息
final gChainList = [gMSXChainInfo, gEthChainInfo, gBnbChainInfo, gSolanaChainInfo, gTronChainInfo];
final gChainListDebug = [gMSXTestNetChainInfo, gEthChainInfo, gBnbChainInfo, gSolanaChainInfo, gTronChainInfo];

final gEthChainInfo = ChainInfo(
  name: "Ethereum",
  symbol: "ETH",
  chain: "ETH",
  decimal: 18,
  chainId: 1,
  coinTypeForBip32: 60,
  chainType: MSXChainType.evm,
  useEip1559: false,
  switchOn: true,
  tokenProtocol: "Ethereum",
  icon: MsximageAsset.assetPngMsxWeb3IcEth,
  browser: "https://etherscan.io/tx/",
  minimumGasPrice: BigInt.zero,
  rpcList: [
    "https://eth.drpc.org",
  ],
  swapOn: true
);

final gBnbChainInfo = ChainInfo(
  name: "BNB Smart Chain",
  symbol: "BNB",
  chain: "BSC",
  decimal: 18,
  chainId: 56,
  coinTypeForBip32: 60,
  chainType: MSXChainType.evm,
  useEip1559: false,
  switchOn: true,
  tokenProtocol: "BSC",
  icon: MsximageAsset.assetPngMsxWeb3IcBnb,
  browser: "https://bscscan.com/tx/",
  minimumGasPrice: BigInt.from(100000000),
  rpcList: [
    "https://bsc.drpc.org",
  ],
  swapOn: true
);

final gBnbTestNetChainInfo = ChainInfo(
  name: "BNB Smart Chain Testnet",
  symbol: "tBNB",
  chain: "BSCTEST",
  decimal: 18,
  chainId: 97,
  coinTypeForBip32: 60,
  chainType: MSXChainType.evm,
  useEip1559: false,
  switchOn: true,
  tokenProtocol: "BSCTEST",
  icon: MsximageAsset.assetPngMsxWeb3IcBnb,
  browser: "https://testnet.bscscan.com/tx/",
  minimumGasPrice: BigInt.from(100000000),
  rpcList: [
    "https://data-seed-prebsc-1-s3.bnbchain.org:8545/",
    "https://data-seed-prebsc-1-s2.bnbchain.org:8545/",
    "https://data-seed-prebsc-1-s1.bnbchain.org:8545/",
  ],
  swapOn: true
);

final gMSXChainInfo = ChainInfo(
  name: "JuChain Mainnet",
  symbol: "JU",
  chain: "JU",
  decimal: 18,
  chainId: 210000,
  coinTypeForBip32: 60,
  chainType: MSXChainType.evm,
  useEip1559: false,
  switchOn: true,
  tokenProtocol: "JU",
  icon: MsximageAsset.assetPngMsxWeb3IcJu,
  browser: "https://juscan.io/tx/",
  minimumGasPrice: BigInt.from(1000000000),
  rpcList: [
    "https://rpc.juchain.org",
  ],
  swapOn: false
);

final gMSXTestNetChainInfo = ChainInfo(
  name: "JuChain Testnet",
  symbol: "JU",
  chain: "JUTEST",
  decimal: 18,
  chainId: 202599,
  coinTypeForBip32: 60,
  chainType: MSXChainType.evm,
  useEip1559: false,
  switchOn: true,
  tokenProtocol: "JUTEST",
  icon: MsximageAsset.assetPngMsxWeb3IcJu,
  browser: "https://testnet.juscan.io/tx/",
  minimumGasPrice: BigInt.from(1000000000),
  rpcList: [
    "https://testnet-rpc.juchain.org",
  ],
  swapOn: false
);

final gSolanaChainInfo = ChainInfo(
  name: "Solana",
  symbol: "SOL",
  chain: "SOLANA",
  decimal: 9,
  chainId: 501,
  coinTypeForBip32: 501,
  chainType: MSXChainType.sol,
  useEip1559: false,
  switchOn: true,
  tokenProtocol: "Solana",
  icon: MsximageAsset.assetPngMsxWeb3IcSolana,
  browser: "https://explorer.solana.com/tx/",
  minimumGasPrice: BigInt.from(1000000000),
  rpcList: [
    "https://api.mainnet-beta.solana.com",
  ],
  swapOn: false
);

final gTronChainInfo = ChainInfo(
  name: "Tron",
  symbol: "TRX",
  chain: "TRON",
  decimal: 6,
  chainId: 195,
  coinTypeForBip32: 195,
  chainType: MSXChainType.tron,
  useEip1559: false,
  switchOn: true,
  tokenProtocol: "Tron",
  icon: MsximageAsset.assetPngMsxWeb3IcTron,
  browser: "https://tronscan.io/#/transaction/",
  minimumGasPrice: BigInt.from(1000000000),
  rpcList: [
    "https://api.trongrid.io"
  ],
  swapOn: false
);
