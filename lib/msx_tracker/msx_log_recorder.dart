import 'dart:async';
import 'dart:collection';

import 'msx_log_file_store.dart';
import 'msx_log_queue.dart';

enum MSXLogWriteStatus { persisted, bufferedForRetry, failed, memoryOnly }

enum MSXLogFailure {
  encoding,
  tooLarge,
  busy,
  waitTimeout,
  storage,
  closed,
  cleared
}

/// persisted 才代表 SQLite 已提交；bufferedForRetry 在进程退出后不保证可恢复。
/// 调用方可以 await 并检查 isDurable，失败观察者同时覆盖未 await 的普通行为日志。
class MSXLogWriteResult {
  const MSXLogWriteResult(this.status, {this.eventId, this.failure});
  final MSXLogWriteStatus status;
  final String? eventId;
  final MSXLogFailure? failure;
  bool get isDurable => status == MSXLogWriteStatus.persisted;
}

class _PendingLog {
  _PendingLog(this.record);
  final MSXBufferedLog record;
  final Completer<MSXLogWriteResult> completion = Completer();
  Timer? timer;
}

/// 磁盘优先的有界入口。不等待攒批，已排队事件可在同一事务提交 SQLite。
/// SQLite 暂时不可写时保留有限缓冲并明确返回非持久化结果；不覆盖已接收事件。
/// 重要事件在入口拥塞时可等待容量，等待队列本身也有条数/字节/超时约束，
/// 防止把无界缓存换成无界 Future/Lock 等待队列。普通事件可明确返回 busy。
class MSXLogRecorder {
  MSXLogRecorder(
      {required this.persist,
      this.persistBatch,
      this.maxBatchEvents = 20,
      required this.onFailure,
      this.onPersisted,
      this.maxEvents = 1000,
      this.maxBytes = 4 * 1024 * 1024,
      this.maxEventBytes = 4 * 1024 * 1024,
      this.maxWaiters = 16,
      this.maxWaitingBytes = 4 * 1024 * 1024,
      this.waitTimeout = const Duration(seconds: 5)}) {
    if (maxBatchEvents < 1) {
      throw ArgumentError.value(maxBatchEvents, 'maxBatchEvents', '必须大于 0');
    }
  }

  final Future<void> Function(List<MSXBufferedLog>)? persistBatch;
  final int maxBatchEvents;

  final Future<void> Function(MSXBufferedLog) persist;
  final void Function(MSXLogWriteResult) onFailure;
  final void Function()? onPersisted;
  final int maxEvents, maxBytes, maxEventBytes, maxWaiters, maxWaitingBytes;
  final Duration waitTimeout;
  final Queue<_PendingLog> _pending = Queue();
  final Queue<_PendingLog> _waiting = Queue();
  int _bytes = 0;
  int _waitingBytes = 0;
  bool _accepting = true;
  bool _suspended = false;
  Future<void>? _draining;

  int get bufferedCount => _pending.length;
  int get bufferedBytes => _bytes;
  int get waitingCount => _waiting.length;
  Future<void> get idle => _draining ?? Future<void>.value();

  Future<MSXLogWriteResult> record(Map<String, dynamic> event,
      {bool important = false}) {
    if (!_accepting) return _reject(MSXLogFailure.closed);
    late MSXBufferedLog record;
    try {
      final rawTime = event['timestamp'];
      final timestamp = rawTime is String ? DateTime.tryParse(rawTime) : null;
      record = MSXBufferedLog(event, timestamp?.toLocal() ?? DateTime.now());
    } catch (_) {
      return _reject(MSXLogFailure.encoding);
    }
    if (record.bytes.length > maxEventBytes || record.bytes.length > maxBytes) {
      _recordOversizeDiagnostic(record.id, record.bytes.length);
      return _reject(MSXLogFailure.tooLarge, record.id);
    }
    return _enqueue(record, important: important);
  }

  /// 超限原文不入队，仅将固定元信息作为独立事件交给同一持久化链路。
  /// 不保存原始名称/内容，避免诊断再次携带大对象或秘密；不递归调用 record，
  /// 因而诊断自身超限、拥塞或磁盘失败时只报告失败，不生成新的诊断事件。
  /// 诊断也受容量和等待上限约束：原事件的失败结果不代表诊断已成功落盘。
  void _recordOversizeDiagnostic(String sourceId, int encodedBytes) {
    final now = DateTime.now();
    final diagnostic = MSXBufferedLog({
      'event_type': 'log_write_failure',
      'timestamp': now.toIso8601String(),
      'source_event_id': sourceId,
      'reason': MSXLogFailure.tooLarge.name,
      'encoded_bytes': encodedBytes,
      'limit_bytes': maxEventBytes < maxBytes ? maxEventBytes : maxBytes,
    }, now);
    if (diagnostic.bytes.length > maxEventBytes ||
        diagnostic.bytes.length > maxBytes) {
      unawaited(_reject(MSXLogFailure.tooLarge, diagnostic.id));
      return;
    }
    // 使用有限等待容量提高故障记录的接收机会，仍由普通重试/归档机制管理。
    unawaited(_enqueue(diagnostic, important: true));
  }

  Future<MSXLogWriteResult> _enqueue(MSXBufferedLog record,
      {required bool important}) {
    final item = _PendingLog(record);
    if (_fits(item)) {
      _append(item);
    } else if (important &&
        _waiting.length < maxWaiters &&
        _waitingBytes + record.bytes.length <= maxWaitingBytes) {
      _waiting.add(item);
      _waitingBytes += record.bytes.length;
      item.timer = Timer(waitTimeout, () {
        if (_waiting.remove(item)) {
          _waitingBytes -= record.bytes.length;
          _finish(item, MSXLogWriteStatus.failed, MSXLogFailure.waitTimeout);
        }
      });
    } else {
      return _reject(MSXLogFailure.busy, record.id);
    }
    return item.completion.future;
  }

  Future<MSXLogWriteResult> _reject(MSXLogFailure failure, [String? id]) {
    final result = MSXLogWriteResult(MSXLogWriteStatus.failed,
        eventId: id, failure: failure);
    onFailure(result);
    return Future.value(result);
  }

  bool _fits(_PendingLog item) =>
      _pending.length < maxEvents &&
      _bytes + item.record.bytes.length <= maxBytes;

  void _append(_PendingLog item) {
    _pending.add(item);
    _bytes += item.record.bytes.length;
    if (_suspended) {
      _finish(item, MSXLogWriteStatus.bufferedForRetry, MSXLogFailure.storage);
    } else {
      unawaited(retry());
    }
  }

  void _finish(_PendingLog item, MSXLogWriteStatus status,
      [MSXLogFailure? failure]) {
    if (item.completion.isCompleted) return;
    final result =
        MSXLogWriteResult(status, eventId: item.record.id, failure: failure);
    item.completion.complete(result);
    if (!result.isDurable) onFailure(result);
  }

  Future<void> retry() {
    if (_draining != null) return _draining!;
    _suspended = false;
    return _draining = _drain().whenComplete(() {
      _draining = null;
      if (_pending.isNotEmpty && !_suspended) unawaited(retry());
    });
  }

  Future<void> _drain() async {
    while (_pending.isNotEmpty) {
      // 只合并已经排队的日志，不引入定时等待；提交后才完成各调用方的确认。
      final batch = _pending
          .take(persistBatch == null ? 1 : maxBatchEvents).toList();
      try {
        final write = persistBatch;
        if (write != null) {
          try {
            await write(batch.map((item) => item.record).toList());
          } on MSXLogQueueFull {
            if (batch.length == 1) rethrow;
            // 容量不足已整批回滚；逐条重试并立即确认可接收前缀，避免一起阻塞。
            // 磁盘 I/O 等其他错误仍走原缓冲路径，不额外重放未知提交结果。
            for (final item in batch) {
              await persist(item.record);
              _acknowledge(item);
            }
          }
        } else {
          await persist(batch.single.record);
        }
      } catch (_) {
        // 写入可能已提交但确认丢失，重试仍使用同一 ID；SQLite 幂等收据防止重复。
        _suspended = true;
        // 前缀确认可能已腾出入口空间；先接收等待者并取消计时，再统一报告缓冲状态。
        _promoteWaiting();
        for (final pending in _pending) {
          _finish(pending, MSXLogWriteStatus.bufferedForRetry,
              MSXLogFailure.storage);
        }
        return;
      }
      for (final item in batch) {
        _acknowledge(item);
      }
      _promoteWaiting();
    }
  }

  void _promoteWaiting() {
    while (_waiting.isNotEmpty && _fits(_waiting.first)) {
      final waiting = _waiting.removeFirst();
      waiting.timer?.cancel();
      _waitingBytes -= waiting.record.bytes.length;
      _pending.add(waiting);
      _bytes += waiting.record.bytes.length;
    }
  }

  void _acknowledge(_PendingLog item) {
    if (!_pending.remove(item)) return;
    _bytes -= item.record.bytes.length;
    _finish(item, MSXLogWriteStatus.persisted);
    onPersisted?.call();
  }

  /// 清空是显式操作：先停止接收、取消等待者，再等待在途事务完成；仓库随后删盘。
  Future<void> beginClear() async {
    _accepting = false;
    for (final item in [..._pending, ..._waiting]) {
      item.timer?.cancel();
      _finish(item, MSXLogWriteStatus.failed, MSXLogFailure.cleared);
    }
    _pending.clear();
    _waiting.clear();
    _bytes = 0;
    _waitingBytes = 0;
    await idle;
  }

  void resume() {
    _accepting = true;
    _suspended = false;
  }

  /// 关闭不把未落盘数据伪装为成功；保留失败缓冲，当前进程重新初始化时还能重试。
  Future<void> close() async {
    _accepting = false;
    for (final item in _waiting) {
      item.timer?.cancel();
      _finish(item, MSXLogWriteStatus.failed, MSXLogFailure.closed);
    }
    _waiting.clear();
    _waitingBytes = 0;
    await retry();
  }
}
