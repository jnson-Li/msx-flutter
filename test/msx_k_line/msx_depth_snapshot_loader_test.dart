import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_snapshot_loader.dart';

void main() {
  // 用 Completer 控制 REST 返回顺序，假时钟控制超时和延迟，无外部网络依赖。
  testWidgets('高频刷新只补偿一次，旧请求结果不可回写', (tester) async {
    final requests = <Completer<int?>>[];
    final received = <int>[];
    final loader = MSXDepthSnapshotLoader<int>(
      load: () {
        final request = Completer<int?>();
        requests.add(request);
        return request.future;
      },
      onData: received.add,
      onError: (_) => fail('不应产生错误'),
    );
    loader.start();
    for (var i = 0; i < 100; i++) {
      loader.refresh();
    }
    expect(requests.length, 1);
    requests.first.complete(1);
    await tester.pump();
    expect(received, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(requests.length, 2);
    requests.last.complete(2);
    await tester.pump();
    expect(received, [2]);
    loader.stop();
    await tester.pump(const Duration(seconds: 11));
    expect(requests.length, 2);
  });

  testWidgets('请求超时后延迟补偿，迟到的旧响应不能发布', (tester) async {
    final requests = <Completer<int?>>[];
    final errors = <Object>[];
    final received = <int>[];
    final loader = MSXDepthSnapshotLoader<int>(
      load: () {
        final request = Completer<int?>();
        requests.add(request);
        return request.future;
      },
      onData: received.add,
      onError: errors.add,
    );
    loader.start();
    await tester.pump(const Duration(seconds: 10));
    expect(errors.single, isA<TimeoutException>());
    expect(requests.length, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(requests.length, 2);
    requests.first.complete(1);
    requests.last.complete(2);
    await tester.pump();
    expect(received, [2]);
    loader.stop();
  });

  testWidgets('停止并重启后旧响应失效，停止时取消补偿计时器', (tester) async {
    final requests = <Completer<int?>>[];
    final received = <int>[];
    final loader = MSXDepthSnapshotLoader<int>(
      load: () {
        final request = Completer<int?>();
        requests.add(request);
        return request.future;
      },
      onData: received.add,
      onError: (_) => fail('不应产生错误'),
    );
    loader.start();
    loader.stop();
    loader.start();
    requests.first.complete(1);
    await tester.pump();
    expect(received, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    requests.last.complete(2);
    await tester.pump();
    expect(received, [2]);
    loader.refresh();
    loader.stop();
    await tester.pump(const Duration(seconds: 11));
    expect(requests.length, 2);
  });

  testWidgets('空快照及异常均延迟重试，停止后不再请求', (tester) async {
    var calls = 0;
    final errors = <Object>[];
    final loader = MSXDepthSnapshotLoader<int>(
      load: () async {
        calls++;
        if (calls == 1) return null;
        throw StateError('mock request failure');
      },
      onData: (_) => fail('不应发布快照'),
      onError: errors.add,
    );
    loader.start();
    await tester.pump();
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 999));
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, 2);
    expect(errors.single, isA<StateError>());
    loader.stop();
    await tester.pump(const Duration(seconds: 11));
    expect(calls, 2);
  });
}
