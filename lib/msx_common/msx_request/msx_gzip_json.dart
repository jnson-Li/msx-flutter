import 'dart:convert';
import 'dart:io';

/// 响应字节达到该大小才放到后台 isolate 解析。
///
/// 实测 gzip 后约 104KB（解压约 626KB）的目录主线程解析约 4ms，而 isolate 往返约 8ms；
/// 约 292KB（解压约 1.8MB）时主线程约 11ms。低于该阈值直接解析更快，也不依赖
/// 真实 isolate，单测里不会被假时钟卡住。
const int msxGzipJsonIsolateThreshold = 512 * 1024;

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

/// 一次 gzip JSON 请求的分段耗时，用来区分慢在等待服务端、下载还是解压解析。
///
/// 分段含义（均为毫秒，从请求发起开始计时）：
/// - 等待：发起请求到收到第一块响应体，包含连接、TLS、服务端处理；
/// - 下载：第一块响应体到全部字节接收完；
/// - 解析：后台 isolate 解压并 `jsonDecode`，含 isolate 往返；
/// - 总计：到 [finish] 为止的整体耗时，包含业务码解包。
///
/// 只记录路径、状态码、字节数和耗时，不记录查询参数、请求头和响应内容。
class MSXGzipJsonTiming {
  MSXGzipJsonTiming({int Function()? elapsedMs})
      : _elapsedMs = elapsedMs ?? _stopwatchClock();

  final int Function() _elapsedMs;

  int? firstByteMs;
  int? downloadedMs;
  int? decodedMs;
  int? totalMs;

  /// 业务层实际收到的字节数。HTTP/1.1 回退时 dart:io 可能已自动解压，
  /// 此时该值是解压后大小，与线上传输体积不同。
  int? receivedBytes;
  int? statusCode;
  String? contentEncoding;

  static int Function() _stopwatchClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsedMilliseconds;
  }

  /// 每个下载回调都会调用，只有第一次生效。
  void markFirstByte() => firstByteMs ??= _elapsedMs();

  void markDownloaded() => downloadedMs ??= _elapsedMs();

  void markDecoded() => decodedMs ??= _elapsedMs();

  void finish() => totalMs ??= _elapsedMs();

  int? get waitMs => firstByteMs;

  int? get downloadMs {
    final first = firstByteMs;
    final done = downloadedMs;
    if (done == null) return null;
    // 极小响应可能没有进度回调，此时下载段视为 0，整段算作等待。
    return first == null ? 0 : done - first;
  }

  int? get decodeMs {
    final done = downloadedMs;
    final decoded = decodedMs;
    if (done == null || decoded == null) return null;
    return decoded - done;
  }

  /// 失败时最后完成的阶段之后的那一段，用于判断卡在哪里。
  String get failedStage {
    if (downloadedMs == null) return 'request';
    if (decodedMs == null) return 'decode';
    return 'unwrap';
  }

  /// 生成一行日志。[failure] 只输出类型，避免把响应体或服务端消息写进日志。
  String describe(String path, {Object? failure}) {
    String ms(int? value) => value == null ? '--' : '${value}ms';
    final parts = <String>[
      '[gzip-json] path=$path',
      'status=${statusCode ?? '--'}',
      'encoding=${contentEncoding ?? '--'}',
      'bytes=${receivedBytes ?? '--'}',
      'wait=${ms(waitMs)}',
      'download=${ms(downloadMs)}',
      'decode=${ms(decodeMs)}',
      'total=${ms(totalMs)}',
    ];
    if (failure != null) {
      parts
        ..add('failed=$failedStage')
        ..add('error=${failure.runtimeType}');
    }
    return parts.join(' ');
  }
}
