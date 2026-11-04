import 'dart:convert';
import 'dart:io';

/// 把响应字节解析成 JSON。以 gzip 魔数开头时先解压，否则按原文解析，
/// 底层已经自动解压过的响应不会被二次解压。
///
/// 空响应、损坏或截断的 gzip、非法 JSON 都抛 [FormatException]，
/// 与普通 GET 解析空 body 的失败类型一致。
///
/// 顶层函数，供 `compute` 在后台 isolate 中执行，避免大 JSON 卡主线程。
dynamic msxDecodeJsonBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('响应体为空');
  }
  final isGzip = bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
  final raw = isGzip ? gzip.decode(bytes) : bytes;
  return jsonDecode(utf8.decode(raw));
}
