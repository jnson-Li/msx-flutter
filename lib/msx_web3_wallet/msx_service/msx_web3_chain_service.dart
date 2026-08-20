import 'package:dartx/dartx.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_evm/msx_onchain_evm.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_solana/msx_onchain_solana.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_tron/msx_onchain_tron.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_home_page.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:get/get.dart';

class MSXChainService {
  MSXChainService._() {
    loadChains();
  }

  static MSXChainService ins = MSXChainService._();

  factory MSXChainService() => ins;

  /// 所有链的配置
  List<ChainInfo> allChainInfo = [];

  RxList<ChainInfo> chainInfoList = RxList();

  RxList<ChainInfo> unAddChainInfoList = RxList();

  bool isSupportChain({
    String? chain,
    int? chainId,
  }) {
    if (chain != null) {
      if (findChainInfo(chain: chain) != null) {
        return true;
      } else {
        return false;
      }
    }

    if (chainId != null) {
      if (findChainInfoById(chainId: chainId) != null) {
        return true;
      } else {
        return false;
      }
    }
    return false;
  }

  /// 根据chain查找ChainInfo
  ChainInfo? findChainInfo({required String? chain}) {
    try {
      var element =
          allChainInfo.firstWhere((element) => element.chain == chain);
      return element;
    } catch (e) {
      return null;
    }
  }

  /// 根据chain查找ChainInfo
  ChainInfo? findChainInfoById({required int chainId}) {
    try {
      var element =
          allChainInfo.firstWhere((element) => element.chainId == chainId);
      return element;
    } catch (e) {
      return null;
    }
  }

  List<String> supportChains() {
    return allChainInfo.map((e) {
      return e.chain;
    }).toList();
  }

  loadChains() async {
    List<ChainInfo> configList = gChainListDebug;
    if (isPrdEnv) {
      configList = gChainList;
    }
    allChainInfo = configList.where((element) => element.switchOn).toList();
    allChainInfo.clear();
    for (var element in allChainInfo) {
      if (element.isEvm) {
        allChainInfo.add(element);
      } else {
        allChainInfo.add(element);
      }
    }
    chainInfoList.value = allChainInfo;
  }

  updateChainsByChainData(List<ChainModel> dataList) {
    List<ChainInfo> tmpAllChainInfo = [];
    List<ChainInfo> configList = gChainListDebug;
    if (isPrdEnv) {
      configList = gChainList;
    }
    if (configList.isNotEmpty) {
      for (int i = 0; i < dataList.length; i++) {
        ChainModel e = dataList[i];
        ChainInfo? info = configList.firstWhereOr((it) => e.chainId.toInt() == it.chainId);
        if (info != null) {
          ChainInfo tmpInfo = info.copyWith(name: e.name, rpcList: [e.nodeUrl]);
          tmpAllChainInfo.add(tmpInfo);
          if (e.nodeUrl.isNotEmpty) {
            if (tmpInfo.isEvm) {
              MSXOnChainEvm().setEvmConfig(tmpInfo.chain, e.nodeUrl);
            } else if (tmpInfo.isSol) {
              MSXOnChainSolana().setSolConfig(e.nodeUrl);
            } else if (tmpInfo.isTron) {
              MSXOnChainTron().setTronConfig(e.nodeUrl);
            }
          }
        }
      }
      allChainInfo = tmpAllChainInfo;
    }
    MSXWeb3AccountService.ins.addressBinding();
    chainInfoList.value = allChainInfo;
  }

  ///根据chainId 打开区块浏览器
  void openChainBrowserById(
      {required String txId,
        required int chainId,
        required BuildContext context,
        hideDappBarIcon = false}) {
    ChainInfo? chainInfo = findChainInfoById(chainId: chainId);

    chainInfo?.apply((it) {
      var chainInfo = findChainInfoById(chainId: chainId);
      if (chainInfo == null) {
        return;
      }

      var url = '${it.browser}$txId';
      final dapp = Get.find<DappController>();
      dapp.currentProcessHideAppBarChainIcon.value = hideDappBarIcon;
      dapp.openUrl(context, url, chain: chainInfo.chain);
    });
  }

  ///打开区块浏览器
  void openChainBrowser(
      {required String txId,
      required String chain,
      required BuildContext context}) {
    ChainInfo? chainInfo = findChainInfo(chain: chain);
    chainInfo?.apply((it) {
      var chainInfo = findChainInfo(chain: chain);
      if (chainInfo == null) {
        return;
      }
      var url = '${it.browser}$txId';
      final dapp = Get.find<DappController>();
      dapp.openUrl(context, url, chain: chainInfo.chain);
    });
  }

  ///根据合约地址跳转
  void openChainBrowserWithContract(
      {required String contractAddress,
      required String chain,
      required BuildContext context}) {
    ChainInfo? chainInfo = findChainInfo(chain: chain);
    chainInfo?.apply((it) {
      var chainInfo = findChainInfo(chain: chain);
      if (chainInfo == null) {
        return;
      }

      var url = '${it.browser.replaceFirst("tx", "address")}$contractAddress';
      final dapp = Get.find<DappController>();
      dapp.openUrl(context, url, chain: chainInfo.chain);
    });
  }
}
