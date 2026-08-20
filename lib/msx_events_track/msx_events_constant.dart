/// 通用埋点事件常量定义
enum MSXCommonEvent {
  pageEnter(name: 'page_enter'), //页面浏览
  pageLoad(name: 'page_load'), //页面加载
  stayPage(name: 'stay_page'), //页面停留
  clkEvent(name: 'clk_event'), //元素点击
  pageId(name: 'page_id'), //页面ID
  show(name: 'show_event'), //曝光
  objId(name: 'obj_id'), //元素名称
  objText(name: 'obj_text'), //元素文案
  buttonName(name: 'button_name'), //按钮名称
  popupName(name: 'popup_name'), //弹窗名称
  subTab(name: 'sub_tab'); //子选项卡

  const MSXCommonEvent({required this.name});
  final String name;
}

///登录注册 start
enum MSXLoginRegisterEvent {
  registerPageView(name: 'RegisterPageView'), //注册页面浏览
  registerSubmit(name: 'RegisterSubmit'), //注册提交
  loginPageView(name: 'LoginPageView'); //登陆页面浏览

  const MSXLoginRegisterEvent({required this.name});
  final String name;
}

///登录注册 end
///
///实名认证 start
enum MSXKYCEvent {
  kycPageView(name: 'KycPageView'), //个人认证页浏览
  kycNationality(name: 'KycNationality'), //选择认证国家或地区
  kycStartClick(name: 'KycStartClick'), //开始认证点击
  kycSubmit(name: 'KycSubmit'); //实名认证提交

  const MSXKYCEvent({required this.name});
  final String name;
}

/// Launchpad
enum MSXLaunchpadEvent {
  launchpadPageView(name: 'LaunchpadPageView'), //Launchpad页浏览
  launchpadProjectExposure(name: 'LaunchpadProjectExposure'), //Launchpad项目曝光
  launchpadProjectPageView(name: 'LaunchpadProjectPageView'), //Launchpad项目详情页浏览
  launchpadProjectCollectClick(name: 'LaunchpadProjectCollectClick'); //Launchpad项目认购点击

  const MSXLaunchpadEvent({required this.name});
  final String name;
}

///搜索模块
enum MSXSearchEvent {
  searchClick(name: 'SearchClick'), //搜索按钮点击
  searchResult(name: 'SearchResult'), //交易搜索有结果
  noSearchResult(name: 'NoSearchResult'), //交易搜索无结果
  transactionPairsClick(name: 'TransactionPairsClick'); //交易对点击

  const MSXSearchEvent({required this.name});
  final String name;
}

///充值入金场景（数字货币转入、法币充值）	start

const String eventDepositPageView = 'DepositPageView'; //数字货币充值页面浏览
const String eventFastDepositPageView = 'FastDepositPageView'; //快捷买币页面浏览
const String eventC2CPageView = 'C2CPageView'; //C2C交易页面浏览
const String eventDepositChainSelectionClick = 'DepositChainSelectionClick'; //数字货币充值链选择点击
const String eventCtoCDepositSubmitClick = 'CtoCDepositSubmitClick'; //C2C买币提交点击
const String eventFastDepositSubmitClick = 'FastDepositSubmitClick'; //快捷买币提交点击

///充值入金场景（数字货币转入、法币充值）	end

///提现出金场景 start
const String eventWithdrawPageView = 'WithdrawPageView'; //数字货币提现页面浏览
const String eventWithdrawOrderSumbitClick = 'WithdrawOrderSumbitClick'; //数字货币提现订单提交点击
const String eventCtoCWithdrawSubmitClick = 'CtoCWithdrawSubmitClick'; //C2C卖币提交点击
const String eventFastWithdrawSubmitClick = 'FastWithdrawSubmitClick'; //快捷卖币提交点击

///提现出金场景 end

///币币交易｜包含现货、杠杆 start

const String eventCoinTradeDetaiPageView = 'CoinTradeDetaiPageView'; //币币交易详情页浏览
const String eventCoinPlaceOrderClick = 'CoinPlaceOrderClick'; //币币交易下单点击

///币币交易｜包含现货、杠杆 end

///合约交易 start

const String eventContractDetailsPageView = 'ContractDetailsPageView'; //合约交易详情页浏览

/// 合约交易持仓曝光显示
const String futuresPositionViewEvent = 'futures_position_view';

/// 合约交易提交点击
const String futuresOrderSubmitClick = 'futures_order_submit';

/// 合约页面侧边栏点击
const String futuresSymbolSwitchClick = 'futures_symbol_switch';

/// 合约页面切换保证金模式
const String futuresMarginModeSwitchClick = 'futures_margin_mode_switch';

/// 合约页面切换杠杆
const String futuresLeverageChangeClick = 'futures_leverage_change';

/// 合约切换下单类型
const String futuresOrderTypeTabClick = 'futures_order_type_tab_click';

/// 合约启用/关闭止盈止损开关
const String futuresTpSlToggle = 'futures_tp_sl_toggle';

/// 盘口深度点击
const String futuresDepthClick = 'futures_depth_click';

/// 切换持仓/委托/历史Tab
const String futuresPositionsTabClick = 'futures_positions_tab_click';

/// 资金费率历史点击
const String futuresFeeHelpClick = 'futures_fee_help_click';

/// 合约公告点击
const String futuresAnnouncementClick = 'futures_announcement_click';

/// 首页客服点击
const String futuresSupportClick = 'futures_support_click';

/// 追加保证金
const String futuresMarginAddClick = 'futures_margin_add';

/// 减少保证金
const String futuresMarginRemoveClick = 'futures_margin_remove';

/// 添加自选触发
const String futuresFavoriteSymbolAddClick = 'futures_favorite_symbol_add';

/// 删除自选触发
const String futuresFavoriteSymbolRemoveClick = 'futures_favorite_symbol_remove';

/// K线页面进入触发
const String futuresChartViewEvent = 'futures_chart_view';

/// 订阅提醒
const String futuresNotificationSubscribeClick = 'futures_notification_subscribe';


///合约交易 end

///首页广告弹窗 start
enum MSXHomeAdsEvent {
  adClick(name: 'popup_ad_click'), //用户点击广告
  adClose(name: 'popup_ad_close'), //用户点击关闭按钮
  todayClick(name: 'popup_today_no_remind_click'); //今日不再弹出

  const MSXHomeAdsEvent({required this.name});
  final String name;
}

///首页广告弹窗 end
