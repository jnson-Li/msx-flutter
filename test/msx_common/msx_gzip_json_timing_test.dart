import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_gzip_json.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 按预设状态码和字节返回，用来驱动 [MSXRequest.getGzipJson] 的计时回调。
class _BytesAdapter implements HttpClientAdapter {
  _BytesAdapter(this.body, {this.statusCode = 200});

  final List<int> body;
  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromBytes(body, statusCode, headers: {
      'content-encoding': ['gzip'],
      'content-type': ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

const _path = '/ex/spot/market/public/symbol';

const _payload = {
  'biz': 'spot',
  'code': 200,
  'msg': 'SUCCESS',
  'data': {'version': 'v1', 'symbols': <dynamic>[]},
};

List<int> _gzipJson(Object value) =>
    gzip.encode(utf8.encode(jsonEncode(value)));

MSXRequest _request(HttpClientAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  return MSXRequest.forTesting(dio, host: 'example.invalid');
}

/// 用可控时钟按顺序返回给定毫秒值，使分段耗时可以精确断言。
MSXGzipJsonTiming _timingWithClock(List<int> ticks) {
  final queue = List<int>.of(ticks);
  return MSXGzipJsonTiming(elapsedMs: () => queue.removeAt(0));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MSXGzipJsonTiming 分段计算', () {
    test('等待、下载、解析、总计分别按相邻节点相减', () {
      // 依次：首字节 1800、下载完成 2300、解析完成 2500、结束 2510。
      final timing = _timingWithClock([1800, 2300, 2500, 2510])
        ..markFirstByte()
        ..markDownloaded()
        ..markDecoded()
        ..finish();

      expect(timing.waitMs, 1800);
      expect(timing.downloadMs, 500);
      expect(timing.decodeMs, 200);
      expect(timing.totalMs, 2510);
    });

    test('首字节只记录第一次，后续进度回调不会覆盖', () {
      final timing = _timingWithClock([100])
        ..markFirstByte()
        ..markFirstByte()
        ..markFirstByte();

      expect(timing.firstByteMs, 100);
    });

    test('没有进度回调时下载段为 0，整段算作等待', () {
      final timing = _timingWithClock([900, 950])
        ..markDownloaded()
        ..markDecoded();

      expect(timing.waitMs, isNull);
      expect(timing.downloadMs, 0);
      expect(timing.decodeMs, 50);
    });

    test('未走到的阶段保持为空，不输出 0 误导排查', () {
      final timing = _timingWithClock([1200, 1210])
        ..markFirstByte()
        ..finish();

      expect(timing.downloadMs, isNull);
      expect(timing.decodeMs, isNull);
      expect(timing.failedStage, 'request');
    });

    test('失败阶段按最后完成的节点判断', () {
      final downloaded = _timingWithClock([10, 20])
        ..markFirstByte()
        ..markDownloaded();
      final decoded = _timingWithClock([10, 20, 30])
        ..markFirstByte()
        ..markDownloaded()
        ..markDecoded();

      expect(downloaded.failedStage, 'decode');
      expect(decoded.failedStage, 'unwrap');
    });
  });

  group('MSXGzipJsonTiming 日志内容', () {
    test('成功日志包含各段耗时、状态码、编码和字节数', () {
      final timing = _timingWithClock([1800, 2300, 2500, 2510])
        ..statusCode = 200
        ..contentEncoding = 'gzip'
        ..receivedBytes = 295065
        ..markFirstByte()
        ..markDownloaded()
        ..markDecoded()
        ..finish();

      expect(
        timing.describe(_path),
        '[gzip-json] path=$_path status=200 encoding=gzip bytes=295065 '
        'wait=1800ms download=500ms decode=200ms total=2510ms',
      );
    });

    test('失败日志只带阶段和异常类型，不含异常消息或响应内容', () {
      final timing = _timingWithClock([800, 3000, 3010])
        ..statusCode = 200
        ..markFirstByte()
        ..markDownloaded()
        ..finish();

      final line = timing.describe(
        _path,
        failure: const FormatException('secret-body-content'),
      );

      expect(line, contains('failed=decode'));
      expect(line, contains('error=FormatException'));
      expect(line, contains('decode=--'));
      expect(line, isNot(contains('secret-body-content')));
    });

    test('日志不包含查询参数', () {
      final timing = _timingWithClock([1]);
      timing.finish();

      expect(timing.describe(_path), isNot(contains('assetType')));
      expect(timing.describe(_path), isNot(contains('?')));
    });
  });

  group('MSXRequest.getGzipJson 分段计时回调', () {
    test('成功时回调包含完整分段，且返回值不变', () async {
      final body = _gzipJson(_payload);
      MSXGzipJsonTiming? captured;

      final result = await _request(_BytesAdapter(body)).getGzipJson(
        path: _path,
        queryParameters: const {'assetType': 1},
        onTiming: (timing) => captured = timing,
      );

      expect(result, _payload['data']);
      expect(captured, isNotNull);
      expect(captured!.statusCode, 200);
      expect(captured!.contentEncoding, 'gzip');
      expect(captured!.receivedBytes, body.length);
      expect(captured!.firstByteMs, isNotNull);
      expect(captured!.downloadedMs, isNotNull);
      expect(captured!.decodedMs, isNotNull);
      expect(captured!.totalMs, isNotNull);
      expect(captured!.totalMs!, greaterThanOrEqualTo(captured!.decodedMs!));
      expect(
          captured!.decodedMs!, greaterThanOrEqualTo(captured!.downloadedMs!));
    });

    test('响应体解析失败时仍回调，并停在解析阶段', () async {
      MSXGzipJsonTiming? captured;

      await expectLater(
        _request(_BytesAdapter(utf8.encode('{"code":200,'))).getGzipJson(
          path: _path,
          onTiming: (timing) => captured = timing,
        ),
        throwsA(isA<FormatException>()),
      );

      expect(captured, isNotNull);
      expect(captured!.downloadedMs, isNotNull);
      expect(captured!.decodedMs, isNull);
      expect(captured!.totalMs, isNotNull);
      expect(captured!.failedStage, 'decode');
    });

    test('回调自己抛错时不改变成功结果', () async {
      final result =
          await _request(_BytesAdapter(_gzipJson(_payload))).getGzipJson(
        path: _path,
        onTiming: (_) => throw StateError('callback boom'),
      );

      // 计时回调只是额外采集，它的失败不能让一次成功的请求变成失败。
      expect(result, _payload['data']);
    });

    test('回调自己抛错时不覆盖请求的原始异常', () async {
      await expectLater(
        _request(_BytesAdapter(utf8.encode('{"code":200,'))).getGzipJson(
          path: _path,
          onTiming: (_) => throw StateError('callback boom'),
        ),
        // 原始的解析失败必须原样抛出，而不是被回调的 StateError 盖掉。
        throwsA(isA<FormatException>()),
      );
    });

    test('HTTP 5xx 时回调记录状态码，并停在请求阶段', () async {
      MSXGzipJsonTiming? captured;

      await expectLater(
        _request(_BytesAdapter(_gzipJson({'code': 500}), statusCode: 500))
            .getGzipJson(
          path: _path,
          onTiming: (timing) => captured = timing,
        ),
        throwsA(isA<DioException>()),
      );

      expect(captured, isNotNull);
      expect(captured!.statusCode, 500);
      expect(captured!.downloadedMs, isNull);
      expect(captured!.totalMs, isNotNull);
      expect(captured!.failedStage, 'request');
    });
  });
}
