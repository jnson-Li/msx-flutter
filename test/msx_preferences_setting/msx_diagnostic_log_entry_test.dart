import 'dart:ffi';

// MMKV 插件的传递依赖，仅用于隔离原生 FFI，不扩展应用运行时依赖。
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:lifecycle/lifecycle.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_preferences_setting_main.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

// 隔离原生存储和时区初始化，保留真实设置页的创建及构建流程。
class _EmptyMmkv extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() => (_, __) => 0;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() => (_, __, length) {
            length.value = 0;
            return nullptr;
          };

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeBoolFunc() =>
      (_, __, defaultValue) => defaultValue;
}

class _Zone extends MSXTimeZoneSettingController {
  @override
  Future<void> initTimezone() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  MMKVPluginPlatform.instance = _EmptyMmkv();

  setUp(() async {
    await Lokalise.initMock();
    await MSXMMKVUtil.initialize(rootDir: 'diagnostic-entry-test');
    Get.put<MSXTimeZoneSettingController>(_Zone());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => '/tmp/msx-diagnostic-entry-test',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (call) async => call.method == 'check' ? ['none'] : null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (_) async => null,
    );
  });

  tearDown(() async {
    MSXUserBehaviorTracker().setArchiveKeyForTest(null);
    Get.reset();
  });

  // 缺失、长度错误、非十六进制密钥均不提供日志入口；有效密钥仅显示发送入口。
  for (final entry in {
    '缺少密钥': '',
    '密钥长度错误': '0123',
    '密钥格式错误': List.filled(64, 'z').join(),
    '有效密钥': List.filled(64, '1').join(),
  }.entries) {
    testWidgets('设置页${entry.key}时的诊断日志入口', (tester) async {
      final tracker = MSXUserBehaviorTracker();
      tracker.setArchiveKeyForTest(entry.value);
      await tester.pumpWidget(
        ProviderScope(
          child: MSXAppTheme(
            theme: MSXAppThemeData.light(),
            child: MaterialApp(
              navigatorObservers: [LifecycleObserver()],
              locale: const Locale('en'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales,
              home: const MSXPreferencesSettingMain(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('View local diagnostic logs'), findsNothing);
      expect(
        find.text('Send diagnostic logs'),
        tracker.isMemoryOnly ? findsNothing : findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
