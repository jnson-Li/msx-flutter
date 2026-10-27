# Claude Code 项目开发规则

本项目的通用 AI 开发规则统一维护在根目录 [`AGENTS.md`](AGENTS.md)。开始任何代码分析、修改、测试或提交相关工作前，必须先读取并遵守该文件。

@AGENTS.md

## Claude Code 工作约束

- 先检查现有实现、业务域和 Git 工作区状态，再决定修改范围；
- 优先复用现有的 Repository、Service、Controller、Model、Widget、路由和本地化资源；
- 同一业务域内沿用已有状态管理方案，当前项目普通新业务默认优先使用 GetX；
- 涉及登录态时，必须分别验证未登录、登录、登录后刷新和退出登录场景；公开能力不得破坏原有私有能力；
- 不得输出或记录 Token、密码、API Key、私钥、助记词、完整签名和其他敏感信息；
- 不得直接修改 Pigeon、`*.g.dart`、`*.freezed.dart`、本地化和资源生成文件；
- 不得在 `build` 中发起请求、注册依赖或重复注册监听；新增订阅、Timer、WebSocket 和事件监听必须明确释放位置；
- 不得新增空 `catch` 或静默吞掉业务异常；
- 修改 Dart 后使用项目锁定的 FVM Flutter/Dart 执行格式化和分析；
- 发生可观察的业务行为变更时，必须新增或更新对应测试；纯格式化、导入排序、注释和纯文案变更通常不要求新增测试；
- 完成修改后说明变更范围、验证范围、未解决风险和需要人工确认的事项。

## 命令约定

优先使用项目锁定的 Flutter SDK：

```bash
fvm dart format <文件或目录>
fvm dart analyze <相关文件或目录>
fvm flutter test <相关测试文件>
fvm flutter test
```

涉及外部网络、区块链 RPC、原生插件或真实用户数据时，优先使用 mock、依赖注入或测试标签隔离，默认单测不得依赖外部服务。

