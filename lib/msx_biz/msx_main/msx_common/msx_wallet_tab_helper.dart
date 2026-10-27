import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/main.dart';

enum MSXWalletMainTab {
  overview,
  spot,
  contract,
  /// RWA 现货。不复用 spot，也不受 hideFutures 控制。
  rwaSpot,
  /// RWA 合约。不复用 contract。
  rwaContract,
  stock,
  financial,
  onChain,
  funds,
  /// 新资金账户。funds 仍表示 JuPay。
  newFunding,
  /// Pre-IPO。总览有一行，不并入头部总资产，放在资金账户之后。
  preIpo,
}

/// 资产页 Tab 顺序与渠道配置联动，避免 hideXxx 后索引错位。
class MSXWalletTabHelper {
  static List<MSXWalletMainTab> get visibleTabs {
    final config = Global.channelConfigModel?.appConfig;
    final tabs = <MSXWalletMainTab>[
      MSXWalletMainTab.overview,
      MSXWalletMainTab.spot,
    ];
    if (config?.hideFutures == false) {
      tabs.add(MSXWalletMainTab.contract);
    }
    // RWA 账户始终紧跟合约，hideFutures 只隐藏现有合约 Tab。
    tabs.add(MSXWalletMainTab.rwaSpot);
    tabs.add(MSXWalletMainTab.rwaContract);
    if (config?.hideStock == false) {
      tabs.add(MSXWalletMainTab.stock);
    }
    if (config?.hideWealthManagement == false) {
      tabs.add(MSXWalletMainTab.financial);
    }
    if (config?.hideOnChain == false) {
      tabs.add(MSXWalletMainTab.onChain);
    }
    if (config?.showFunds == true) {
      tabs.add(MSXWalletMainTab.funds);
    }
    // 新资金账户始终放在现有 Tab 之后，不占用 JuPay 的 showFunds 开关。
    tabs.add(MSXWalletMainTab.newFunding);
    // Pre-IPO 固定在资金账户后面，不受渠道隐藏开关影响。总览展示这一行，但不计入头部总资产。
    tabs.add(MSXWalletMainTab.preIpo);
    return tabs;
  }

  static int indexOf(MSXWalletMainTab tab) {
    return visibleTabs.indexOf(tab);
  }

  static MSXWalletMainTab? tabAt(int index) {
    final tabs = visibleTabs;
    if (index < 0 || index >= tabs.length) return null;
    return tabs[index];
  }

  static int walletTypeToIndex(int walletType) {
    MSXWalletMainTab? tab;
    switch (walletType) {
      case WALLET_OVERVIEW:
        tab = MSXWalletMainTab.overview;
        break;
      case WALLET_SPOT:
        tab = MSXWalletMainTab.spot;
        break;
      case WALLET_CONTRACT:
        tab = MSXWalletMainTab.contract;
        break;
      case WALLET_RWA_SPOT:
        tab = MSXWalletMainTab.rwaSpot;
        break;
      case WALLET_RWA_CONTRACT:
        tab = MSXWalletMainTab.rwaContract;
        break;
      case WALLET_STOCK:
        tab = MSXWalletMainTab.stock;
        break;
      case WALLET_FINANCIA:
        tab = MSXWalletMainTab.financial;
        break;
      case WALLET_ONCHAIN:
        tab = MSXWalletMainTab.onChain;
        break;
      case WALLET_FOUNDS:
        tab = MSXWalletMainTab.funds;
        break;
      case WALLET_NEW_FUNDING:
        tab = MSXWalletMainTab.newFunding;
        break;
      case WALLET_PRE_IPO:
        tab = MSXWalletMainTab.preIpo;
        break;
    }
    if (tab == null) return 0;
    final index = indexOf(tab);
    return index >= 0 ? index : 0;
  }

  static MSXWalletMainTab? fromFinanceEventType(String? type) {
    switch (type?.toLowerCase()) {
      case 'overview':
        return MSXWalletMainTab.overview;
      case 'spot':
      case 'margin':
        return MSXWalletMainTab.spot;
      case 'futures':
        return MSXWalletMainTab.contract;
      case 'rwa_spot':
        return MSXWalletMainTab.rwaSpot;
      case 'rwa_contract':
        return MSXWalletMainTab.rwaContract;
      case 'stock':
        return MSXWalletMainTab.stock;
      case 'financial':
        return MSXWalletMainTab.financial;
      case 'onchain':
        return MSXWalletMainTab.onChain;
      case 'funds':
      case 'fund':
      case 'jupay':
        return MSXWalletMainTab.funds;
      case 'new_funding':
        return MSXWalletMainTab.newFunding;
      case 'pre_ipo':
        return MSXWalletMainTab.preIpo;
      default:
        return MSXWalletMainTab.overview;
    }
  }
}
