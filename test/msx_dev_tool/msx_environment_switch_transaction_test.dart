import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_env_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('msx/environment');
  const pendingKey = 'msx_pending_environment_switch';
  const activeKey = 'msx_active_environment';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Map<String, String> disk;
  late Map<String, Object> native;
  late List<String> calls;
  late bool saveNative;
  late bool cleanupFails;

  MSXEnvironmentSwitchTransaction open() => MSXEnvironmentSwitchTransaction(
        channel: channel,
        read: (key) => disk[key],
        write: (key, value) {
          disk[key] = value;
          return true;
        },
        remove: (key) {
          disk.remove(key);
          return true;
        },
        sync: () => calls.add('sync'),
        clearData: () async {
          calls.add('clear');
          if (cleanupFails) throw StateError('cleanup failed');
        },
      );

  setUp(() {
    MSXEnvironmentSwitchGate.blocked = false;
    disk = {activeKey: 'prd'};
    calls = [];
    saveNative = true;
    cleanupFails = false;
    native = {
      'processId': 'first',
      'environment': 'prd',
      'package': 'fixture',
      'canSwitch': true,
    };
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getState':
          return native;
        case 'stage':
          expect(MSXEnvironmentSwitchGate.blocked, isTrue);
          expect(disk[pendingKey], isNotNull);
          calls.add('stage:${call.arguments}');
          return saveNative;
        default:
          throw StateError('Unexpected native method');
      }
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    MSXEnvironmentSwitchGate.blocked = false;
  });

  test('不允许切换时不写事务、不清理缓存、不阻断业务', () async {
    native['canSwitch'] = false;
    await expectLater(open().stage(MSXEnv.test), throwsStateError);
    expect(disk, {activeKey: 'prd'});
    expect(calls, isEmpty);
    expect(MSXEnvironmentSwitchGate.blocked, isFalse);
  });

  test('原生保存失败保留事务，同一进程不能恢复业务', () async {
    saveNative = false;
    final transaction = open();
    await expectLater(transaction.stage(MSXEnv.test), throwsStateError);
    expect(jsonDecode(disk[pendingKey]!)['to'], 'test');
    expect(calls, ['sync', 'stage:test']);
    await expectLater(
      transaction.completeStartup(MSXEnv.prd),
      throwsA(isA<MSXEnvironmentRestartRequired>()),
    );
    expect(MSXEnvironmentSwitchGate.blocked, isTrue);
    expect(disk[activeKey], 'prd');
  });

  test('新进程补写原生目标后仍需重启，目标进程清理成功才提交', () async {
    saveNative = false;
    await expectLater(open().stage(MSXEnv.test), throwsStateError);

    native['processId'] = 'recovery';
    MSXEnvironmentSwitchGate.blocked = false;
    await expectLater(open().completeStartup(MSXEnv.prd), throwsStateError);
    expect(MSXEnvironmentSwitchGate.blocked, isTrue);
    expect(disk[activeKey], 'prd');
    expect(disk[pendingKey], isNotNull);
    expect(calls, isNot(contains('clear')));

    saveNative = true;
    MSXEnvironmentSwitchGate.blocked = false;
    await expectLater(
      open().completeStartup(MSXEnv.prd),
      throwsA(isA<MSXEnvironmentRestartRequired>()),
    );
    expect(disk[pendingKey], isNotNull);
    expect(MSXEnvironmentSwitchGate.blocked, isTrue);

    native['processId'] = 'target';
    native['environment'] = 'test';
    MSXEnvironmentSwitchGate.blocked = false;
    cleanupFails = true;
    await expectLater(open().completeStartup(MSXEnv.test), throwsStateError);
    expect(disk[activeKey], 'prd');
    expect(disk[pendingKey], isNotNull);

    cleanupFails = false;
    await open().completeStartup(MSXEnv.test);
    expect(disk[activeKey], 'test');
    expect(disk['jc_env'], 'test');
    expect(disk[pendingKey], isNull);
    expect(calls.sublist(calls.length - 2), ['clear', 'sync']);
    expect(MSXEnvironmentSwitchGate.blocked, isFalse);
  });
}
