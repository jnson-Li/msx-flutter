
///审核中
const String JUCARD_STATUS_INIT="init";
///审核中
const String JUCARD_STATUS_APPROVED="approved";
///三方拒绝
const String JUCARD_STATUS_REJECTED="rejected";
///web端审核拒绝
const String JUCARD_STATUS_JCOINREJECTED="jcoinRejected";
///通过
const String JUCARD_STATUS_ACTIVE="ACTIVE";

///身份证
const String JUCARD_TYPE_NATIONALID="NationalID";
///护照
const String JUCARD_TYPE_PASSPORT="Passport";
///充值
const String JUCARD_CAPITAL_TOPUP="topup";
///消费
const String JUCARD_CAPITAL_PAYMENT="payment";
///退款
const String JUCARD_CAPITAL_REFUND="refund";
///预授权费
const String JUCARD_CAPITAL_FEE="fee";

///进行中
const String JUCARD_CAPITAL_PENDING="pending";
///完成
const String JUCARD_CAPITAL_completed="completed";

///未申请
const int JUCARD_CARD_NON_APPLIED=0;
///申请中
const int JUCARD_CARD_APPLYING=1;
///被拒绝
const int JUCARD_CARD_REJECTED=2;
///卡片申请成功
const int JUCARD_CARD_APPLY_SUCCESS=3;
///手机号发送验证码
const String JUCARD_SEND_PHONE_CODE='200';
/// 充值
const String TOPUP='topup';
/// 消费
const String PAYMENT='payment';
/// 退款
const String REFUND='refund';
/// 预授权费
const String FEE='fee';
/// 进行中
const String PENDING='pending';
///completed
const String COMPLETED='completed';
///failure
const String FAILURE='failure';
