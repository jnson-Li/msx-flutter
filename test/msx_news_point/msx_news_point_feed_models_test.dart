import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_banner_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_flash_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_page_model.dart';

void main() {
  group('MSXNewsPointSectionConfig.resolve', () {
    MSXNewsPointSectionConfig resolve(String name, {String key = 'k'}) =>
        MSXNewsPointSectionConfig.resolve(classKey: key, englishName: name);

    test('unknown class falls back to vertical card with 3 items', () {
      final config = resolve('Pre-IPO Updates');
      expect(config.displayStyle, MSXNewsPointDisplayStyle.vertical);
      expect(config.maxItems, 3);
      expect(config.metaKind, MSXNewsPointMetaKind.relative);
      expect(config.groupedByDate, isFalse);
      expect(config.isMarketFlash, isFalse);
      // 后台新增或改名的分类同样回落默认配置，不会抛异常
      expect(resolve(''), same(MSXNewsPointSectionConfig.fallback));
    });

    test('known english names map to text group, ignoring case and spaces', () {
      final earnings = resolve('  EARNINGS & Events ');
      expect(earnings.displayStyle, MSXNewsPointDisplayStyle.textGroup);
      expect(earnings.maxItems, 5);
      expect(earnings.groupedByDate, isTrue);
      // 列表页按日期分组时组标题已含日期，条目只显示时分
      expect(earnings.listMetaKind, MSXNewsPointMetaKind.clock);

      final recaps = resolve('Recaps & Weekly');
      expect(recaps.displayStyle, MSXNewsPointDisplayStyle.textGroup);
      expect(recaps.groupedByDate, isFalse);
    });

    test('market flash is recognized by class key even if renamed', () {
      final byKey =
          resolve('Renamed', key: MSXNewsPointClassify.marketFlashKey);
      expect(byKey.isMarketFlash, isTrue);
      expect(byKey.displayStyle, MSXNewsPointDisplayStyle.textGroup);
      expect(resolve('Market News').isMarketFlash, isTrue);
    });
  });

  group('MSXNewsPointClassify', () {
    test('parses class_key, current-language name and english name', () {
      final classify = MSXNewsPointClassify.fromJson({
        'parent_id': 1,
        'class_key': 'm_point_classify_1',
        'langs': [
          {'content': '财报大事件', 'config_key': 'm_point_classify_1'}
        ],
        'class_name': 'Earnings & Events',
      })!;
      expect(classify.classKey, 'm_point_classify_1');
      expect(classify.name, '财报大事件');
      expect(classify.englishName, 'Earnings & Events');
      expect(classify.isAggregate, isFalse);
      // 展示配置按英文名映射，不受当前语言名称影响
      expect(classify.config.groupedByDate, isTrue);
    });

    test('name falls back to english name when langs is null', () {
      final classify = MSXNewsPointClassify.fromJson(
          {'class_key': 'k', 'langs': null, 'class_name': 'Markets'})!;
      expect(classify.name, 'Markets');
    });

    test('drops entries without class key or name', () {
      expect(MSXNewsPointClassify.fromJson({'class_name': 'A'}), isNull);
      expect(MSXNewsPointClassify.fromJson({'class_key': ' '}), isNull);
      expect(MSXNewsPointClassify.fromJson({'class_key': 'k'}), isNull);
    });

    test('aggregate classify uses empty key', () {
      expect(MSXNewsPointClassify.aggregate.isAggregate, isTrue);
      expect(MSXNewsPointClassify.aggregate.classKey, '');
    });
  });

  group('MSXNewsPointSection', () {
    test('parses classify-position item and trims by config max items', () {
      final section = MSXNewsPointSection.fromJson({
        'class_key': 'k_earnings',
        'langs': [
          {'content': 'Earnings & Events'}
        ],
        'class_name': 'Earnings & Events',
        'article_list': [
          for (var i = 1; i <= 7; i++) {'article_id': i, 'title': 'T$i'},
        ],
      })!;
      expect(section.classKey, 'k_earnings');
      expect(section.title, 'Earnings & Events');
      expect(section.hasMore, isTrue);
      expect(section.articleList.length, 7);
      expect(section.visibleArticles.map((e) => e.articleId), [1, 2, 3, 4, 5]);
    });

    test('keeps empty sections so market flash can be filled later', () {
      final section = MSXNewsPointSection.fromJson({
        'class_key': MSXNewsPointClassify.marketFlashKey,
        'class_name': 'Market News',
        'article_list': null,
      })!;
      expect(section.articleList, isEmpty);
      expect(section.config.isMarketFlash, isTrue);
      final filled = section.copyWith(articleList: const [
        MSXNewsPointArticleItem(articleId: 1, title: 'F', isFlash: true),
      ]);
      expect(filled.classKey, MSXNewsPointClassify.marketFlashKey);
      expect(filled.articleList.single.isFlash, isTrue);
    });

    test('section without class key has no More', () {
      const section = MSXNewsPointSection(title: '', articleList: []);
      expect(section.hasMore, isFalse);
    });
  });

  group('MSXNewsPointArticleItem', () {
    test('cover prefers h5 image, then cover, then handpick image', () {
      String? cover(Map<String, dynamic> json) =>
          MSXNewsPointArticleItem.fromJson({'id': 1, 'title': 'T', ...json})
              .coverImgUrl;
      expect(
          cover({
            'h5_cover_img_url': 'https://cdn.example.com/h5.png',
            'cover_img_url': 'https://cdn.example.com/c.png',
          }),
          'https://cdn.example.com/h5.png');
      expect(
          cover({
            'h5_cover_img_url': '',
            'cover_img_url': 'https://cdn.example.com/c.png'
          }),
          'https://cdn.example.com/c.png');
      expect(cover({'handpick_img_url': 'https://cdn.example.com/p.png'}),
          'https://cdn.example.com/p.png');
      expect(cover({}), isNull);
    });

    test('time prefers positive publish_time and falls back to ctime', () {
      final published = MSXNewsPointArticleItem.fromJson(
          {'id': 1, 'title': 'T', 'publish_time': 2000, 'ctime': 1000});
      expect(published.ctime, 2000);
      final zero = MSXNewsPointArticleItem.fromJson(
          {'id': 1, 'title': 'T', 'publish_time': 0, 'ctime': 1000});
      expect(zero.ctime, 1000);
    });

    test('article_id wins over id and flash flag comes from caller', () {
      final item = MSXNewsPointArticleItem.fromJson(
          {'article_id': 7, 'id': 9, 'title': 'T'},
          isFlash: true);
      expect(item.articleId, 7);
      expect(item.isFlash, isTrue);
    });

    test('meta fields absent from the interface stay null', () {
      final item = MSXNewsPointArticleItem.fromJson({
        'id': 1,
        'title': 'T',
        'class_name': 'Markets',
        'alias': 'a',
      });
      expect(item.source, isNull);
      expect(item.authorName, isNull);
      expect(item.periodText, isNull);
      expect(item.quarterText, isNull);
    });

    test('list parser skips untitled entries and tolerates null', () {
      expect(msxNewsPointParseArticleList(null), isEmpty);
      expect(
          msxNewsPointParseArticleList([
            {'id': 1, 'title': ' '},
            {'id': 2, 'title': 'B'},
          ]).map((e) => e.articleId),
          [2]);
    });
  });

  group('MSXNewsPointBanner', () {
    test('parses lang title, both image sets and link', () {
      final banner = MSXNewsPointBanner.fromJson({
        'id': 1,
        'img_url': 'https://cdn.example.com/zh.png',
        'h5_img_url': 'https://cdn.example.com/zh_h5.png',
        'en_img_url': 'https://cdn.example.com/en.png',
        'en_h5_img_url': '',
        'link_type': 2,
        'link_url': ' https://example.com/news ',
        'app_link_url': ' msxpro://news/100 ',
        'title': [
          {'lang_key': 'en', 'content': 'RWA'}
        ],
        'class_name': 'Markets',
        'alias': '',
      })!;
      expect(banner.title, 'RWA');
      expect(banner.appLinkUrl, 'msxpro://news/100');
      expect(banner.linkUrl, 'https://example.com/news');
      // 跳转链接优先取 app_link_url
      expect(banner.link, 'msxpro://news/100');
      expect(banner.brand, 'Markets');
      // 中文界面优先中文 H5 图；英文 H5 图为空时回退英文原图
      expect(banner.imageUrlFor(chinese: true),
          'https://cdn.example.com/zh_h5.png');
      expect(
          banner.imageUrlFor(chinese: false), 'https://cdn.example.com/en.png');
    });

    test('missing app_link_url falls back to link_url', () {
      final banner = MSXNewsPointBanner.fromJson({
        'title': [
          {'content': 'Fallback'}
        ],
        'img_url': 'https://cdn.example.com/zh.png',
        'link_url': 'https://example.com/h5',
      })!;
      expect(banner.appLinkUrl, isNull);
      expect(banner.linkUrl, 'https://example.com/h5');
      expect(banner.link, 'https://example.com/h5');
    });

    test('missing language image falls back to the other language', () {
      final banner = MSXNewsPointBanner.fromJson({
        'title': [
          {'content': 'T'}
        ],
        'img_url': 'https://cdn.example.com/zh.png',
      })!;
      expect(
          banner.imageUrlFor(chinese: false), 'https://cdn.example.com/zh.png');
    });

    test('drops banner without title and image', () {
      expect(MSXNewsPointBanner.fromJson({'id': 2, 'title': null}), isNull);
    });
  });

  group('MSXNewsPointFlash', () {
    test('parses plain summary and millisecond ctime', () {
      final flash = MSXNewsPointFlash.fromJson({
        'id': 9,
        'title': 'SBF',
        'summary': ' summary ',
        'ctime': 1793808000000,
      })!;
      expect(flash.id, 9);
      expect(flash.summary, 'summary');
      expect(flash.ctime, 1793808000000);
      expect(MSXNewsPointFlash.fromJson({'id': 9}), isNull);
      expect(MSXNewsPointFlash.fromJson({'id': 0, 'title': 'T'}), isNull);
    });
  });

  group('MSXNewsPointPageResult', () {
    MSXNewsPointPageResult<int> parse(dynamic json, {int page = 1}) =>
        MSXNewsPointPageResult.fromJson<int>(json,
            page: page,
            size: 2,
            itemParser: (e) => e['v'] is int ? e['v'] as int : null);

    test('full page below count has more', () {
      final result = parse({
        'list': [
          {'v': 1},
          {'v': 2}
        ],
        'count': 5,
        'pageIndex': 1,
        'pageSize': 2,
      });
      expect(result.list, [1, 2]);
      expect(result.hasMore, isTrue);
    });

    test('reaching count or a short page ends paging', () {
      expect(
          parse({
            'list': [
              {'v': 1},
              {'v': 2}
            ],
            'count': 4,
          }, page: 2)
              .hasMore,
          isFalse);
      expect(
          parse({
            'list': [
              {'v': 1}
            ],
            'count': 9,
          }).hasMore,
          isFalse);
    });

    test('beyond last page returns null list with count 0', () {
      final result = parse({'list': null, 'count': 0}, page: 4);
      expect(result.list, isEmpty);
      expect(result.hasMore, isFalse);
    });

    test('filtered items still count toward a full page', () {
      expect(
          parse({
            'list': [
              {'v': 1},
              {'v': 'bad'}
            ],
            'count': 10,
          }).hasMore,
          isTrue);
      expect(parse(null).hasMore, isFalse);
    });
  });
}
