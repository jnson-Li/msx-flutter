import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

void main() {
  final previousConfig = Global.channelConfigModel;

  tearDown(() {
    Global.channelConfigModel = previousConfig;
  });

  test('funding and unified spot precede pre-ipo', () {
    Global.channelConfigModel = null;
    expect(MSXWalletTabHelper.visibleTabs, [
      MSXWalletMainTab.overview,
      MSXWalletMainTab.newFunding,
      MSXWalletMainTab.spot,
      MSXWalletMainTab.preIpo,
    ]);
  });

  test('channel accounts sit between unified futures and pre-ipo', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(
        hideFutures: false,
        hideStock: false,
        hideOnChain: false,
        hideFunds: false,
      ),
    );
    expect(MSXWalletTabHelper.visibleTabs, [
      MSXWalletMainTab.overview,
      MSXWalletMainTab.newFunding,
      MSXWalletMainTab.spot,
      MSXWalletMainTab.contract,
      MSXWalletMainTab.stock,
      MSXWalletMainTab.onChain,
      MSXWalletMainTab.preIpo,
    ]);
  });

  test('wallet types map to their new tab positions', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(
        hideFutures: false,
        hideStock: false,
        hideOnChain: false,
        hideFunds: false,
      ),
    );
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_OVERVIEW), 0);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_NEW_FUNDING), 1);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_RWA_SPOT), 2);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_RWA_CONTRACT), 3);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_SPOT), 2);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_CONTRACT), 3);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_STOCK), 4);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_ONCHAIN), 5);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_FOUNDS), 0);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_PRE_IPO), 6);
    expect(MSXWalletTabHelper.tabAt(1), MSXWalletMainTab.newFunding);
    expect(MSXWalletTabHelper.tabAt(2), MSXWalletMainTab.spot);
  });

  test('hiding futures keeps unified spot and funding tabs', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideFutures: true),
    );
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_NEW_FUNDING), 1);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_RWA_CONTRACT), 0);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_SPOT), 2);
    expect(MSXWalletTabHelper.indexOf(MSXWalletMainTab.contract), -1);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_PRE_IPO), 3);
  });
}
