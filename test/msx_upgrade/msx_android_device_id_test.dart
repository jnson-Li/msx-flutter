import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  final uuidV4Pattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  setUp(resetCachedAndroidDeviceIdForTesting);
  tearDown(resetCachedAndroidDeviceIdForTesting);

  test('首次启动无缓存时生成安装级 UUID v4 并持久化，同进程复用缓存值', () {
    final storage = <String, String>{};
    var generateCount = 0;

    final first = resolveAndroidDeviceId(
      readStorage: (key) => storage[key],
      writeStorage: (key, value) {
        storage[key] = value;
        return true;
      },
      generateUuid: () {
        generateCount++;
        return '11111111-1111-4111-8111-11111111111$generateCount';
      },
    );

    expect(first, matches(uuidV4Pattern));
    expect(storage[MSXMmkvKeyConstants.kAndroidDeviceIdKey], first);
    expect(generateCount, 1);

    final second = resolveAndroidDeviceId(
      readStorage: (_) => throw StateError('should not read cache again'),
      writeStorage: (_, __) => throw StateError('should not write again'),
      generateUuid: () {
        generateCount++;
        return '22222222-2222-4222-8222-222222222222';
      },
    );

    expect(second, first);
    expect(generateCount, 1);
  });

  test('冷重启后优先读取已持久化的设备标识且不重新生成', () {
    final storage = <String, String>{
      MSXMmkvKeyConstants.kAndroidDeviceIdKey: 'persisted-install-id-001',
    };
    var wrote = false;
    var generated = false;

    final resolved = resolveAndroidDeviceId(
      readStorage: (key) => storage[key],
      writeStorage: (_, __) {
        wrote = true;
        return true;
      },
      generateUuid: () {
        generated = true;
        return 'should-not-use';
      },
    );

    expect(resolved, 'persisted-install-id-001');
    expect(wrote, isFalse);
    expect(generated, isFalse);
  });

  test('仅包含空白字符的旧存储值视为空并重新生成合法 UUID', () {
    final storage = <String, String>{
      MSXMmkvKeyConstants.kAndroidDeviceIdKey: '   ',
    };

    final resolved = resolveAndroidDeviceId(
      readStorage: (key) => storage[key],
      writeStorage: (key, value) {
        storage[key] = value;
        return true;
      },
    );

    expect(resolved, matches(uuidV4Pattern));
    expect(storage[MSXMmkvKeyConstants.kAndroidDeviceIdKey], resolved);
  });

  test('两个独立安装实例生成互不相同的设备标识', () {
    final deviceA = resolveAndroidDeviceId(
      readStorage: (_) => null,
      writeStorage: (_, __) => true,
    );

    resetCachedAndroidDeviceIdForTesting();

    final deviceB = resolveAndroidDeviceId(
      readStorage: (_) => null,
      writeStorage: (_, __) => true,
    );

    expect(deviceA, matches(uuidV4Pattern));
    expect(deviceB, matches(uuidV4Pattern));
    expect(deviceA, isNot(deviceB));
  });

  test('存储读写异常时不抛出并在恢复后继续持久化', () {
    final storage = <String, String>{};
    var generateCalls = 0;

    final inMemoryFallback = resolveAndroidDeviceId(
      readStorage: (_) => throw StateError('read failed'),
      writeStorage: (_, __) => throw StateError('write failed'),
      generateUuid: () {
        generateCalls++;
        return 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      },
    );

    expect(inMemoryFallback, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
    expect(generateCalls, 1);

    final recovered = resolveAndroidDeviceId(
      readStorage: (key) => storage[key],
      writeStorage: (key, value) {
        storage[key] = value;
        return true;
      },
      generateUuid: () {
        generateCalls++;
        return 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
      },
    );

    expect(recovered, 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
    expect(storage[MSXMmkvKeyConstants.kAndroidDeviceIdKey], recovered);
    expect(generateCalls, 1);
  });

  test('MMKV 未初始化时调用默认存储实现不抛异常且进程内返回稳定 UUID', () {
    final first = resolveAndroidDeviceId();
    final second = resolveAndroidDeviceId();

    expect(first, matches(uuidV4Pattern));
    expect(second, first);
  });
}
