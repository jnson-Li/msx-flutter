import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 钱包退役后必须同时解除 Flutter 插件与宿主原生依赖，避免插件删除后
  // 遗留的旧版 AAR 仍进入所有 flavor 的运行时依赖并触发 GitHub 下载。
  test('Android 不再声明已退役的钱包插件或 Trust Wallet 原生依赖', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(RegExp(r'^\s*wallet_core\s*:', multiLine: true).hasMatch(pubspec),
        isFalse);
    final lockfile = File('pubspec.lock').readAsStringSync();
    expect(RegExp(r'^\s*wallet_core\s*:', multiLine: true).hasMatch(lockfile),
        isFalse);

    final gradleFiles = Directory('android')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) =>
            file.path.endsWith('.gradle') || file.path.endsWith('.gradle.kts'));
    for (final file in gradleFiles) {
      final source = file.readAsStringSync();
      expect(source.contains('com.trustwallet:wallet-core'), isFalse,
          reason: file.path);
    }
  });

  test('Android 构建不再配置钱包专属 GitHub 仓库或凭据', () {
    final root = File('android/build.gradle.kts').readAsStringSync();
    for (final retiredSetting in [
      'maven.pkg.github.com/trustwallet/wallet-core',
      'githubUser',
      'githubToken',
      'gpr_user',
      'gpr_key',
      'gpr.user',
      'gpr.key',
      'GITHUB_USER',
      'GITHUB_TOKEN',
    ]) {
      expect(root.contains(retiredSetting), isFalse, reason: retiredSetting);
    }
    // 清理只针对钱包仓库，保留其他原生插件的正常依赖入口。
    expect(root, contains('google()'));
    expect(root, contains('mavenCentral()'));
  });

  test('Android 原生源码和混淆规则不再引用 Trust Wallet', () {
    final nativeSources = Directory('android/app/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
            (file) => file.path.endsWith('.java') || file.path.endsWith('.kt'));
    final walletReference =
        RegExp(r'com\.trustwallet|wallet\.core\.(jni|java)');
    for (final file in nativeSources) {
      expect(walletReference.hasMatch(file.readAsStringSync()), isFalse,
          reason: file.path);
    }
    expect(
        walletReference.hasMatch(
            File('android/app/proguard-rules.pro').readAsStringSync()),
        isFalse);
  });
}
