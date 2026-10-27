import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_version_reminder_store.dart';

void main() {
  final now = DateTime.utc(2026, 10, 16);
  late Map<String, int> values;
  late MSXVersionReminderStore store;

  setUp(() {
    values = {};
    store = MSXVersionReminderStore(
      readInt: (key) => values[key],
      writeInt: (key, value) {
        values[key] = value;
        return true;
      },
    );
  });

  // 以内存键值存储覆盖全新 App 的提醒频率和数据边界，不依赖 MMKV 原生插件。
  test('首次安装没有记录时允许提醒，且不创建空记录', () {
    expect(store.shouldShow(100, now: now), isTrue);
    expect(values, isEmpty);
  });

  test('七天前一毫秒不提醒，达到七天时允许提醒', () {
    store.record(100, now: now);
    expect(
      store.shouldShow(100,
          now: now.add(const Duration(days: 7)).subtract(
                const Duration(milliseconds: 1),
              )),
      isFalse,
    );
    expect(
        store.shouldShow(100, now: now.add(const Duration(days: 7))), isTrue);
  });

  test('目标 build 变化时允许提醒', () {
    store.record(100, now: now);
    expect(store.shouldShow(101, now: now), isTrue);
  });

  test('仅有 build 或时间戳时均视为没有完整记录', () {
    values[MSXVersionReminderStore.buildKey] = 100;
    expect(store.shouldShow(100, now: now), isTrue);
    values.clear();
    values[MSXVersionReminderStore.timestampKey] = now.millisecondsSinceEpoch;
    expect(store.shouldShow(100, now: now), isTrue);
  });

  test('读写仅访问 MSX 两个键，不尝试其他存储键', () {
    final accessedKeys = <String>{};
    final isolatedStore = MSXVersionReminderStore(
      readInt: (key) {
        accessedKeys.add(key);
        return values[key];
      },
      writeInt: (key, value) {
        accessedKeys.add(key);
        values[key] = value;
        return true;
      },
    );
    expect(isolatedStore.shouldShow(101, now: now), isTrue);
    isolatedStore.record(101, now: now);
    expect(accessedKeys, {
      'msx_check_version_last_alert_build',
      'msx_check_version_last_alert_timestamp',
    });
    expect(values.length, 2);
    expect(isolatedStore.shouldShow(101, now: now), isFalse);
  });

  test('系统时间回拨时继续沿用现有间隔判断', () {
    store.record(100, now: now.add(const Duration(days: 1)));
    expect(store.shouldShow(100, now: now), isFalse);
  });

  test('存储写入失败时不伪造已提醒记录', () {
    final unavailableStore = MSXVersionReminderStore(
      readInt: (key) => values[key],
      writeInt: (key, value) => false,
    );
    unavailableStore.record(100, now: now);
    expect(values, isEmpty);
    expect(unavailableStore.shouldShow(100, now: now), isTrue);
  });
}
