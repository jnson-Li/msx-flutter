# 行为日志持久化与故障处理

原实现每次 flush 都读取、解码和重新编码整个小时日志，裁剪时重复全量编码；保存异常被忽略，调用方无法判断是否已保存。现在记录入口先提交 SQLite，后台将待处理事件归档为小 JSON 文件，不再在热路径读取历史文件。

## 接收结果

- `persisted`：SQLite 事务提交成功，进程重启后可继续归档。
- `bufferedForRetry`：存储失败，事件仅在当前进程的有限内存中等待重试，不能视为已落盘。
- `failed`：未接收，例如编码失败、单条过大、容量拥塞、等待超时或记录器已关闭。

普通 `track*` 方法返回 `Future<MSXLogWriteResult>`。需要确认保存的调用必须 await 并检查 `isDurable`；未 await 的调用仍通过 `onWriteFailure` 和失败计数报告问题。回调仅包含事件 ID 和失败类别，不包含原文。

单条超限时额外提交一条 `log_write_failure` 诊断事件，包含发生时间、原事件 ID、编码后字节数、限制值和 `tooLarge` 原因，不包含原始名称或内容。诊断走同一 SQLite/归档链路，也受有界容量、等待和重试规则约束；诊断自身失败只报告，不递归生成记录。原事件仍返回失败，不能据此推断诊断已经落盘；磁盘可写且诊断接收成功后，可在导出日志中查看。

`recordImportantEvent` 在入口满时允许有限等待。开启 `isBehaviorTracker` 的成功 HTTP 请求会等待记录结果；非 GET 请求启用重要事件的等待策略。日志失败不会把成功的业务响应改成失败，也不会自动重发业务请求。

## 批量事务写入

不增加攒批等待，首次事件立即提交；写入期间已经排队的事件按每批最多 20 条共享 SQLite 事务。`persisted` 仍只在事务提交后返回，保留 `synchronous=FULL`、批次失败回滚和原 ID 幂等重试。低频逐次等待的日志仍可能每条各占一个事务，入口和等待队列的容量边界保持原约定。

通过 `MSXLogRecorder.maxBatchEvents` 配置每批上限（默认 20，必须大于 0）。合成测试验证 41 条突发事件按 1、20、20 三批提交，不代表真机帧耗时或耗电改善比例。

执行 `fvm flutter test test/tracker/msx_log_batch_test.dart test/tracker/msx_log_queue_test.dart test/tracker/msx_log_recorder_test.dart test/tracker/msx_log_persistence_test.dart` 验证批次确认、上限、回滚、重启恢复、背压和清空；测试结果见本 MR 描述。

## 容量和保留策略

- 入口最多 1000 条、4 MiB；单条编码后最大 4 MiB。
- 重要事件额外等待队列最多 16 条、4 MiB，等待入口容量最长 5 秒；这不是 SQLite 操作的超时保证。
- 普通归档目标 256 KiB；较大的合法事件独占一个文件，不因超过分片目标被丢弃。
- 每接收 20 条触发归档，30 秒定时任务同时负责恢复与清理；事件本身不会等到归档才落盘。
- 默认全局磁盘预算 300 MiB，已归档日志保留 7 天；容量不足时先删除最旧归档。预算在维护时收敛，SQLite 页、事务日志和归档中间文件有临时开销，不是物理磁盘硬上限。
- 未归档事件及未确认批次不会被清理。队列达到预算或实际磁盘不可写时，明确返回非持久化结果，不能保证持续故障下无限接收。

因此，这一方案避免正常高峰中仅因内存阈值而直接丢弃日志，并提供明确的失败语义；它不承诺无限存储、永久保留或任何故障下零丢失。过期/超预算归档会按策略删除，未持久化缓冲在进程退出时可能丢失。

## 重启、重试与导出

事件具有稳定 UUID。批次内容和文件名先在 SQLite 中确认，再原子写入 JSON，最后事务删除队列记录。文件写完但确认失败时，重启后覆盖同名文件，避免生成重复归档；已归档 ID 收据保留 7 天。

数据库位于 Documents 下归档目录的同级 `user_behavior_logs_queue/pending.sqlite`，不混入导出压缩包。原有 JSON 数组、历史小时文件以及压缩加密导出保持兼容。未完成归档时导出报告失败，不返回缺少待处理事件的“成功”压缩包。

显式清空会先停止接收、等待在途写入，然后同时删除队列和归档，避免旧记录在下一次重启复活。存储路径失败不会降级到重启后无法定位的随机临时目录。

## 验证

使用项目锁定 SDK 执行：

```sh
fvm flutter test test/tracker/msx_log_recorder_test.dart test/tracker/msx_log_queue_test.dart test/tracker/msx_log_persistence_test.dart test/tracker/user_tracker_test.dart
```

测试使用本机 SQLite FFI 和模拟 Dio 响应，覆盖接收回执、容量/超时、故障恢复、幂等归档、重启、清空、保留策略、脱敏、导出及原有加密回归。没有访问外部网络；Android/iOS 原生插件仍需真机集成验证。

## WS 重复状态降频

`JCWebSocketV2` 与 `FuturesWsManager` 按实例独立合并 10 秒内连续相同的前后台和连接状态，保留首次记录；真实状态切换和频道数变化仍记录，异常、重连尝试、余额/持仓/委托业务消息不采样，业务通知次数不变。窗口由 `MSXWsDiagnosticLog.window` 配置，默认 10 秒。

下次事件、状态变化、窗口到期后的新记录或释放时，输出 `diagnostic_suppressed` 汇总，包含来源、重复次数、起止时间、队列长度峰值和已有管理器类型；不新增 Timer，重复释放不重复输出。异常退出前尚未汇总的重复次数可能丢失。离线阅读器对汇总字段的展示由独立的阅读器 MR 提供。

执行 `fvm flutter test test/tracker/msx_ws_diagnostic_log_test.dart test/web_socket/http_client_lifecycle_test.dart test/web_socket/futures_ws_url_test.dart` 验证状态窗口、实例隔离、异常不采样、释放和真实连接生命周期。合成测试中 100 次重复后台通知仍执行 100 次业务回调，诊断日志合并为首次状态与计数汇总；不代表真机性能改善比例。
