import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_detail_controller.dart';
import 'package:msx/msx_news_point/controllers/msx_news_point_list_controller.dart';

void main() {
  group('MSXNewsPoint Controllers Tests', () {
    test('MSXNewsPointListController loads sections successfully', () async {
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          // 聚合模式还会请求精选与首页快讯，这里只让分类置顶接口返回数据
          if (path != MSXNewsPointRepository.classifyPositionPath) {
            return {'list': null};
          }
          return {
            'list': [
              {
                'class_key': 'k1',
                'langs': [
                  {'content': '2026年11月'}
                ],
                'article_list': [
                  {'article_id': 1, 'title': '首条新闻'}
                ],
              }
            ]
          };
        },
      );

      final controller = MSXNewsPointListController(repository: mockRepo);
      expect(controller.isLoading.value, isTrue);

      await controller.loadSections();

      expect(controller.isLoading.value, isFalse);
      expect(controller.isError.value, isFalse);
      expect(controller.sections.length, 1);
      expect(controller.sections.first.title, '2026年11月');
    });

    test('MSXNewsPointListController handles error properly', () async {
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          throw Exception('Network error');
        },
      );

      final controller = MSXNewsPointListController(repository: mockRepo);
      await controller.loadSections();

      expect(controller.isLoading.value, isFalse);
      expect(controller.isError.value, isTrue);
      expect(controller.sections.isEmpty, isTrue);
    });

    test(
        'MSXNewsPointListController ticket prevents stale request from overriding new result',
        () async {
      final completer1 = Completer<dynamic>();
      final completer2 = Completer<dynamic>();
      int requestCount = 0;

      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          if (path != MSXNewsPointRepository.classifyPositionPath) {
            return {'list': null};
          }
          requestCount++;
          if (requestCount == 1) {
            return completer1.future;
          } else {
            return completer2.future;
          }
        },
      );

      final controller = MSXNewsPointListController(repository: mockRepo);

      // 触发第一次请求（迟缓）
      final future1 = controller.loadSections();

      // 触发第二次请求（最新）
      final future2 = controller.loadSections();

      // 第二次先返回新数据
      completer2.complete({
        'list': [
          {
            'class_key': 'k_new',
            'langs': [
              {'content': '最新数据'}
            ],
            'article_list': [
              {'article_id': 99, 'title': '新文章'}
            ],
          }
        ]
      });
      await future2;

      expect(controller.sections.first.title, '最新数据');

      // 第一次延迟返回旧数据
      completer1.complete({
        'list': [
          {
            'class_key': 'k_old',
            'langs': [
              {'content': '旧数据'}
            ],
            'article_list': [
              {'article_id': 1, 'title': '旧文章'}
            ],
          }
        ]
      });
      await future1;

      // 确认旧数据没有覆盖最新数据
      expect(controller.sections.first.title, '最新数据');
    });

    test('MSXNewsPointDetailController validates id and loads detail',
        () async {
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          return {
            'id': 10,
            'title': [
              {'content': '详情文章标题'}
            ],
            'abstract': [
              {'content': '文章摘要'}
            ],
            'content': [
              {'content': '<p>正文</p>'}
            ],
            'ctime': 1761900000000,
          };
        },
      );

      final controller = MSXNewsPointDetailController(repository: mockRepo);

      // 非法 ID
      await controller.loadDetail(-1);
      expect(controller.isError.value, isTrue);
      expect(controller.isLoading.value, isFalse);
      expect(controller.detail.value, isNull);

      // 合法 ID
      await controller.loadDetail(10);
      expect(controller.isError.value, isFalse);
      expect(controller.isLoading.value, isFalse);
      expect(controller.detail.value?.id, 10);
      expect(controller.detail.value?.title, '详情文章标题');
    });
  });
}
