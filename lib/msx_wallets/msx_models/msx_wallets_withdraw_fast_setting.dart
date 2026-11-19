/// 快捷提现开关：仅服务端明确返回 `1` 时开启。
///
/// 请求失败、非 0/1 或其它类型由调用方保持关闭，避免默认放行免 2FA。
bool msxIsFastWithdrawOpen(Object? status) => status == 1;
