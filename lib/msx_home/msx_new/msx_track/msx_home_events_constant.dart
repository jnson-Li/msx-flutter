/// 首页埋点事件常量定义
/// 基于埋点需求文档：APP首页改版

/// 首页页面浏览事件
const String eventHomePageEnter = 'page_enter';

/// 首页点击事件
const String eventHomeClick = 'clk_event';

/// 首页曝光事件
const String eventHomeShow = 'show_event';

/// 首页自定义事件
const String homeCustomize = 'home_customize';

/// 首页事件属性常量
class MSXHomeEventProperties {
  /// 页面ID
  static const String pageId = 'page_id';
  
  /// 子tab
  static const String subTab = 'sub_tab';
  
  /// 元素ID
  static const String objId = 'obj_id';
  
  /// 元素文案
  static const String objText = 'obj_text';
  
  /// Banner名称
  static const String bannerName = 'banner_name';
  
  /// 自定义列表
  static const String itemList = 'item_list';
  
  /// 顺序
  static const String order = 'order';
  
  /// 按钮名称
  static const String buttonName = 'button_name';
  
  /// 页面名称
  static const String pageName = 'home';
  
  /// 子tab值
  static const String subTabExchange = 'Exchange';
  static const String subTabWeb3 = 'Web3';
  static const String subTabPay = 'Pay';
  
  /// 进入来源
  static const String enterFrom = 'enter_from';
  
  /// 内容ID
  static const String contentId = 'content_id';
  
  /// 币种类型
  static const String coinType = 'coin_type';

  /// 拖拽位置
  static const String rank1 = 'rank1';

  /// 拖拽位置
  static const String rank2 = 'rank2';

  /// 拖拽位置
  static const String rank3 = 'rank3';

  /// 拖拽位置
  static const String rank4 = 'rank4';

  /// 拖拽位置
  static const String rank5 = 'rank5';
}

/// 首页元素ID常量
class MSXHomeElementIds {
  /// 头像
  static const String avatar = 'avatar';
  
  /// 消息
  static const String notification = 'notification';
  
  /// 客服
  static const String csSystem = 'CS_system';
  
  /// 选择模式
  static const String selectMode = 'select_mode';
  
  /// 选择模式弹窗
  static const String selectModeLayer = 'select_mode_layer';
  
  /// 顶部搜索框
  static const String topSearchInputBox = 'top_search_input_box';
  
  /// 底部tab
  static const String bottomTab = 'bottom_tab';
  
  /// 功能图标
  static const String functionIcon = 'function_icon';
  
  /// 事件横幅
  static const String eventsBanner = 'events_banner';
  
  /// 探索币种列表
  static const String exploreCoinList = 'explore_coin_list';
  
  /// 探索币种列表 - 收藏
  static const String exploreCoinListFavorite = 'explore_coin_list_Favorite';
  
  /// 探索币种列表 - 热门
  static const String exploreCoinListHot = 'explore_coin_list_Hot';
  
  /// 探索币种列表 - 新币上线
  static const String exploreCoinListNewListing = 'explore_coin_list_NewListing';
  
  /// 探索币种列表 - 涨幅榜
  static const String exploreCoinListGainer = 'explore_coin_list_Gainer';
  
  /// 探索币种列表 - 跌幅榜
  static const String exploreCoinListLosers = 'explore_coin_list_Losers';
  
  /// 探索热门币种
  static const String exploreSpotlightCoin = 'explore_spotlight_coin';
  
  /// 探索即将上线
  static const String exploreUpcoming = 'explore_upcoming';
  
  /// 探索理财
  static const String exploreSavings = 'explore_savings';
  
  /// 探索恐惧贪婪
  static const String exploreFearGreed = 'explore_fear_greed';
  
  /// 探索模块
  static const String exploreWithJuCoin = 'ExploreWithJuCoin';
  
  /// 安全模块
  static const String secureAndTrustworthy = 'SecureAndTrustworthy';
  
  /// 引导注册横栏
  static const String signUpHint = 'SignUpHint';
  
  /// 引导任务 - 限时充值
  static const String guidedTasksLimitedTimeDeposit = 'guided_tasts_LimitedTimeDeposit';
  
  /// 引导任务 - 充值
  static const String guidedTasksDeposit = 'guided_tasts_Deposit';
  
  /// 引导任务 - 交易
  static const String guidedTasksTrade = 'guided_tasts_Trade';
  
  /// 任务卡片
  static const String taskCard = 'task_card';
  
  /// 充值引导
  static const String depositGuide = 'deposit_guide';
  
  /// 资产详情
  static const String assetDetails = 'asset_details';
  
  /// 隐藏资产
  static const String hideAssetDetails = 'hide_asset_details';
  
  /// 显示资产
  static const String showAssetDetails = 'show_asset_details';
  
  /// 内容tab
  static const String contentTab = 'content_tab';
  
  /// 卡片内容
  static const String cardBody = 'card_body';
  
  /// 查看更多内容
  static const String viewMoreContent = 'view_more_content';
  
  /// 链上充值
  static const String onChainDeposit = 'on_chain_deposit';
  
  /// P2P交易
  static const String p2pTransactions = 'P2P_transactions';
  
  /// 快速购买
  static const String expressBuy = 'experess_buy';
  
  /// 引导任务注册
  static const String guidedTasksSignup = 'guided_tasts_signup';
  
  /// 热门币种
  static const String hotCoin = 'HotCoin';
  
  /// 充值方式选择弹层
  static const String depositSelectLayer = 'deposit_select_layer';
  
  /// 查看 POR
  static const String viewPOR = 'ViewPOR';
  
  /// 查看关于我们
  static const String viewAboutUs = 'ViewAboutUs';
  
  /// 现货交易
  static const String spot = 'Spot';
  
  /// 期货交易
  static const String futures = 'Futures';
  
  /// Web3
  static const String web3 = 'Web3';
  
  /// 股票
  static const String stocks = 'Stocks';
}

/// 首页按钮名称常量
class MSXHomeButtonNames {
  /// 充值
  static const String deposit = 'Deposit';
  
  /// 使用
  static const String use = 'Use';
  
  /// 交易
  static const String trade = 'Trade';
  
  /// 立即充值
  static const String depositNow = 'DepositNow';
  
  /// 添加资金
  static const String addFunds = 'AddFunds';
}

/// 首页底部tab名称
class MSXHomeBottomTabNames {
  static const String home = 'Home';
  static const String market = 'Market';
  static const String trade = 'Trade';
  static const String futures = 'Futures';
  static const String news = 'News';
  static const String wallet = 'Wallet';
  static const String assets = 'MCMAssets';
}

/// 首页探索模块名称
class MSXHomeExploreModuleNames {
  static const String spot = 'Spot';
  static const String futures = 'Futures';
  static const String web3 = 'Web3';
  static const String stocks = 'Stocks';
}

/// 首页安全模块名称
class MSXHomeSecurityModuleNames {
  static const String viewPOR = 'ViewPOR';
  static const String viewAboutUs = 'ViewAboutUs';
}
