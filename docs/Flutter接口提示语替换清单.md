# Flutter 接口提示语替换清单

本清单按接口路径、触发条件和简体中文文案整理，用于核对 Flutter 客户端的提示逻辑。源码基线为 `feature/app_log` 的 `bee67f33`。各行附对应的接口定义、业务分支或本地文案来源，供随代码变更复核。验证范围为客户端源码和语言资源。

## 业务侧替换 钱包交易和福利

| 接口路径 | 触发错误码或条件 | 最终显示文案 |
| --- | --- | --- |
| POST /ex/spot/wallet/deposit-speed/apply | DEPOSIT_009 | 该笔TXID的充值加速申请正在处理中，请耐心等候<br>[msx_wallets_apply_recharge](../lib/msx_wallets/msx_wallets_apply_recharge.dart) |
| 同上 | DEPOSIT_010 | 该笔TXID对应的充值已入账<br>[msx_wallets_apply_recharge](../lib/msx_wallets/msx_wallets_apply_recharge.dart) |
| POST /ex/spot/wallet/withdraw<br>POST /ex/spot/asset/safety-wallet/deposit | WITHDRAW_009，且有冻结明细 | 提现失败！为了您的资产安全，本次提现中部分资产（{金额} USDT等值金额）已被充值锁定或受T+1限制。资产冻结期间，您的站内交易、划转行为不受影响，可正常使用。<br>[msx_wallets_withdraw_outter](../lib/msx_wallets/msx_wallets_withdraw_outter.dart)、[msx_wallets_withdraw_temp_manage](../lib/msx_wallets/msx_wallets_withdraw_temp_manage.dart) |
| GET /ex/user/user/check/checkUserInfo | 站内提现或新增站内地址收到业务错误 | 按当前语言翻译 mc，显示在账号输入框下方。MSX Pay 转账入口走公共提示。<br>[msx_withdraw_repository](../lib/msx_apis/msx_wallest/msx_withdraw_repository.dart)、[msx_wallets_withdraw_inner](../lib/msx_wallets/msx_wallets_withdraw_inner.dart) |
| POST /ex/future-u/user/account/open<br>POST /ex/future-u/user/rwa/account/open<br>POST /ex/fapp-mock/future-u/user/account/open | user_is_not_whiteList | 即将开启交易，敬请期待<br>[msx_open_futures_account_dialog](../lib/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart) |
| PUT /ex/{spot/account,future-u/user,<br>future-u/user/rwa}/fee-deduction/preference | mc 包含 version_conflict | 抵扣设置已更新，请确认最新状态后重新操作<br>[msx_fee_deduction_controller](../lib/msx_fee_deduction/msx_fee_deduction_controller.dart) |
| 同上 | 其他由业务侧接管的未识别错误 | 当前抵扣设置不可用，请刷新后重试。余额不足、余额不可用、资产用途不符走公共提示。<br>[msx_fee_deduction_controller](../lib/msx_fee_deduction/msx_fee_deduction_controller.dart) |
| POST /ex/act/welfare/use-bonus/{id}<br>含 ?replace=true | insufficient_capital | 合约帐户自有资金余额不足{金额} {币种}<br>[msx_welfare_center_dialog](../lib/msx_welfare_center/msx_dialog/msx_welfare_center_dialog.dart) |
| 同上 | inconsistent_deduction_ratio_and_existence_bonus | 合约帐户有旧体验金余额，且抵扣比例不一致，是否移除旧体验金并完成兑换？<br>[msx_welfare_center_dialog](../lib/msx_welfare_center/msx_dialog/msx_welfare_center_dialog.dart) |
| 同上 | inconsistent_deduction_ratio_and_existence_positions<br>inconsistent_deduction_ratio_and_existence_orders | 当前不满足兑换条件：已存在体验金权益。请使用完权益后再兑换。<br>[msx_welfare_center_dialog](../lib/msx_welfare_center/msx_dialog/msx_welfare_center_dialog.dart) |
| POST /ex/spot/order/finance/re-invest-shark-fin | SHARK_REINVEST_001 | 下一期产品申购已开始，自动续投状态不可修改<br>[msx_shark_fin_auto_purchase_widget](../lib/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_auto_purchase_widget.dart) |
| 同上 | SHARK_REINVEST_002 | 上一期产品有待续投的持仓，自动续投状态不可修改<br>[msx_shark_fin_auto_purchase_widget](../lib/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_auto_purchase_widget.dart) |

## 业务侧替换 支付和文件上传

下表中 OTC 代表 /ex/otc/api/app/1_0_0。花括号内为不同路径后缀。

| 接口路径 | 触发错误码或条件 | 最终显示文案 |
| --- | --- | --- |
| POST OTC/doOrder/{buy,sell} | OTC_WITHDRAW_1001，且有冻结明细 | 下单失败！为了您的资产安全，本次出售中部分资产（{金额} USDT等值金额）已被充值锁定或受T+1限制。资产冻结期间，您的站内交易、划转行为不受影响，可正常使用。<br>[msx_p2p_purchase_page](../lib/msx_pay/msx_p2p/msx_ui/msx_purchase/msx_p2p_purchase_page.dart) |
| POST OTC/qr/createQrCodeOrder | OTC_JU_PAY_041 | 很抱歉，本次交易的金额限制 {最低金额}~{最高金额}{币种}，请重新确认金额。缺少上下限时省略金额区间。<br>[msx_pay_aeon_controller](../lib/msx_pay/msx_aeon/msx_pay_aeon_controller.dart) |
| POST OTC/{qr/pay,create,transfer} | OTC_JU_PAY_007 | 密码输入错误，连续输入5次错误密码将冻结您的付款及转账功能<br>[msx_pay_network_code](../lib/msx_pay/msx_constants/msx_pay_network_code.dart) |
| 同上 | OTC_JU_PAY_006 | 您的账户已被冻结24小时<br>[msx_pay_network_code](../lib/msx_pay/msx_constants/msx_pay_network_code.dart) |
| POST OTC/fiat/recipient/add | RECEIVE_WAY_OVER_LIMIT | 最多添加{数量}个{收款方式}<br>[msx_cexpay_remittance_controller](../lib/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart) |
| GET /ex/spot/payment/applications/amount/enough | 该入口拦截的任一业务错误 | 您好，请保证您的资金账户至少有100USDT余额才可申请MSX Card!<br>[msx_cexcard_repository](../lib/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart) |
| POST /ex/user/file/upload（type=XCARD） | please upload the correct file type | 请上传受支持的文件格式<br>[msx_global_transfer_repository](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart)、[msx_global_transfer_strings](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart) |
| 同上 | the file content is empty | 文件内容不能为空<br>[msx_global_transfer_repository](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart)、[msx_global_transfer_strings](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart) |
| 同上 | file size is not allowed to exceed 50m | 文件大小不能超过 50MB<br>[msx_global_transfer_repository](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart)、[msx_global_transfer_strings](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart) |
| 同上 | the operation is too frequent | 操作过于频繁，请稍后再试<br>[msx_global_transfer_repository](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart)、[msx_global_transfer_strings](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart) |
| 同上 | system error（可带结尾句号） | 上传失败，请重试<br>[msx_global_transfer_repository](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart)、[msx_global_transfer_strings](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart) |

## 公共层通用翻译

走公共请求层的 JC3、JC4 业务错误会按错误码或消息键查语言包。RWA 合约请求收到 contract_not_open 时显示“RWA合约未开通”，也由公共层处理。 [公共请求层](../lib/msx_common/msx_request/msx_http_request.dart)

## 仅拦截或另加提示

| 接口路径 | 触发错误码或条件 | 业务侧行为 |
| --- | --- | --- |
| GET /ex/spot/wallet/deposit/address | DEPOSIT_007 | 地址区域显示“地址生成中，请稍后再试”。公共 Toast 仍可能显示。<br>[msx_wallets_recharge_main](../lib/msx_wallets/msx_wallets_recharge_main.dart) |
| POST /ex/spot/order/{order,entrust-order,pre-order}<br>POST /ex/spot/order/rwa/{order,entrust-order,pre-order} | ORDER_008 | 追加“当前下单价格或数量精度异常，刷新页面后可正常下单”弹窗。<br>[msx_spot_trade_left_widget](../lib/msx_spot_trade/msx_ui/msx_spot_trade_left_widget.dart) |
| POST /ex/spot/payment/order/{buy,sell} | 802 | 追加带“去认证”按钮的弹窗。弹窗没有独立正文。<br>[msx_third_pay_order](../lib/msx_pay/msx_third_pay/msx_third_pay_order.dart) |
| POST /ex/act/public/redPacket/take | RED_PACKET_TAKE_LIMIT、RED_PACKET_QTY_LIMIT、RED_PACKET_TIME_OUT、RED_PACKET_TOKEN | 切换红包结果弹窗状态和图片，公共层仍可显示错误 Toast。<br>[msx_third_pay_order](../lib/msx_pay/msx_third_pay/msx_third_pay_order.dart) |
| POST /ex/future-u/copytrading/leader/leader-edit-symbol | leader_order_position_exist | 拦截公共 Toast，未确认有替代文案。<br>[msx_global_transfer_repository](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart)、[msx_global_transfer_strings](../lib/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart) |
| POST /ex/user/user/kyc/v2/human-auth | UC_SERVICE_USER_IMPL_093、UC_SERVICE_USER_IMPL_094、UC_SERVICE_USER_IMPL_112、UC_SERVICE_USER_IMPL_115、UC_SERVICE_UAA_IMPL_030 | 拦截公共提示，重新拉起安全验证。<br>[msx_third_pay_order](../lib/msx_pay/msx_third_pay/msx_third_pay_order.dart) |
| POST /api/v1/xcard/card/v2/{created-check,created} | 消息是含 msg 的 JSON，或 created 返回 1224000 | 页面额外提取 msg 显示，空消息用“提交失败，请重试”。1224000 打开邮箱引导。<br>[msx_third_pay_order](../lib/msx_pay/msx_third_pay/msx_third_pay_order.dart) |
| POST /ex/user/v2/reg<br>GET /ex/user/user/fa/{getFaCheckItem,<br>checkSendCode,getFaResultV2} | 注册或 2FA 业务失败 | 页面或弹窗另行翻译后端错误。按入口和失败条件，兜底显示“验证码无效”或“操作未完成，请重试”。<br>[msx_third_pay_order](../lib/msx_pay/msx_third_pay/msx_third_pay_order.dart) |
