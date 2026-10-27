# config 请求诊断与内部用户排查指南

适用对象：内部测试用户、客服、测试和研发。内容依据 2026-10-25 当前代码整理。

适用问题：App 启动后一直加载、页面数据为空、浏览器能访问但 App 不能访问、线路加载失败。以下步骤用于收集证据，不能仅凭页面空白就判定为 config 请求失败。

## 1. 先选择排查方式

| 安装包情况 | 调试助手日志查看方式 |
| --- | --- |
| Debug，且调试助手已开启 | 悬浮调试助手 → 日志查看器 → All 或 Debug → 找到 `[config.json]` |
| 非 Store 的 Release/Profile 内部包，已显式开启调试助手 | 在日志查看器的 All 或 Debug 分类查找 `[config.json]`；未开启调试助手的包需安排可诊断的新包 |
| Store 包，包括使用 Store 构建参数打出的测试环境包 | 当前不提供调试助手；反馈包类型和版本，由内部支持安排可诊断的包 |

包类型由打包参数决定，不能只根据连接 test/pre/prd 哪个环境判断。Debug 也需要启用调试工具；非 Debug 内部包需要构建时显式开启调试工具（`ENABLE_DEVTOOL=true`），且调试助手开关打开。

config 摘要与调试助手共用开启条件。调试助手注册前最多暂存 20 条摘要，注册后补发。此修复需随新包发布；旧 TestFlight 包中只在 Debug 输出摘要的限制不会自动消失。

**Dio 网络检查器没有 config 记录，不代表请求没有发出。** 当前 Flutter 的 config 请求使用独立 HTTP 客户端，不经过 Dio。

## 2. 发给内部用户的简短指引

可以直接复制以下内容：

> 请记录问题出现的大致时间、手机系统、App 版本、使用 Wi-Fi 还是移动网络，以及是否使用代理/VPN。
>
> 如果页面有悬浮调试助手，请打开“日志查看器”，选择 All 或 Debug，查找 `[config.json]`。请复制从请求开始到请求结果、线路应用或回退的几条日志，或截图这些记录。
>
> 如果看不到这组日志，请记录 App 版本和包类型，并把问题时间、设备系统、网络类型及当前画面反馈给内部支持，安排可查看调试助手日志的诊断包。当前先通过调试助手查看日志定位，不依赖“发送诊断日志”上传。
>
> 请先保留现场，不要卸载或清理 App 数据。不要发送密码、Token、私钥或助记词。

没有悬浮入口或 App 根本进不了设置页时，将当前画面和包版本反馈给内部支持；调试助手并非所有包都具备。

## 3. 使用调试助手查看 config 日志

1. 在出现问题的当前 App 中打开悬浮调试助手，进入“日志查看器”。
2. 选择 **All** 或 **Debug**。`[config.json]` 摘要属于 Debug 记录，只选择 Error 会漏掉它。
3. 浏览记录，或使用当前面板提供的过滤功能查找 `[config.json]`。不要把“必须存在搜索框”作为操作前提。
4. 找到同一次启动的 `load_start`，再查看后续 `request_start`、`response` / `request_error` 和 `apply_config` / `fallback`。
5. 保留请求前后完整的几条记录，尤其是 `request_id`、请求 URL、错误类别和最终线路结果。

打开日志面板本身不会重新请求 config。若当前记录已经被覆盖，先保存已有证据，再重新启动 App 复现一次并尽快打开面板；不要通过清除全部日志来“刷新”。面板记录有数量限制，请及时复制或截图所需记录。

### 3.1 常见字段

| 字段 | 含义 |
| --- | --- |
| `stage` | 当前步骤，例如开始请求、收到响应、切换默认线路 |
| `request_id` | 单个 Flutter config 请求的关联标识，用它匹配开始和结果 |
| `environment` | 当前环境，确认是否与预期的 test/pre/prd 一致 |
| `url` | 请求的协议、域名和路径；摘要不保留查询参数 |
| `elapsed_ms` | 该请求已耗费的毫秒数，不能单独据此判断超时原因 |
| `status_code` | 已收到 HTTP 响应时的状态码；DNS/TLS 等阶段失败可能没有此字段 |
| `outcome` | 结果，例如 `success`、`http_error`、`default_line_applied` |
| `failure_category` | 失败类别，见下一节 |
| `line_name`、`app_host`、`app_base_url` | 最终应用的线路名称与地址 |
| `future_ws_url`、`spot_ws_url` 等 | 最终线路中的 WebSocket 地址，供后续连接排查 |

控制台是经过字段筛选的摘要。本地归档可能额外包含 `error_message`、响应字节数和脱敏后的响应片段。

### 3.2 结果与下一步

| 日志特征 | 可以确认什么 | 下一步 |
| --- | --- | --- |
| `stage=request_start` | Flutter 已进入该请求流程，不代表服务器已经收到请求 | 继续找同一 `request_id` 的结果以及整批加载结果 |
| `outcome=success` | 收到 HTTP 200，且解析出线路数组 | 再找 `apply_config`，确认配置实际被采用 |
| `stage=apply_config`、`outcome=config_applied` | Flutter 已应用拉取的线路配置 | 若页面仍异常，排查后续业务接口、行情和 WebSocket |
| `failure_category=dns_resolution` | 系统或 HTTP 客户端报告域名解析失败 | 记录网络类型和域名，对比另一网络；交研发核对 DNS |
| `failure_category=tls_certificate` | 异常信息指向证书校验问题 | 交研发核对证书链、有效期及设备信任环境 |
| `failure_category=tls_handshake` | TLS 握手未完成，但不能仅凭此断定具体证书问题 | 保留错误类别和系统错误码，交研发结合服务端排查 |
| `failure_category=socket` / `http_client` / `network_error` | 连接或客户端异常，尚不足以确定根因 | 保留调试助手中的相关日志，结合网络环境和服务端访问记录定位 |
| `outcome=http_error` | 服务器或中间网关返回非 200 | 根据状态码排查；403 不等于已证实地区封禁，5xx 也需结合响应来源 |
| `failure_category=response_parse` | 已收到内容，但解析失败 | 研发结合日志中的响应状态和错误信息，核对是否为 JSON、是否被网关页面替换 |
| `outcome=invalid_json_shape` / `missing_lineswitch` | JSON 结构不符合客户端要求 | 研发核对配置文件结构和发布内容 |
| `stage=load`、`outcome=timeout`、`timeout_ms=15000` | 整批配置加载等待达到 15 秒上限 | 查看随后的 `fallback`；并不保证每个底层请求都已经取消 |
| `outcome=no_network` | 系统网络检测报告无可用连接 | 核对系统网络权限和实际联网状态，再复现 |

“浏览器能打开同一 URL”只能作为对照证据，不能证明 App 的 DNS、TLS、代理和系统网络权限均正常。请尽量在同一台手机、同一网络下对比，并记录时间。

## 4. 怎样确认确实使用了默认线路

关键日志是 `stage=fallback`，且 `outcome=default_line_applied`。例如以下为说明用途的示例：

```text
[config.json] {"stage":"request_error","request_id":"example-001","environment":"pre","url":"https://pre.msxzcun.click/public/app/config.json","outcome":"exception","failure_category":"tls_handshake"}
[config.json] {"stage":"fallback","outcome":"default_line_applied","reason":"all_config_requests_failed","environment":"pre","line_name":"Line1","app_host":"pre.msxzcun.click","app_base_url":"https://pre.msxzcun.click"}
```

这组日志表示：config 请求失败，Flutter 随后选用了内置默认线路。`reason` 常见值：

- `no_network`：系统检测无网络。
- `config_load_timeout`：整批加载达到等待上限。
- `all_config_requests_failed`：候选请求均未取得可用结果。
- `empty_line_list`：最终取得的线路数组为空。

**应用默认线路不等于默认线路连接成功。** 如果默认线路仍指向同一个故障域名，后续请求也可能失败。需要再查看 Dio 网络检查器中的实际业务接口结果；此处 config 排查先以调试助手可见日志为准。

候选地址可能并发请求。多个 `request_id`、成功与失败记录同时出现不一定是重试；以最终的 `apply_config` 或 `fallback` 确认本次加载采用了什么。超时后晚到的 `response=success` 也不能单独证明该配置被采用。

当前 Flutter 代码会通知原生更新 Host，但这些日志不能证明原生是否再次请求 config，更不能代表原生请求成功；该部分需要原生侧证据。

## 5. 保存并反馈调试助手日志

1. 问题发生后尽快打开 **悬浮调试助手 → 日志查看器**，选择 **All** 或 **Debug**。
2. 查找同一次启动的 `[config.json]` 记录，保留 `load_start`、`request_start`、请求结果及 `apply_config` / `fallback` 前后几条日志。
3. 复制日志文本或截图，连同问题时间、App 版本、环境、设备系统和网络情况反馈给内部支持。
4. 如果日志查看器没有相关记录或内容已被覆盖，先说明包类型和版本；必要时重启 App 复现并尽快查看。不要清除日志或卸载 App。

config 成功和失败都会写入本地诊断记录，但本指南当前采用调试助手日志查看方式排查。由于 config 故障时诊断日志上传也可能不可用，暂不把“发送诊断日志”作为本流程的依赖步骤；不要仅凭上传入口提示推断 config 请求结果。

日志中可能包含请求地址、错误信息及经过脱敏和长度限制的 config 响应片段。反馈前检查截图或复制内容，不要发送密码、Token、私钥或助记词；不要承诺脱敏绝对不会遗漏。

### 5.1 其他情况

如果首页可以正常打开，但后续页面无法打开或出现异常，说明 config 和首页链路可能已基本可用。此时请进入 **偏好设置 → 评价与建议下方 → 发送诊断日志**，阅读说明并确认发送；成功后记录发送时间，并将问题页面、发生时间、App 版本和网络情况反馈给内部支持。此类页面异常需要结合诊断日志中的后续接口记录排查。

## 6. 内部支持接单清单

```text
问题现象：
发生时间及所在时区：
App 版本 / 构建号：
包类型：Debug / 内部 Release 或 Profile / Store / 不确定
当前环境：test / pre / prd / 不确定
设备型号 / 系统版本：
网络：Wi-Fi / 移动网络；是否使用代理或 VPN：
同机同网络浏览器访问 config 的结果：
App 中关键日志：request_id、failure_category、status_code、fallback/apply_config
是否能打开调试助手日志查看器：
已保留的 config 日志：
是否切换过网络、重启或清理过 App：
```

研发查看调试助手日志中的 `[config.json]` 摘要，按 `request_id` 和时间关联请求与结果；`load_start`、`apply_config`、`fallback` 属于整批流程事件，不一定带请求 ID。不要将普通业务接口成功等同于所有 WebSocket 已连接，也不要将 config 失败等同于所有后续请求被阻塞。

日志 JSON 若在编辑器中只显示一行，可以在 VS Code 使用“格式化文档”。不要将含有诊断信息的日志上传到公共 JSON 格式化网站。

## 7. 维护依据

- `lib/main.dart`：调试助手注册条件与启动摘要补发。
- `lib/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart`：Flutter config 请求、15 秒加载上限、线路应用和回退记录。
- `lib/msx_biz/msx_user_center/msx_line_switch/msx_line_config_diagnostics.dart`：网络异常分类、响应片段截断与脱敏。
- `lib/msx_biz/msx_user_center/msx_line_switch/msx_line_config_console.dart`：调试助手开启条件、摘要白名单和启动记录补发。
- `lib/msx_preferences_setting/msx_ui/msx_preferences_setting_main.dart`：诊断日志入口实现（本指南当前不依赖该上传入口）。
- `lib/msx_tracker/msx_user_tracker.dart`：本地记录、归档与固定文件服务上传地址。

本文为内部操作指引，根据当前代码核对；未在真实故障设备上逐项复现。当前 config 故障排查以调试助手日志查看为主，诊断日志上传可能随网络故障不可用。后续包类型、入口或日志字段变更时，应同步更新本文。
