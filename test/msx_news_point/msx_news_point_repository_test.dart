import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_repository.dart';

void main() {
  group('MSXNewsPointRepository Tests', () {
    test('getClassifyPosition sends expected params and parses sections',
        () async {
      String? requestedPath;
      Map? requestedData;

      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          requestedPath = path;
          requestedData = data as Map?;
          return {
            'list': [
              {
                'class_key': 'm_point_classify_1',
                'langs': [
                  {'content': '2026年10月28日'}
                ],
                'class_name': 'Markets',
                'article_list': [
                  {
                    'article_id': 11,
                    'title': 'Jito 基金会举行电话会议',
                    'abstract': '市场最新消息显示...',
                    'ctime': 1761900000000,
                  }
                ],
              }
            ]
          };
        },
      );

      final sections =
          await mockRepo.getClassifyPosition(placeType: 1, articleSize: 3);

      expect(requestedPath, MSXNewsPointRepository.classifyPositionPath);
      expect(requestedData, {'place_type': 1, 'article_size': 3});
      expect(sections.length, 1);
      expect(sections.first.title, '2026年10月28日');
      expect(sections.first.articleList.first.articleId, 11);
    });

    test('getArticleDetail validates id and parses detail model', () async {
      final mockRepo = MSXNewsPointRepository(
        requestExecutor: ({required path, data, apiErrorHandler}) async {
          return {
            'id': 100,
            'title': [
              {'content': '测试详情标题'}
            ],
            'abstract': [
              {'content': '测试摘要'}
            ],
            'content': [
              {'content': '<p>正文内容</p>'}
            ],
            'ctime': 1761900000000,
          };
        },
      );

      // id <= 0 should return null without requesting
      final invalidResult = await mockRepo.getArticleDetail(id: 0);
      expect(invalidResult, isNull);

      final detail = await mockRepo.getArticleDetail(id: 100);
      expect(detail, isNotNull);
      expect(detail!.id, 100);
      expect(detail.title, '测试详情标题');
      expect(detail.contentHtml, '<p>正文内容</p>');
    });
  });
}
