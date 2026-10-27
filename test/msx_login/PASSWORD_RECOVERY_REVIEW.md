# 密码找回接口对照与日志（2026-09-16）

对照来源：用户提供的 `/Users/may/Downloads/新平台密码找回.docx`。用户真机验证 /v1/user/user/fa/getFaCheckItem 返回 HTTP 404，而同一域名 /ex 路由此前业务成功。本轮已撤回 /v1 路径试验，密码找回六步统一恢复 /ex/user 与 /ex/uaa，保留参数、RSA 加密及脱敏日志。验证码未送达问题尚未定位，恢复路径不代表邮件已修复。

| 检查项 | 当前实现与文档对照 |
| --- | --- |
| 主链路 | 极验配置/挑战 → getFaCheckItem(13) → doSendCode → checkSendCode → getFaResultV2 → RSA 公钥 → resetPasswd，与文档顺序一致 |
| 人机验证 | 后端 enabled=false 时沿用原开关跳过挑战；之前用户日志已确认该环境关闭，不代表邮件服务成功 |
| 多项验证 | faType=2 进入多项验证页，全部完成后汇总结果；不能把三步 UI 理解为只验证邮箱 |
| 网关前缀 | 当前已恢复 /ex/user、/ex/uaa（含多项验证汇总和重置前公钥）；当前域名的 /v1 验证项路由实测 404 |
| 发码参数 | Query 和 Body 都携带 codeType；msgType 区分邮箱/短信；有效 faCheckId 下不再要求极验。找回的 codeType 取验证项返回值，文档要求固定 102，需核对实际响应 |
| 验证项类型 | 当前 MSXFaItemModel.codeType 为 String?，直接取 msgType/codeType；文档允许 msgType 为数字或字符串，数字响应存在解析失败风险 |
| Header | 网络层明确设置 device=app、lang，未在该层设置 tenant-id。是否由网关注入/补充，需要后端确认；日志只记录 Header 是否存在 |
| 账号范围 | UI 只支持邮箱，文档另支持用户名和手机号；符合此前隐藏电话入口的要求 |
| 密码强度 | 前端 8–32 位且含大小写及数字、无空白；文档只写至少 8 位、含大写和数字、无空白等，前端更严格 |

## 查看日志

重新运行 App 后，从找回密码第一步操作，搜索 `Auth recovery`（不需要方括号）。

- request：实际 host/path/method、请求 ID、脱敏 query/body，以及 tenant-id/device/lang/authorization 是否存在。
- response：相同请求 ID、HTTP 状态、未经业务层拆包的响应结构。响应包的 code、msgInfo.code 及 faBizType/faType/codeType/msgType/validateItemType 等可直接查看。
- error：HTTP/网络异常类型、HTTP 状态、脱敏响应。HTTP 200 内的业务错误仍在 response 的业务 code 中，不一定出现 error。
- 邮箱仅显示掩码（如 f***@example.com）；手机号、密码、验证码、RSA 密文、公钥、Token、faCheckId/faResultId 等只显示类型/长度；msg 与模板参数可能含身份信息，同样不输出原文。

建议先核对 getFaCheckItem 是否返回 faCheckId 和邮箱验证项，再看是否实际发出 doSendCode、codeType 是否为 102、msgType 是否为 2、faCheckId 是否存在，以及 HTTP/业务错误码。若接口成功，仍须后端检查实际收件地址、邮件队列/服务商投递记录；客户端成功响应不能证明邮件已送达。

验证：`fvm flutter test --no-pub test/msx_login` 74 项通过。新增网络日志测试使用内存 Dio Adapter，验证请求/响应正常交接、HTTP 异常继续抛出、非认证接口不记录、敏感字段和嵌套数据脱敏。日志层不改变请求或认证行为。未调用真实发码接口。

相关文件 `fvm dart analyze` 无 error/warning，网络层保留 3 项既有 info（空 catch 和弃用 API）；最后一轮 3 项日志专项测试通过，`git diff --check` 通过。

网关恢复回归：新增 3 项测试覆盖六步请求方法/路径、发码参数、重置 RSA 加密、默认仓库隔离、请求失败不自动重试或切换路径及公钥缺失不提交重置。相关文件分析无 error/warning，保留既有类命名及异步 context 提示。未实际发送验证码，邮件送达仍待真机确认。

## 2026-09-17 邮件联调追踪

日志新增 gatewayRequestId（实际发送的 reqid Header）、timeUtc、elapsedMs。requestId 仍是客户端本地序号，不可单独当作后端追踪 ID。未找到有效 reqid 时 gatewayRequestId 为 null。发码响应中的 receiveAddress 为邮箱时可看到掩码，不再只有长度。

协作步骤：重新运行 App，明确从普通登录还是忘记密码入口操作一次；保存同一请求的 request/response/error 日志。向后端提供实际域名、UTC 时间、gatewayRequestId、路径、codeType、msgType、HTTP 状态及业务 code。请后端先查网关是否收到请求与转发是否完成，再查用户服务是否命中 faCheckId 对应用户、真实绑定邮箱、租户及模板/渠道配置；随后查消息队列、邮件任务 ID、服务商 message ID 与 delivered/bounced/deferred/suppressed 结果。真实收件地址请在内部安全渠道核对，不把验证码或认证凭证贴入公共日志。

若客户端只有 request，请后端先查询请求是否到达；没有 response/error 并不能证明后端已发送。若 HTTP 与业务 code 都为 200，仍不等同于邮件送达。USER_2001 与找回密码文档的 102 不应混作同一个流程。

本轮验证：日志专项 4 项测试通过，覆盖实际 reqid 关联、时间/耗时、邮箱掩码和敏感字段；相关文件静态分析及 diff 检查记录见本轮交付。未调用真实邮件接口。
