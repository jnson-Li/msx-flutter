///web3 的静态常量
class MSXConstants{

  static const String WEB3_PAGE_DAPP_BROWSER = "page_dapp_browser";//打开dapp eventName DApp主页


  static const String WEB3_PAGE_DAPP_CONNECT_MODAL = "page_dapp_connect_modal"; //eventName DApp连接请求弹窗
  static const String WEB3_DAPP_URL = "dapp_url"; //dapp url //properties
  static const String WEB3_DAPP_DOMAIN = "dapp_domain";//dapp host //properties

  static const String WEB3_IS_VPN_OR_PROXY = "is_vpn_or_proxy";//是否VPN或代理 
  
  static const String WEB3_PAGE_TRANSFER_CONFIRM = "page_transfer_confirm"; //eventName 转账确认页
  //chain_id (链ID), asset_type (资产类型)
  static const String WEB3_CHAIN_ID = "chain_id"; //properties
  static const String WEB3_ASSET_TYPE = "asset_type";//properties

  static const String WEB3_PAGE_TRANSACTION_HISTORY = "page_transaction_history";//eventName 交易历史/详情页
  static const String WEB3_PAGE_TRANSACTION_HISTORY_DETAIL = "page_transaction_detail";//eventName 交易详情页
  static const String WEB3_EVENT_TRANSFER_START = "event_transfer_start";
  static const String WEB3_EVENT_TRANSFER_SIGN_REQUEST = "event_transfer_sign_request";
  static const String WEB3_EVENT_TRANSFER_BROADCAST = "event_transfer_broadcast";

  //tx_type (交易类型: sent/received/合约交互), chain_id
  static const String WEB3_TX_TYPE = "tx_type";


  static const String WEB3_EVENT_DAPP_CONNECT_INITIATE = "event_dapp_connect_initiate"; //eventName DApp连接发起
  //connect_type (连接方式: hotlist/recommended/manual_input), dapp_url (完整的URL), dapp_domain (主域名)
  static const String WEB3_CONNECT_TYPE = "connect_type";//properties

  static const String Web3TrackPropertyTransactionHash = "transaction_hash";
  static const String Web3TrackPropertyTokenSymbol = "token_symbol";
  static const String Web3TrackPropertyTokenContractAddress = "token_contract_address";
  static const String Web3TrackPropertyTransactionType = "transaction_type";
  // 接收方
  static const String Web3TrackPropertyToAddress = "to_address";
  // 转账方
  static const String Web3TrackPropertyFromAddress = "from_address";
  // 转账金额，转账的数量，使用字符串避免精度问题。例："1.5"
  static const String Web3TrackPropertyAmount = "amount";
  // 已签名交易的哈希，用于存证
  static const String Web3TrackPropertySignedTxData = "signed_tx_data";
  // USDT价值，交易发生时资产的近似USD价值。用于评估损失严重性。例：4500.25
  // Number类型
  static const String Web3TrackPropertyValueUsdt = "value_usdt";
  // 预估消耗的Gas费（以原生代币计）。
  static const String Web3TrackPropertyEstimatedGasFee = "estimated_gas_fee";
  // 交易Nonce，用于追踪交易顺序。
  static const String Web3TrackPropertyNonce = "nonce";
  // 交易状态，例：broadcast, success, failed, pending
  static const String Web3TrackPropertyStatus = "status";
  // 入口点 (asset_page, home_send_button)
  static const String Web3TrackPropertyEntryPoint = "entry_point";

  static const String WEB3_EVENT_DAPP_SIGN_REQUEST = "event_dapp_sign_request";//eventName DApp连接签名请求
  //sign_type (签名类型: connect/personal_sign/eth_signTypedData_v4等), sign_message (签名内容的哈希或摘要，不记录明文)
  static const String WEB3_SIGN_TYPE = "sign_type";
  static const String WEB3_SIGN_MESSAGE = "sign_message";
}