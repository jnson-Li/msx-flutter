import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_card_storage_service.dart';

void main() {
  group('首页轮播图未登录与登录态统一展示测试', () {
    test('MSXHomeCardStorageService.getDefaultCards 中轮播图卡片在未登录与登录态均设为显示', () {
      final storageService = MSXHomeCardStorageService();
      final defaultCards = storageService.getDefaultCards();
      final newsCard = defaultCards.firstWhere(
        (card) => card.type == MSXHomeCardType.news || card.id == 'news',
      );

      expect(newsCard.isVisible, isTrue);
      expect(newsCard.showWhenLoggedIn, isTrue);
      expect(newsCard.showWhenNotLoggedIn, isTrue);
    });

    test('MSXHomeCardModel.fromJson 兼容迁移旧缓存中 showWhenNotLoggedIn=false 的轮播图配置',
        () {
      final legacyJson = <String, dynamic>{
        'id': 'news',
        'type': 'MSXHomeCardType.news',
        'isVisible': true,
        'showWhenLoggedIn': true,
        'showWhenNotLoggedIn': false,
      };

      final restoredCard = MSXHomeCardModel.fromJson(legacyJson);

      expect(restoredCard.id, 'news');
      expect(restoredCard.type, MSXHomeCardType.news);
      expect(restoredCard.isVisible, isTrue);
      expect(restoredCard.showWhenLoggedIn, isTrue);
      expect(restoredCard.showWhenNotLoggedIn, isTrue);
    });

    test('getCardsForDisplay 在未登录(false)与已登录(true)下均包含首页轮播图卡片', () async {
      final storageService = MSXHomeCardStorageService();
      final unloggedInCards = await storageService.getCardsForDisplay(false);
      final loggedInCards = await storageService.getCardsForDisplay(true);

      expect(
        unloggedInCards.any((card) => card.type == MSXHomeCardType.news),
        isTrue,
      );
      expect(
        loggedInCards.any((card) => card.type == MSXHomeCardType.news),
        isTrue,
      );
    });
  });
}
