# XCard 卡片冻结功能前后对比说明

## 1. 改动背景与目标
**背景**：原 Flutter 应用中的理财/加密货币卡（XCard）交易详情页的“冻结”按钮为占位符（仅提示 Not implemented yet），未实现真实的冻结交互逻辑。
**目标**：实现卡片冻结流程，保护用户的资产安全。按照设计图提供双按钮确认（取消、继续冻结）、以及谷歌验证码安全验证流程，同时完成统一的多语言支持。

## 2. 核心修改与对比

| 功能点 | 修改前（Flutter） | 修改后（Flutter） |
| :--- | :--- | :--- |
| **冻结与解冻提示** | `msx_xcard_transaction_details_page.dart` 中点击“冻结”或“立即解冻”弹出占位 Toast。 | 正常态卡片点击“冻结”从底部弹出 `_MSXXCardFreezeDialog` 二次确认面板；已冻结卡片（`status == 'freeze'`）对齐 Web `bankcard-detailtrading.jsx` 展示“联系客服解冻”并弹出 `_MSXXCardUnfreezeNoticeDialog` 指引面板。 |
| **确认与验证衔接** | 无 | 采用外层宿主 `context` + `showModalBottomSheet<bool>` 串行衔接确认面板与 `showXCardVerifyDialog` 谷歌 2FA 验证弹窗，避免使用已销毁的 `sheetContext`。 |
| **API 请求与状态同步** | 未接入 | 验证码校验提交通过后调用 `MSXXCardRepository.submitCardFreeze`（`POST /api/xcard/card/freeze`，严格校验 `code == 0`），成功后刷新当前卡片详情与全局 `MSXXcardController` 卡片列表状态。 |
| **多语言支持** | 硬编码文案 | 引入 `xcard_freeze_confirm_prompt`、`xcard_think_again`、`xcard_continue_freeze`、`xcard_contact_support_unfreeze` 等多语言文案，不输出硬编码占位英文。 |

## 3. 重要业务规则与边界
- **无自助解冻接口（对齐 Web 契约）**：后端仅提供 `POST /api/xcard/card/freeze`（入参 `cardNo`、`twoFACode`），不支持客户端自助解冻；已冻结卡片统一引导用户联系在线客服申请解冻。
- **防重复请求与入参校验**：`cardNo` 为空时直接拦截提示；`showXCardVerifyDialog` 内部通过 `_isLoading` 锁定防重复提交。
- **异常与敏感信息保护**：通过 `MSXXCardRepository.submitCardFreeze` 收敛响应解析与 `MSXJCBizError` 业务错误提取，日志不输出 `twoFACode` 与卡号，UI 不暴露原始异常堆栈。
- **状态同步**：冻结成功后先触发 `onSuccess`（详情页刷新 `fetchCardDetail`）并同步刷新 `MSXXcardController.fetchCardList(showLoading: false)`，再安全关闭谷歌验证弹窗。

## 4. 涉及核心文件与模块
- `lib/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_freeze_dialog.dart`（冻卡风险二次确认面板、已冻结解冻指引面板与谷歌 2FA 串行调度）
- `lib/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart`（`submitCardFreeze` 与 `MSXXCardActionResult` 统一写操作响应契约）
- `lib/msx_biz/msx_xcard/msx_ui/msx_xcard_transaction_details_page.dart`（正常态冻卡刷新详情与全局列表、冻结态展示“联系客服解冻”）
- `lib/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart`（卡片操作菜单冻卡与列表刷新回调）
- `test/msx_biz/msx_xcard/msx_xcard_freeze_test.dart`（冻卡确认取消、串行 2FA 成功刷新、业务失败保留弹窗与冻结态解冻指引自动化测试）

## 5. 测试与验证范围
- **Dart 静态分析**：执行 `fvm dart analyze` 校验冻卡弹窗、仓储层与调用页面无 Error / Warning / Info。
- **自动化单测与 Widget 测试**：执行 `fvm flutter test test/msx_biz/msx_xcard/msx_xcard_freeze_test.dart`，覆盖正常态二次确认取消、点击“继续冻结”串行打开谷歌 2FA 验证弹窗并成功刷新卡状态、后端返回非 0 业务码或异常时保留验证弹窗并提示业务错误、已冻结态展示联系客服解冻提示以及空 `cardNo` 防御边界。
