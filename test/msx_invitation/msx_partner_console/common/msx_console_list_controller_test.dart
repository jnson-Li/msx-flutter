import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';

class _Request {
  _Request(this.filter, this.page, this.cursor);

  final String filter;
  final int page;
  final String? cursor;
  final Completer<MSXConsolePage<String>> completer = Completer();

  void succeed(
    List<String> items, {
    bool hasMore = false,
    String? nextCursor,
  }) =>
      completer.complete(MSXConsolePage(
        items: items,
        hasMore: hasMore,
        nextCursor: nextCursor,
      ));

  void fail() => completer.completeError(StateError('network'));
}

/// 请求由测试手动完成，便于模拟并发和乱序返回。
class _FakeListController extends MSXConsoleListController<String, String> {
  _FakeListController() : super(defaultFilter: 'all', autoLoad: false);

  final List<_Request> requests = [];

  @override
  Future<MSXConsolePage<String>> fetchPage(
    String filter,
    MSXConsolePageRequest request,
  ) {
    final pending = _Request(filter, request.page, request.cursor);
    requests.add(pending);
    return pending.completer.future;
  }
}

void main() {
  late _FakeListController controller;

  setUp(() => controller = _FakeListController());

  test('首次加载展示加载中，成功后展示内容', () async {
    final future = controller.refreshList();
    expect(controller.status.value, MSXConsoleLoadStatus.loading);

    controller.requests.single.succeed(['a', 'b'], hasMore: true);
    await future;

    expect(controller.status.value, MSXConsoleLoadStatus.content);
    expect(controller.items, ['a', 'b']);
    expect(controller.hasMore.value, isTrue);
    expect(controller.loadedPage, 1);
  });

  test('请求成功但无数据时展示空状态', () async {
    final future = controller.refreshList();
    controller.requests.single.succeed([]);
    await future;
    expect(controller.status.value, MSXConsoleLoadStatus.empty);
  });

  test('请求失败展示错误状态，重试成功后恢复内容', () async {
    var future = controller.refreshList();
    controller.requests.single.fail();
    await future;
    expect(controller.status.value, MSXConsoleLoadStatus.error);

    future = controller.refreshList();
    expect(controller.status.value, MSXConsoleLoadStatus.loading);
    controller.requests.last.succeed(['a']);
    await future;
    expect(controller.status.value, MSXConsoleLoadStatus.content);
  });

  test('加载更多会追加下一页，没有更多后不再请求', () async {
    var future = controller.refreshList();
    controller.requests.last.succeed(['a'], hasMore: true);
    await future;

    future = controller.loadMore();
    expect(controller.loadingMore.value, isTrue);
    expect(controller.requests.last.page, 2);
    controller.requests.last.succeed(['b']);
    await future;

    expect(controller.items, ['a', 'b']);
    expect(controller.hasMore.value, isFalse);
    expect(controller.loadingMore.value, isFalse);

    await controller.loadMore();
    expect(controller.requests.length, 2);
  });

  test('游标分页：加载更多带上一页游标，刷新或筛选后从第一页重新开始', () async {
    var future = controller.refreshList();
    expect(controller.requests.last.cursor, isNull);
    controller.requests.last.succeed(['a'], hasMore: true, nextCursor: '101');
    await future;

    future = controller.loadMore();
    expect(controller.requests.last.page, 2);
    expect(controller.requests.last.cursor, '101');
    controller.requests.last.succeed(['b'], hasMore: true, nextCursor: '102');
    await future;

    future = controller.loadMore();
    expect(controller.requests.last.cursor, '102');
    controller.requests.last.succeed(['c']);
    await future;

    future = controller.applyFilter('new');
    expect(controller.requests.last.page, 1);
    expect(controller.requests.last.cursor, isNull);
    controller.requests.last.succeed(['x'], hasMore: true, nextCursor: '201');
    await future;

    future = controller.loadMore();
    expect(controller.requests.last.cursor, '201');
    controller.requests.last.succeed([]);
    await future;
  });

  test('加载更多进行中时重复触发只发一次请求', () async {
    final future = controller.refreshList();
    controller.requests.last.succeed(['a'], hasMore: true);
    await future;

    controller.loadMore();
    controller.loadMore();
    expect(controller.requests.length, 2);
  });

  test('加载下一页失败后触底不再自动请求，手动重试成功后恢复', () async {
    var future = controller.refreshList();
    controller.requests.last.succeed(['a'], hasMore: true);
    await future;

    future = controller.loadMoreOnScroll();
    controller.requests.last.fail();
    await future;
    expect(controller.loadMoreFailed.value, isTrue);
    expect(controller.loadingMore.value, isFalse);
    expect(controller.hasMore.value, isTrue);
    expect(controller.items, ['a']);

    await controller.loadMoreOnScroll();
    expect(controller.requests.length, 2);

    future = controller.loadMore();
    expect(controller.loadMoreFailed.value, isFalse);
    expect(controller.requests.last.page, 2);
    controller.requests.last.succeed(['b'], hasMore: true);
    await future;
    expect(controller.items, ['a', 'b']);
    expect(controller.loadMoreFailed.value, isFalse);

    future = controller.loadMoreOnScroll();
    expect(controller.requests.last.page, 3);
    controller.requests.last.succeed(['c']);
    await future;
    expect(controller.items, ['a', 'b', 'c']);
  });

  test('刷新列表会清除加载下一页的失败状态', () async {
    var future = controller.refreshList();
    controller.requests.last.succeed(['a'], hasMore: true);
    await future;
    future = controller.loadMore();
    controller.requests.last.fail();
    await future;
    expect(controller.loadMoreFailed.value, isTrue);

    future = controller.refreshList();
    expect(controller.loadMoreFailed.value, isFalse);
    controller.requests.last.succeed(['a2'], hasMore: true);
    await future;

    future = controller.loadMoreOnScroll();
    expect(controller.requests.last.page, 2);
    controller.requests.last.succeed(['b2']);
    await future;
    expect(controller.items, ['a2', 'b2']);
  });

  test('下拉刷新期间保留旧列表，不切回加载中', () async {
    var future = controller.refreshList();
    controller.requests.last.succeed(['a']);
    await future;

    future = controller.refreshList();
    expect(controller.status.value, MSXConsoleLoadStatus.content);
    expect(controller.items, ['a']);
    controller.requests.last.succeed(['a2']);
    await future;
    expect(controller.items, ['a2']);
  });

  test('筛选条件变化时旧请求的慢结果被丢弃', () async {
    final first = controller.applyFilter('uid=1');
    final second = controller.applyFilter('uid=2');
    expect(controller.requests.map((r) => r.filter), ['uid=1', 'uid=2']);

    controller.requests[1].succeed(['new']);
    await second;
    controller.requests[0].succeed(['old']);
    await first;

    expect(controller.filter.value, 'uid=2');
    expect(controller.items, ['new']);
  });

  test('加载更多期间切换筛选，旧的下一页不会拼到新列表', () async {
    var future = controller.refreshList();
    controller.requests.last.succeed(['a'], hasMore: true);
    await future;

    final more = controller.loadMore();
    final filtered = controller.applyFilter('uid=9');
    controller.requests.last.succeed(['x']);
    await filtered;
    controller.requests[1].succeed(['b']);
    await more;

    expect(controller.items, ['x']);
    expect(controller.loadedPage, 1);
  });

  test('重置筛选回到默认条件并清空旧列表', () async {
    var future = controller.applyFilter('uid=1');
    controller.requests.last.succeed(['a']);
    await future;

    future = controller.resetFilter();
    expect(controller.filter.value, 'all');
    expect(controller.items, isEmpty);
    expect(controller.status.value, MSXConsoleLoadStatus.loading);
    controller.requests.last.succeed(['b']);
    await future;
    expect(controller.items, ['b']);
  });

  test('页面关闭后返回的结果被丢弃', () async {
    final future = controller.refreshList();
    controller.onClose();
    controller.requests.last.succeed(['late']);
    await future;
    expect(controller.items, isEmpty);
  });
}
