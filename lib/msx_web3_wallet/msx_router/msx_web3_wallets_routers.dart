// web3_wallets_routers.dart
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_swap/msx_swap_chose_crypto_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_crypto_manager_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_custom_crypto_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_dapp_search_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_deal_detail_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_new_account_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_new_wallet_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_qr_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_recever_crypto_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_security_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_send_crypto_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_setting_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_show_private_key_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_swap_detail_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_swap_history_page.dart';
import 'package:msx/msx_web3_wallet/webview/dapp_webview_page.dart';
import 'package:go_router/go_router.dart';
import 'package:reown_walletkit/reown_walletkit.dart';

import 'package:msx/msx_biz/msx_web3_assets/msx_web3_module/msx_select_create_wallet_type_dialog.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_reset_password_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_add_or_edit_address_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_address_book_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_all_account_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_connected_dapp_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_deal_coin_detail_page2.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_deal_record_page2.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_edit_wallet_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_my_wallet_address_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallet_connect_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_backups_private_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_home_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_import_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_verify_mnemonic_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_view_mnemonic_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_setup_password_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_entry_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallet_container_page.dart';
import 'package:msx/msx_web3_wallet/msx_page/msx_web3_wallets_create_mnemonic_page.dart';

class MSXWeb3WalletsRouters {
  //路由
  static const String web3WalletContainer = "/web3WalletContainer"; //web3 容器页面
  static const String web3WalletEntry = "/web3WalletEntry"; //一如助记词或者私钥页面
  static const String web3WalletSetPsw =
      "/web3WalletEntry/set_password"; //web3 钱包设置密码页面
  static const String web3WalletHome = "/web3WalletEntry/home"; //web3钱包首页
  static const String web3WalletCreateMnemonic =
      "/web3WalletEntry/create_mnemonic"; //创建助记词
  static const String web3WalletViewMnemonic =
      "/web3WalletEntry/view_mnemonic"; //查看助记词
  static const String web3WalletVerifyMnemonic =
      "/web3WalletEntry/verify_mnemonic"; //验证助记词
  static const String web3WalletImport = "/web3WalletEntry/import"; //导入钱包

  static const String web3WalletBackupsPrivate =
      "/web3WalletEntry/backups_private"; //私钥备份页面

  static const String web3WalletResetPsw =
      "/web3WalletEntry/reset_password"; //重置密码

  static const String web3WalletWebView = "/web3WalletEntry/web_view"; //webView

  static const String web3WalletDAppSearch =
      "/web3WalletEntry/dAppSearch"; //dApp search

  ///接收代币
  static const WEB3_RECEVER_CRYPTO = '/web3/recever-crypto';

  ///发送代币
  static const WEB3_SEND_CRYPTO = '/web3/send-crypto';

  ///添加代币
  static const WEB3_ADD_CRYPTO = '/web3/add-crypto';

  ///自定义代币
  static const WEB3_CUSTOM_CRYPTO = '/web3/custom-crypto';

  ///选择代币
  static const WEB3_MANAGE_CRYPTO = '/web3/manage-crypto';

  ///添加钱包
  static const WEB3_NEW_WALLET = '/web3/new-wallet';

  ///添加账户
  static const WEB3_NEW_ACCOUNT = '/web3/new-account';

  ///所有账户页面
  static const WEB3_ALL_ACCOUNT = "/web3/all-account";

  ///钱包编辑页面
  static const WEB3_WALLET_EDIT = "/web3/wallet-edit";

  static const WEB3_SHOW_PRIVATE_KEY = '/web3/show-private-key';

  ///我的钱包地址
  static const WEB3_MY_WALLET_ADDRESS = "/web3/my-wallet-address";

  ///walletConnect
  static const String WEB3_WALLET_CONNECT = "/web3/wallet-connect";

  ///设置页
  static const WEB3_SETTINGS = "/web3/settings";

  ///Swap 交易记录
  static const WEB3_SWAP_DEAL_RECORD = "/web3/swap-deal-record";

  ///Swap 交易详情
  static const WEB3_SWAP_DETAIL = "/web3/swap-detail";

  //安全验证
  static const WEB3_SECURITY = "/web3/security";

  ///交易记录
  static const WEB3_DEAL_RECORD = '/web3/deal-record';

  ///交易详情
  static const WEB3_DEAL_DETAIL = '/web3/deal-detail';

  ///单个币的交易记录
  static const WEB3_COIN_DEAL_RECORD = "/web3/coin-deal/record";

  ///web3的二维码扫描
  static const WEB3_QR_PAGE = '/web3/qr';

  ///地址簿
  static const WEB3_ADDRESS_BOOK = "/web3/address-book";

  ///添加/编辑地址
  static const WEB3_ADD_OR_EDIT_ADDRESS = "/web3/add-or-edit-address";
  ///WEB3 连接的 DAPP
  static const WEB3_CONNECTED_DAPP_PAGE = '/web3/connected-dapp';

  //页面跳转参数键值对
  static const String MNEMONIC_BEAN = "MNEMONIC_BEAN"; //

  static const String PSW_KEY = "PSW_KEY"; //密码

  static const String IS_IMPORT_WALLET = "IS_IMPORT_WALLET"; //是否是导入钱包

  static const String CREATE_WALLET_ERROR = "CREATE_WALLET_ERROR"; //创建钱包失败

  static const String IS_TO_BACKUPS = "IS_TO_BACKUPS"; //是否来自与备份

  static const String IS_VAULT = "IS_VAULT"; //是否来自保险库

  static const String CREATE_OR_IMPORT = "CREATE_OR_IMPORT"; //创建OR导入

  static const String CHAIN_LINE_INFO = "CHAIN_LINE_INFO"; //链的信息

  static const String CHAIN_LINE_INFO_LIST = "CHAIN_LINE_INFO_LIST"; //链的集合信息

  static const String TOKEN_INFO = "TOKEN_INFO"; //token的信息

  static const String WALLET_ADDRESS = "WALLET_ADDRESS"; //收款地址
  static const String TOKEN_PRICE = "TOKEN_PRICE"; //token的价格

  static const String ENTRY_POINT = "ENTRY_POINT"; //转账入口点

  static const String ALL_TOKEN_LIST = "ALL_TOKEN_LIST"; // 所有代币

  static const String D_APP_INFO = "D_APP_INFO"; //dApp的信息

  static const String DAPP_CONNECT_TYPE = "DAPP_CONNECT_TYPE"; //打开dapp的方式

  static const String TOTAL_ASSET = "TOTAL_ASSET"; //总资产

  static const String EACH_WALLET_ASSET = "EACH_WALLET_ASSET"; //所有钱包的资产集合

  static const String ASSET_UNI = "ASSET_UNI"; //资产单位

  static const String WALLET_INFO = "WALLET_INFO"; //钱包的信息

  static const String ONLY_VIEW_MNEMONIC =
      "ONLY_VIEW_MNEMONIC"; //跳到查看助记词页面，只是查看助记词

  static const String ONLY_VIEW_MNEMONIC_DETAIL =
      "ONLY_VIEW_MNEMONIC_DETAIL"; //具体助记词信息

  static const String SWAP_SELECT_DEAL_DATA =
      "SWAP_SELECT_DEAL_DATA"; // SWAP交易记录跳转到交易详情页需要传的参数

  static const String SELECT_TOKEN_MODEL = "SELECT_TOKEN_MODEL"; //选的token

  static const String SELECT_DEAL_DATA = "SELECT_DEAL_DATA"; //跳转到交易详情页需要传的参数

  static const String SELECT_TAB_INDEX = "SELECT_TAB_INDEX"; //进入dapp搜索页面选中的tab

  static const String SWAP_CHOSE_CRYPTO = "/web3/swap_chose_crypto"; //swap选择代币
  static const String EDIT_ADDRESS_BOOK_KEY = "EDIT_ADDRESS_BOOK_KEY";

  static const String IS_FROM_SEND = "IS_FROM_SEND"; //是否在发送页

  static const String SESSION_AUTH_DATA = "SESSION_AUTH_DATA";

  static const String CONNECTION_META_DATA = "CONNECTION_META_DATA";

  static const String IS_SESSION_AUTH = "IS_SESSION_AUTH";

  static final List<RouteBase> routersList = [
    GoRoute(
        path: web3WalletEntry,
        builder: (context, state) {
          return MSXWeb3WalletsEntryPage();
        }),
    GoRoute(
        path: web3WalletSetPsw,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;

          return MSXSetupPasswordPage(
            isImport: args[IS_IMPORT_WALLET],
            isVault: args[IS_VAULT] ?? false,
          );
        }),
    GoRoute(
        path: web3WalletHome,
        builder: (context, state) {
          return MSXWeb3WalletsHomePage();
        }),
    GoRoute(
        path: web3WalletCreateMnemonic,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3WalletsCreateMnemonicPage(
              isVault: args[IS_VAULT] ?? false,
              psw: args[PSW_KEY], createWalletError: args[CREATE_WALLET_ERROR]);
        }),
    GoRoute(
        path: web3WalletViewMnemonic,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3WalletsViewMnemonicPage(
            psw: args[PSW_KEY],
            isToBackUp: args[IS_TO_BACKUPS] ?? false,
            isVault: args[IS_VAULT] ?? false,
            onlyView: args[ONLY_VIEW_MNEMONIC] ?? false,
            mnemonicDetail: args[ONLY_VIEW_MNEMONIC_DETAIL] ?? "",
          );
        }),
    GoRoute(
        path: web3WalletVerifyMnemonic,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3WalletsVerifyMnemonicPage(
            mnemonicList: args[MNEMONIC_BEAN],
            isVault: args[IS_VAULT] ?? false,
          );
        }),
    GoRoute(
        path: WEB3_RECEVER_CRYPTO,
        builder: (context, state) {
          if (state.extra != null) {
            final args = state.extra as Map<String, dynamic>;
            return MSXReceverCrypto(tokenEntity: args[TOKEN_INFO]);
          }
          return MSXReceverCrypto();
        }),
    GoRoute(
        path: WEB3_SEND_CRYPTO,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXSendCrypto(
            tokenAddress: args[TOKEN_INFO],
            entryPointString: args[ENTRY_POINT],
            tokenPrice: args[TOKEN_PRICE],
            walletAddress: args[WALLET_ADDRESS]
          );
        }),
    GoRoute(
        path: WEB3_CUSTOM_CRYPTO,
        builder: (context, state) {
          return MSXCustomCrypto();
        }),
    GoRoute(
        path: WEB3_MANAGE_CRYPTO,
        builder: (context, state) {
          return const MSXWeb3CryptoManagerPage();
        }),
    GoRoute(
        path: web3WalletImport,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3WalletsImportPage(
              psw: args[PSW_KEY],
              isVault: args[IS_VAULT],
              createWalletError: args[CREATE_WALLET_ERROR],
              isToBackUp: args[IS_TO_BACKUPS] ?? false);
        }),
    GoRoute(
        path: web3WalletBackupsPrivate,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3WalletsBackupsPrivatePage(
            psw: args[PSW_KEY],
          );
        }),
    GoRoute(
        path: web3WalletContainer,
        builder: (context, state) {
          return const MSXWeb3WalletContainerPage();
        }),
    GoRoute(
        path: web3WalletResetPsw,
        builder: (context, state) {
          return const MSXResetPasswordPage();
        }),
    GoRoute(
        path: web3WalletWebView,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          final String openType =
              args[DAPP_CONNECT_TYPE] ?? MSXOpenDappType.manual_input.value;
          return Web3DAppWebViewPage(
            initRequest: MSXInitRequest(args[D_APP_INFO]),
            connectType: openType,
          );
        }),
    GoRoute(
        path: web3WalletDAppSearch,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>?;
          return MSXWeb3DappSearchPage(tabIndex: args?[SELECT_TAB_INDEX] ?? -1);
        }),
    GoRoute(
        path: WEB3_NEW_WALLET,
        builder: (context, state) {
          final isWeb3 = state.extra as bool?;
          return MSXWeb3NewWalletPage(isWeb3Push:isWeb3);
        }),
    GoRoute(
        path: WEB3_NEW_ACCOUNT,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3NewAccountPage(pwd: args[PSW_KEY]);
        }),
    GoRoute(
        path: WEB3_ALL_ACCOUNT,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3AllAccountPage(
            totalAsset: args[TOTAL_ASSET] ?? "0",
            uni: args[ASSET_UNI] ?? "",
            walletAssetMap: args[EACH_WALLET_ASSET] ?? {},
          );
        }),
    GoRoute(
        path: WEB3_WALLET_EDIT,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3EditWalletPage(walletEntity: args[WALLET_INFO]);
        }),
    GoRoute(
        path: WEB3_SHOW_PRIVATE_KEY,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3ShowPrivateKeyPage(
              psw: args[PSW_KEY], walletData: args[WALLET_INFO]);
        }),
    GoRoute(
        path: WEB3_MY_WALLET_ADDRESS,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3MyWalletAddressPage(walletData: args[WALLET_INFO]);
        }),
    GoRoute(
        path: WEB3_SETTINGS,
        builder: (context, state) {
          return MSXWeb3SettingPage();
        }),
    GoRoute(
        path: WEB3_SWAP_DEAL_RECORD,
        builder: (context, state) {
          return MSXWeb3SwapHistoryPage();
        }),
    GoRoute(
        path: WEB3_SWAP_DETAIL,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          final data = args[SWAP_SELECT_DEAL_DATA];
          return MSXWeb3SwapDetailPage(data: data);
        }),
    GoRoute(
        path: WEB3_SECURITY,
        builder: (context, state) {
          return MSXWeb3SecurityPage();
        }),
    GoRoute(
        path: WEB3_DEAL_RECORD,
        builder: (context, state) {
          return MSXWeb3DealRecordPage2();
        }),
    GoRoute(
        path: WEB3_DEAL_DETAIL,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3DealDetailPage(
            data: args[SELECT_DEAL_DATA],
            chainInfo: args[CHAIN_LINE_INFO],
          );
        }),
    GoRoute(
        path: WEB3_COIN_DEAL_RECORD,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3DealCoinDetailPage2(
            model: args[SELECT_TOKEN_MODEL],
          );
        }),
    GoRoute(
        path: SWAP_CHOSE_CRYPTO,
        builder: (context, state) {
          final args = state.extra as MSXSwapChoseCryptoParam;
          return MSXSwapChoseCryptoPage(param: args);
        }),
    GoRoute(
        path: WEB3_WALLET_CONNECT,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>? ?? {};
          final sessionAuthData =
              args[SESSION_AUTH_DATA] as SessionAuthRequest?;
          final pairingData =
              args[CONNECTION_META_DATA] as SessionProposalEvent?;
          final isSessionAuth = args[IS_SESSION_AUTH] as bool? ?? false;
          return MSXWeb3WalletConnectPage(
            sessionAuthData: sessionAuthData,
            pairingData: pairingData,
            isSessionAuth: isSessionAuth,
          );
        }),
    GoRoute(
        path: WEB3_QR_PAGE,
        builder: (context, state) {
          return const MSXWeb3QrPage();
        }),
    GoRoute(
        path: WEB3_ADDRESS_BOOK,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3AddressBookPage(
            isFromSend: args[IS_FROM_SEND],
          );
        }),
    GoRoute(
        path: WEB3_ADD_OR_EDIT_ADDRESS,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>;
          return MSXWeb3AddOrEditAddressBookPage(
              addressModel: args[EDIT_ADDRESS_BOOK_KEY]);
        }),
    GoRoute(
        path: WEB3_CONNECTED_DAPP_PAGE,
        builder: (context, state) {
          return MSXWeb3ConnectedDappPage();
        }),
  ];
}
