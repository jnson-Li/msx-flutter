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

  test('funding and rwa accounts come before crypto accounts', () {
    Global.channelConfigModel = null;
    expect(MSXWalletTabHelper.visibleTabs, [
      MSXWalletMainTab.overview,
      MSXWalletMainTab.newFunding,
      MSXWalletMainTab.rwaSpot,
      MSXWalletMainTab.rwaContract,
      MSXWalletMainTab.spot,
      MSXWalletMainTab.preIpo,
    ]);
  });

  test('channel accounts sit between crypto futures and pre-ipo', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(
        hideFutures: false,
        hideStock: false,
        hideWealthManagement: false,
        hideOnChain: false,
        hideFunds: false,
      ),
    );
    expect(MSXWalletTabHelper.visibleTabs, [
      MSXWalletMainTab.overview,
      MSXWalletMainTab.newFunding,
      MSXWalletMainTab.rwaSpot,
      MSXWalletMainTab.rwaContract,
      MSXWalletMainTab.spot,
      MSXWalletMainTab.contract,
      MSXWalletMainTab.stock,
      MSXWalletMainTab.financial,
      MSXWalletMainTab.onChain,
      MSXWalletMainTab.funds,
      MSXWalletMainTab.preIpo,
    ]);
  });

  test('wallet types map to their new tab positions', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(
        hideFutures: false,
        hideStock: false,
        hideWealthManagement: false,
        hideOnChain: false,
        hideFunds: false,
      ),
    );
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_OVERVIEW), 0);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_NEW_FUNDING), 1);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_RWA_SPOT), 2);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_RWA_CONTRACT), 3);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_SPOT), 4);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_CONTRACT), 5);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_STOCK), 6);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_FINANCIA), 7);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_ONCHAIN), 8);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_FOUNDS), 9);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_PRE_IPO), 10);
    expect(MSXWalletTabHelper.tabAt(1), MSXWalletMainTab.newFunding);
    expect(MSXWalletTabHelper.tabAt(4), MSXWalletMainTab.spot);
  });

  test('hiding crypto futures does not shift funding or rwa tabs', () {
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideFutures: true),
    );
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_NEW_FUNDING), 1);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_RWA_CONTRACT), 3);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_SPOT), 4);
    expect(MSXWalletTabHelper.indexOf(MSXWalletMainTab.contract), -1);
    expect(MSXWalletTabHelper.walletTypeToIndex(WALLET_PRE_IPO), 5);
  });
}
