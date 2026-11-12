import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_flash_controller.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_section_controller.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_day_grouping.dart';

/// 生成第 [page] 页的文章或快讯数据，共 [total] 条，每页 20 条
Map<String, dynamic> _page(int page, {int total = 45}) {
  final start = (page - 1) * 20;
  final count = (total - start).clamp(0, 20);
  return {
    'list': [
      for (var i = 0; i < count; i++)
        {'article_id': start + i + 1, 'title': 'T${start + i + 1}'},
    ],
    'count': total,
    'pageIndex': page,
    'pageSize': 20,
  };
}

void main() {
  group('MSXNewsPointSectionController paging', () {
    late List<Map?> requests;
    late FutureOr<dynamic> Function(Map data) handler;

    MSXNewsPointSectionController build({String classKey = 'k6'}) {
      requests = [];
      return MSXNewsPointSectionController(
        classKey: classKey,
        config: const MSXNewsPointSectionConfig(groupedByDate: true),
        repository: MSXNewsPointRepository(
          requestExecutor: ({required path, data, apiErrorHandler}) async {
            requests.add(data as Map?);
            return handler(data as Map);
          },
        ),
      );
    }

    setUp(() => handler = (data) => _page(data['pageIndex'] as int));

    test('loads first page then appends until no more', () async {
      final controller = build();
      await controller.reload();
      expect(
          requests.single, {'class_key': 'k6', 'pageIndex': 1, 'pageSize': 20});
      expect(controller.items.length, 20);
      expect(controller.hasMore.value, isTrue);
      expect(controller.config.groupedByDate, isTrue);

      await controller.loadMore();
      await controller.loadMore();
      expect(controller.items.length, 45);
      expect(controller.hasMore.value, isFalse);

      await controller.loadMore();
      expect(requests.length, 3, reason: '没有更多时不再请求');
    });

    test('empty class key enters error without request', () async {
      final controller = build(classKey: ' ');
      await controller.reload();
      expect(controller.isError.value, isTrue);
      expect(controller.isLoading.value, isFalse);
      expect(requests, isEmpty);
    });

    test('featured mode loads selected articles without pagination',
        () async {
      final selectedRequests = <Map?>[];
      final controller = MSXNewsPointSectionController(
        classKey: '',
        isFeatured: true,
        repository: MSXNewsPointRepository(
          requestExecutor: ({required path, data, apiErrorHandler}) async {
            selectedRequests.add(data as Map?);
            return {
              'list': [
                {'article_id': 1, 'title': 'F1'},
                {'article_id': 2, 'title': 'F2'},
              ],
            };
          },
        ),
      );
      await controller.reload();
      expect(controller.isError.value, isFalse);
      expect(controller.items.map((e) => e.title), ['F1', 'F2']);
      expect(controller.hasMore.value, isFalse);
      // 精选接口无分页参数，只传 size
      expect(selectedRequests.single, {'size': 20});

      // 没有下一页，加载更多不追加也不发请求
      await controller.loadMore();
      expect(controller.items.length, 2);
      expect(selectedRequests.length, 1);
    });

    test('load more failure can be retried', () async {
      final controller = build();
      await controller.reload();
      handler = (data) => throw Exception('network');
      await controller.loadMore();
      expect(controller.loadMoreFailed.value, isTrue);
      expect(controller.items.length, 20);
      expect(controller.page, 1);

      handler = (data) => _page(data['pageIndex'] as int);
      await controller.loadMore();
      expect(controller.loadMoreFailed.value, isFalse);
      expect(controller.items.length, 40);
    });

    test('concurrent load more is ignored while one is in flight', () async {
      final controller = build();
      await controller.reload();
      final slow = Completer<dynamic>();
      handler = (data) => slow.future;
      final first = controller.loadMore();
      await controller.loadMore();
      slow.complete(_page(2));
      await first;
      expect(requests.length, 2);
      expect(controller.items.length, 40);
    });

    test('refresh discards in-flight load more result', () async {
      final controller = build();
      await controller.reload();
      final slow = Completer<dynamic>();
      handler =
          (data) => data['pageIndex'] == 2 ? slow.future : _page(1, total: 3);

      final pendingMore = controller.loadMore();
      await controller.reload(isRefresh: true);
      slow.complete(_page(2));
      await pendingMore;

      expect(controller.items.length, 3);
      expect(controller.isLoadingMore.value, isFalse);
      expect(controller.hasMore.value, isFalse);
    });

    test('refresh failure keeps items, first load failure shows error',
        () async {
      final controller = build();
      await controller.reload();
      handler = (data) => throw Exception('network');
      await controller.reload(isRefresh: true);
      expect(controller.isError.value, isFalse);
      expect(controller.items.length, 20);

      final failing = build();
      await failing.reload();
      expect(failing.isError.value, isTrue);
      // 首屏失败时加载更多不发请求
      await failing.loadMore();
      expect(requests.length, 1);
    });
  });

  group('MSXNewsPointFlashController expand state', () {
    late FutureOr<dynamic> Function(Map data) handler;

    MSXNewsPointFlashController build() => MSXNewsPointFlashController(
          repository: MSXNewsPointRepository(
            requestExecutor: ({required path, data, apiErrorHandler}) async =>
                handler(data as Map),
          ),
        );

    setUp(() => handler = (data) => _page(data['pageIndex'] as int));

    test('toggle affects only one item and survives load more', () async {
      final controller = build();
      await controller.reload();
      controller.toggle(1);
      controller.toggle(2);
      controller.toggle(2);
      expect(controller.isExpanded(1), isTrue);
      expect(controller.isExpanded(2), isFalse);

      await controller.loadMore();
      expect(controller.isExpanded(1), isTrue);
    });

    test('reload keeps ids still present and drops removed ones', () async {
      final controller = build();
      await controller.reload();
      await controller.loadMore();
      controller.toggle(1);
      controller.toggle(30);

      await controller.reload(isRefresh: true);
      expect(controller.isExpanded(1), isTrue);
      expect(controller.isExpanded(30), isFalse, reason: '刷新后第 30 条已不在第一页内');
    });
  });

  group('msxNewsPointGroupByDay', () {
    test('inserts headers per day and marks last item of each group', () {
      final items = [
        DateTime(2026, 6, 9, 10),
        DateTime(2026, 6, 9, 1),
        DateTime(2026, 6, 8, 23),
        DateTime(2026, 6, 7, 8),
      ];
      final rows = msxNewsPointGroupByDay<DateTime>(items, (e) => e);
      expect(rows.map((e) => e.isHeader), [
        true, false, false, //
        true, false, //
        true, false,
      ]);
      expect(rows[0].day, DateTime(2026, 6, 9));
      expect(rows[1].isLastInGroup, isFalse);
      expect(rows[2].isLastInGroup, isTrue);
      expect(rows[4].isLastInGroup, isTrue);
      expect(rows[6].isLastInGroup, isTrue);
    });

    test('items without time stay in current group and order is kept', () {
      final rows = msxNewsPointGroupByDay<DateTime?>(
          [null, DateTime(2026, 6, 9), null], (e) => e);
      expect(rows.map((e) => e.isHeader), [false, true, false, false]);
      expect(rows[0].isLastInGroup, isTrue, reason: '开头无标题的分组也要截断');
      expect(rows[3].isLastInGroup, isTrue);
      expect(msxNewsPointGroupByDay<int>(const [], (_) => null), isEmpty);
    });
  });
}
