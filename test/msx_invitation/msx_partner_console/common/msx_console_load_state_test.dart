import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';

void main() {
  group('展示状态', () {
    test('有数据为 content，没有数据为 empty', () {
      expect(MSXConsoleLoadStatus.fromCount(3), MSXConsoleLoadStatus.content);
      expect(MSXConsoleLoadStatus.fromCount(0), MSXConsoleLoadStatus.empty);
    });
  });

  group('请求序号守卫', () {
    test('只有最后一次请求被视为最新', () {
      final guard = MSXConsoleRequestGuard();
      final first = guard.next();
      final second = guard.next();
      expect(guard.isLatest(first), isFalse);
      expect(guard.isLatest(second), isTrue);
    });

    test('作废后进行中的请求都不再是最新', () {
      final guard = MSXConsoleRequestGuard();
      final id = guard.next();
      guard.invalidate();
      expect(guard.isLatest(id), isFalse);
    });
  });

  group('Mock 分页', () {
    final all = List.generate(25, (i) => i);

    test('按页切分并标记是否还有下一页', () {
      final first = MSXConsoleMock.paginate(all, page: 1, pageSize: 10);
      expect(first.items, List.generate(10, (i) => i));
      expect(first.hasMore, isTrue);

      final last = MSXConsoleMock.paginate(all, page: 3, pageSize: 10);
      expect(last.items, [20, 21, 22, 23, 24]);
      expect(last.hasMore, isFalse);
    });

    test('超出范围、非法页码和 empty 场景返回空页', () {
      expect(
          MSXConsoleMock.paginate(all, page: 4, pageSize: 10).items, isEmpty);
      expect(
          MSXConsoleMock.paginate(all, page: 0, pageSize: 10).items, isEmpty);
      final empty = MSXConsoleMock.paginate(
        all,
        page: 1,
        pageSize: 10,
        scenario: MSXConsoleMockScenario.empty,
      );
      expect(empty.items, isEmpty);
      expect(empty.hasMore, isFalse);
    });
  });

  group('Mock 响应', () {
    setUp(() => MSXConsoleMock.latency = Duration.zero);

    test('normal 场景返回构造结果', () async {
      expect(await MSXConsoleMock.respond(() => 42), 42);
    });

    test('error 场景抛出 Mock 异常', () async {
      expect(
        () => MSXConsoleMock.respond(
          () => 42,
          scenario: MSXConsoleMockScenario.error,
        ),
        throwsA(isA<MSXConsoleMockException>()),
      );
    });
  });
}
