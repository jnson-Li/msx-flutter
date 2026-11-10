import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_community_model.dart';

void main() {
  // 持久化的枚举名同时兼容短名称和旧版带类型前缀的名称。
  for (final type in MSXHomeCardType.values) {
    test('首页卡片恢复 ${type.name} 的两种存储格式', () {
      for (final stored in [type.name, type.toString()]) {
        final card = MSXHomeCardModel.fromJson({'id': 'card', 'type': stored});
        expect(card.type, type);
        expect(
            MSXHomeCardModel.fromJson(card.toJson()).toJson(), card.toJson());
      }
    });
  }
  test('未知卡片类型回退搜索，显式隐藏标记不被默认值覆盖', () {
    final card = MSXHomeCardModel.fromJson({
      'type': 'future-card',
      'isVisible': false,
      'showWhenLoggedIn': false,
      'showWhenNotLoggedIn': false,
    });
    expect(card.type, MSXHomeCardType.search);
    expect(card.id, '');
    expect(card.isVisible, isFalse);
    expect(card.showWhenLoggedIn, isFalse);
    expect(card.showWhenNotLoggedIn, isFalse);
  });
  test('新闻卡片按类型或 ID 识别，覆盖历史登录过滤配置', () {
    for (final json in [
      {'id': 'news', 'type': 'search'},
      {'id': 'banner', 'type': 'news'},
    ]) {
      final card = MSXHomeCardModel.fromJson({
        ...json,
        'showWhenLoggedIn': false,
        'showWhenNotLoggedIn': false,
      });
      expect(card.showWhenLoggedIn, isTrue);
      expect(card.showWhenNotLoggedIn, isTrue);
    }
  });
  test('复制卡片只更新指定状态，集合按 ID 去重', () {
    final original =
        MSXHomeCardModel(id: 'balance', type: MSXHomeCardType.balance);
    final changed =
        original.copyWith(isVisible: false, showWhenLoggedIn: false);
    expect(changed.type, MSXHomeCardType.balance);
    expect(changed.isVisible, isFalse);
    expect(changed.showWhenNotLoggedIn, isTrue);
    expect(original.isVisible, isTrue);
    expect({original, changed}, hasLength(1));
    expect(original.copyWith(id: 'other'), isNot(original));
  });

  group('社区文章输入兼容', () {
    test('字符串 ID、秒和毫秒时间戳解析为同一时刻', () {
      final article = MSXCommunityModel.fromJson({
        'id': '7',
        'userId': 8,
        'title': 123,
        'createdTime': '1700000000',
        'updatedTime': 1700000000000,
        'images': ['a.png', null, '', 9],
        'video': 'clip.mp4',
      });
      expect(article.id, 7);
      expect(article.userId, 8);
      expect(article.title, '123');
      expect(article.images, ['a.png', '9']);
      expect(article.hasImages, isTrue);
      expect(article.hasVideo, isTrue);
      expect(article.createdAt!.millisecondsSinceEpoch, 1700000000000);
      expect(article.updatedAt, article.createdAt);
    });
    test('非法 ID、时间和非列表图片安全退为空', () {
      final article = MSXCommunityModel.fromJson({
        'id': 'bad',
        'createdTime': true,
        'updatedTime': 'bad',
        'images': 'a.png',
        'video': '',
      });
      expect(article.id, isNull);
      expect(article.createdAt, isNull);
      expect(article.updatedAt, isNull);
      expect(article.hasImages, isFalse);
      expect(article.hasVideo, isFalse);
      expect(MSXCommunityModel.fromJson({}).hasVideo, isFalse);
    });
    test('复制文章保留媒体与时间，空图片列表可以清除图片', () {
      final json = <String, dynamic>{
        'id': 7,
        'userId': 8,
        'userNickname': 'Fixture',
        'userAvatar': 'avatar.png',
        'title': 'Title',
        'content': 'Content',
        'videoCover': 'cover.png',
        'video': 'clip.mp4',
        'images': ['a.png'],
        'createdTime': 1700000000,
        'updatedTime': 1700000001,
      };
      final article = MSXCommunityModel.fromJson(json);
      expect(article.toJson(), json);
      expect(article.copyWith().toJson(), json);
      final changed = article.copyWith(title: 'New', images: []);
      expect(changed.toJson(), {...json, 'title': 'New', 'images': []});
      expect(article.hasImages, isTrue);
      expect({article, changed}, hasLength(1));
      expect(article.copyWith(id: 9), isNot(article));
    });
  });
}
