import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('iOS 27 起采用可调整窗口，保留旧系统全屏配置与启动屏', () async {
    // 读取实际原生配置；Dart 宽屏测试无法检测系统先把整个 Flutter 窗口缩在中间。
    final result = await Process.run('plutil', [
      '-convert',
      'json',
      '-o',
      '-',
      'ios/MSX/Info.plist',
    ]);
    expect(result.exitCode, 0, reason: 'iOS App plist must be readable');
    final config = jsonDecode(result.stdout as String) as Map;
    expect(config['UIRequiresFullScreenIgnoredStartingWithVersion'], '27.0',
        reason:
            'Duo must give Flutter the inner display instead of a scaled portrait window');
    expect(config['UIRequiresFullScreen'], isTrue,
        reason: 'Preserve the existing behavior on older OS versions');
    expect(config['UILaunchStoryboardName'], 'Storyboard.storyboard');
    expect(config['UIApplicationSceneManifest'], isA<Map>());
  });
}
