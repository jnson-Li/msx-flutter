import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';

void main() {
  group('MSXNewsPointModel Parsing Tests', () {
    test('MSXNewsPointArticleItem parses normal JSON correctly', () {
      final json = {
        'article_id': 101,
        'title': 'CBRS 跑出 300% 之后',
        'abstract': '本文从公开信息出发...',
        'h5_cover_img_url': 'https://mystonks.org/cover.png',
        'ctime': 1761900000000,
      };

      final item = MSXNewsPointArticleItem.fromJson(json);
      expect(item.articleId, 101);
      expect(item.title, 'CBRS 跑出 300% 之后');
      expect(item.abstractText, '本文从公开信息出发...');
      expect(item.coverImgUrl, 'https://app1.fdahuiugga2da9cc.com/cover.png');
      expect(item.ctime, 1761900000000);
    });

    test('MSXNewsPointSection drops untitled or keyless sections only', () {
      final emptyTitleJson = {
        'class_key': 'k1',
        'langs': [
          {'content': ''}
        ],
        'article_list': [
          {'article_id': 1, 'title': 'Valid Title'}
        ],
      };
      expect(MSXNewsPointSection.fromJson(emptyTitleJson), isNull);

      final noKeyJson = {
        'langs': [
          {'content': '财报大事'}
        ],
        'article_list': [
          {'article_id': 1, 'title': 'Valid Title'}
        ],
      };
      expect(MSXNewsPointSection.fromJson(noKeyJson), isNull);

      // 没有文章的分类保留，由首页控制器补齐快讯或丢弃
      final noArticlesJson = {
        'class_key': 'k1',
        'langs': [
          {'content': '财报大事'}
        ],
        'article_list': [],
      };
      expect(
          MSXNewsPointSection.fromJson(noArticlesJson)!.articleList, isEmpty);

      final validJson = {
        'class_key': 'k1',
        'langs': [
          {'content': '财报大事'}
        ],
        'article_list': [
          {'article_id': 1, 'title': 'Valid Title'},
          {'article_id': 2, 'title': ''}, // Should be dropped
        ],
      };
      final section = MSXNewsPointSection.fromJson(validJson);
      expect(section, isNotNull);
      expect(section!.title, '财报大事');
      expect(section.articleList.length, 1);
      expect(section.articleList.first.articleId, 1);
    });

    test('MSXNewsPointDetailModel parses array-wrapped strings and clean HTML',
        () {
      final json = {
        'id': 202,
        'title': [
          {'content': '文章主标题'}
        ],
        'abstract': [
          {'content': '核心摘要内容'}
        ],
        'content': [
          {
            'content':
                r'\u003cp\u003e正文内容\u003cimg src="https://mystonks.org/pic.png" /\u003e\u003c/p\u003e'
          }
        ],
        'ctime': 1761900000000,
      };

      final detail = MSXNewsPointDetailModel.fromJson(json)!;
      expect(detail.id, 202);
      expect(detail.title, '文章主标题');
      expect(detail.abstractText, '核心摘要内容');
      expect(
        detail.contentHtml,
        '<p>正文内容<img src="https://app1.fdahuiugga2da9cc.com/pic.png" /></p>',
      );
      expect(detail.ctime, 1761900000000);
    });
  });
}
