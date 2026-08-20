import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/main.dart';

enum MSXWalletMainTab {
  overview,
  spot,
  contract,
  stock,
  financial,
  onChain,
  funds,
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
      default:
        return MSXWalletMainTab.overview;
    }
  }
}
