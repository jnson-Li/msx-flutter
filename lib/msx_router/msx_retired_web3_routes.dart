import 'package:go_router/go_router.dart';

/// 已退役钱包路由，仅兼容旧链接；不再加载钱包页面或启动钱包服务。
class MSXWeb3WalletsRouters {
  //路由
  static const String web3WalletContainer = "/web3WalletContainer"; //web3 容器页面
  static const String web3WalletEntry = "/web3WalletEntry"; // 通过助记词或私钥进入钱包的旧入口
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

  /// 查看钱包私钥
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

  static const retiredPaths = [
    web3WalletContainer,
    web3WalletEntry,
    web3WalletSetPsw,
    web3WalletHome,
    web3WalletCreateMnemonic,
    web3WalletViewMnemonic,
    web3WalletVerifyMnemonic,
    web3WalletImport,
    web3WalletBackupsPrivate,
    web3WalletResetPsw,
    web3WalletWebView,
    web3WalletDAppSearch,
    WEB3_RECEVER_CRYPTO,
    WEB3_SEND_CRYPTO,
    WEB3_ADD_CRYPTO,
    WEB3_CUSTOM_CRYPTO,
    WEB3_MANAGE_CRYPTO,
    WEB3_NEW_WALLET,
    WEB3_NEW_ACCOUNT,
    WEB3_ALL_ACCOUNT,
    WEB3_WALLET_EDIT,
    WEB3_SHOW_PRIVATE_KEY,
    WEB3_MY_WALLET_ADDRESS,
    WEB3_WALLET_CONNECT,
    WEB3_SETTINGS,
    WEB3_SWAP_DEAL_RECORD,
    WEB3_SWAP_DETAIL,
    WEB3_SECURITY,
    WEB3_DEAL_RECORD,
    WEB3_DEAL_DETAIL,
    WEB3_COIN_DEAL_RECORD,
    WEB3_QR_PAGE,
    WEB3_ADDRESS_BOOK,
    WEB3_ADD_OR_EDIT_ADDRESS,
    WEB3_CONNECTED_DAPP_PAGE,
    SWAP_CHOSE_CRYPTO,
  ];

  static final List<RouteBase> routersList = [
    for (final path in retiredPaths)
      GoRoute(path: path, redirect: (_, __) => '/'),
  ];
}
