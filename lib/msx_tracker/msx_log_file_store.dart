import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

/// 每个事件拥有稳定 ID；持久化重试与归档读取可据此去重，不输出原始秘密字段。
class MSXBufferedLog {
  factory MSXBufferedLog(Map<String, dynamic> event, DateTime timestamp) {
    final id = const Uuid().v4();
    final sanitized = Map<String, dynamic>.from(sanitize(event) as Map);
    sanitized['_log_id'] = id;
    return MSXBufferedLog.encoded(
        id, timestamp, Uint8List.fromList(utf8.encode(jsonEncode(sanitized))));
  }

  MSXBufferedLog.encoded(this.id, this.timestamp, this.bytes);
  final String id;
  final Uint8List bytes;
  final DateTime timestamp;

  /// 统一遮蔽结构化日志中的秘密及身份字段，不让写盘改造扩大既有敏感信息输出。
  static dynamic sanitize(dynamic value) {
    if (value is Map) {
      final sanitized = <String, dynamic>{};
      value.forEach((key, item) {
        final name = key.toString();
        final normalized =
            name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        // Response payloads are omitted at serialization, regardless of the
        // field naming convention used by an event producer.
        if (normalized == 'body' ||
            normalized == 'response' ||
            normalized.contains('responsebody') ||
            normalized.contains('responsedata') ||
            normalized.contains('responsepayload') ||
            normalized.contains('responsecontent') ||
            normalized.contains('responsejson') ||
            normalized.contains('响应正文') ||
            normalized.contains('响应数据') ||
            normalized.contains('响应内容')) {
          return;
        }
        final sensitive = normalized.contains('token') ||
            normalized.contains('password') ||
            normalized.contains('privatekey') ||
            normalized.contains('mnemonic') ||
            normalized.contains('signature') ||
            normalized.contains('apikey') ||
            normalized.contains('secret') ||
            const {
              'authorization',
              'account',
              'key',
              'accesskey',
              'secretkey',
              'accountid',
              'accountname',
              'cookie',
              'setcookie',
              'passphrase',
              'seed',
              'uid',
              'userid',
              'deviceid',
              'email',
              'phone',
              'address',
              'walletaddress'
            }.contains(normalized);
        sanitized[name] = sensitive ? '[REDACTED]' : sanitize(item);
      });
      return sanitized;
    }
    if (value is List) return value.map(sanitize).toList();
    return value;
  }
}

typedef MSXLogAtomicWriter = Future<void> Function(File file, List<int> bytes);

/// 小文件滚动写入，保持 JSON 数组格式，兼容既有读取、压缩和历史 HH.json 文件。
/// 批次由 SQLite 确定，不读取/追加历史 JSON；重试原子覆盖同名批次文件。
/// 256KB 是普通分片目标，不是单条事件的丢弃阈值。清理按 7 天和全局预算执行。
class MSXLogFileStore {
  MSXLogFileStore(
      {required this.onMaintenanceError, MSXLogAtomicWriter? writer})
      : writer = writer ?? atomicWrite;

  static const segmentBytes = 256 * 1024;
  final MSXLogAtomicWriter writer;
  final void Function(Object) onMaintenanceError;

  /// 临时文件完成 flush 后再替换正式文件，失败时原文件仍完整可读。
  /// 写入失败由上层保留未确认批次；不把损坏旧文件当作空数组覆盖。
  static Future<void> atomicWrite(File file, List<int> bytes) async {
    final temporary = File('${file.path}.tmp');
    try {
      await temporary.writeAsBytes(bytes, flush: true);
      await temporary.rename(file.path);
    } catch (error, stackTrace) {
      // 使用 finally 清理会遮蔽原始写入错误，因此清理失败保留临时文件，仍抛原错误。
      try {
        if (await temporary.exists()) await temporary.delete();
      } on FileSystemException {
        // .tmp 不参与正常 JSON 读取，下次写入会覆盖；保留并继续抛出原始失败。
        Error.throwWithStackTrace(error, stackTrace);
      }
      rethrow;
    }
  }

  Future<void> writeBatch(File file, List<int> bytes) async {
    await file.parent.create(recursive: true);
    await writer(file, bytes);
  }

  /// 只清理已确认归档的文件，绝不删除 SQLite 待处理记录或尚未确认的批次。
  /// 首先处理超过 7 天的数据，再按归档时间淘汰最旧文件以满足全局磁盘预算；
  /// 新预算不按小时切割，因此繁忙小时不会单独触发提前删除。
  /// 返回维护后归档字节数，供调度器增量判断压力，不包含 SQLite 占用。
  Future<int> maintain(
      {required Directory root,
      required int maxDiskBytes,
      required int queueDiskBytes,
      required Set<String> protectedPaths,
      DateTime? now}) async {
    final current = now ?? DateTime.now();
    final cutoff = DateTime(current.year, current.month, current.day)
        .subtract(const Duration(days: 7));
    final files = <_ArchiveFile>[];
    var total = queueDiskBytes;
    if (!await root.exists()) return 0;
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      final stat = await entity.stat();
      final relative = p.relative(entity.path, from: root.path);
      final protected = protectedPaths.contains(relative);
      final directory = p.basename(p.dirname(entity.path));
      final parts = RegExp(r'^(\d{4})_(\d{2})_(\d{2})$').firstMatch(directory);
      final date = parts == null
          ? stat.modified
          : DateTime(
              int.parse(parts[1]!), int.parse(parts[2]!), int.parse(parts[3]!));
      if (!protected && date.isBefore(cutoff)) {
        await entity.delete();
      } else {
        total += stat.size;
        if (!protected) {
          files.add(_ArchiveFile(entity, stat.size, stat.modified));
        }
      }
    }
    files.sort((a, b) => a.modified.compareTo(b.modified));
    for (final file in files) {
      if (total <= maxDiskBytes) break;
      await file.file.delete();
      total -= file.size;
    }
    // 队列自身或受保护批次超过预算时报告压力，而不是牺牲未归档事件来伪造达标。
    if (total > maxDiskBytes) {
      onMaintenanceError(StateError('Pending logs exceed disk budget'));
    }
    await for (final entity in root.list(followLinks: false)) {
      if (entity is Directory && await entity.list().isEmpty) {
        await entity.delete();
      }
    }
    return total - queueDiskBytes;
  }
}

class _ArchiveFile {
  _ArchiveFile(this.file, this.size, this.modified);
  final File file;
  final int size;
  final DateTime modified;
}
