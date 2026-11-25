// 原生配置/方向检查依赖 macOS 的 Xcode 和 plutil；默认跨平台单测不调用这些工具。
// macOS 显式运行：fvm flutter test test/tool/ios_duo_orientation_test.dart
@TestOn('mac-os')
library ios_duo_orientation_test;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('内屏regular方向策略覆盖宽高组合，普通手机保持原竖屏分支', () async {
    final source = File('ios/MSX/AppDelegate.swift').readAsStringSync();
    final start = source.indexOf('enum MSXAdaptiveWindowOrientation {');
    final end = source.indexOf('\n}\n', start) + 3;
    expect(start, greaterThanOrEqualTo(0));
    final directory =
        Directory.systemTemp.createTempSync('msx-duo-orientation-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final script = File('${directory.path}/policy.swift');
    script.writeAsStringSync('''
${source.substring(start, end)}
for width in [false, true] {
    for height in [false, true] {
        precondition(MSXAdaptiveWindowOrientation.allowsAdaptiveRotation(isRegularWidth: width, isRegularHeight: height) == (width && height))
    }
}
print("orientation-policy-passed")
''');
    final result = await Process.run('xcrun', [
      'swift',
      '-module-cache-path',
      '${directory.path}/cache',
      script.path
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    expect(result.stdout, contains('orientation-policy-passed'));
    final method = source.substring(
        source.indexOf(
            'override func application(_ application: UIApplication, supportedInterfaceOrientationsFor'),
        source.indexOf('override func applicationDidBecomeActive'));
    expect(method.indexOf('if self.allowRotation'),
        lessThan(method.indexOf('allowsAdaptiveRotation')));
    expect(method, contains('#available(iOS 27.0, *)'));
    expect(method, contains('return .allButUpsideDown'));
    expect(method.trim(),
        endsWith('return UIInterfaceOrientationMask.portrait\n    }'));
  });

  test('场景尺寸或尺寸类别变化会重新评估方向，Swift文件语法检查通过', () async {
    final source = File('ios/MSX/SceneDelegate.swift').readAsStringSync();
    expect(
        source,
        contains(
            'previousCoordinateSpace.bounds.size != windowScene.coordinateSpace.bounds.size'));
    expect(
        source,
        contains(
            'previousTraitCollection.horizontalSizeClass != windowScene.traitCollection.horizontalSizeClass'));
    expect(
        source,
        contains(
            'previousTraitCollection.verticalSizeClass != windowScene.traitCollection.verticalSizeClass'));
    expect(
        source, contains('setNeedsUpdateOfSupportedInterfaceOrientations()'));
    final result = await Process.run('xcrun', [
      'swiftc',
      '-frontend',
      '-parse',
      'ios/MSX/AppDelegate.swift',
      'ios/MSX/SceneDelegate.swift'
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
  });

  for (final plist in ['Info.plist', 'Info-Store.plist']) {
    test('$plist 声明竖屏和左右横屏，保留版本化全屏兼容', () async {
      final result = await Process.run(
          'plutil', ['-convert', 'json', '-o', '-', 'ios/MSX/$plist']);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      final config = jsonDecode(result.stdout as String) as Map;
      expect(config['UIRequiresFullScreen'], isTrue);
      expect(
        config['UIRequiresFullScreenIgnoredStartingWithVersion'],
        '27.0',
      );
      expect(
        config['UISupportedInterfaceOrientations'],
        containsAll([
          'UIInterfaceOrientationPortrait',
          'UIInterfaceOrientationLandscapeLeft',
          'UIInterfaceOrientationLandscapeRight',
        ]),
      );
    });
  }
}
