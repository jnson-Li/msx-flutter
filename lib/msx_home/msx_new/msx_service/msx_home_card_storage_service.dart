import 'dart:convert';
import 'package:mmkv/mmkv.dart';
import 'package:get/get.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';

/// 首页卡片本地存储服务
class MSXHomeCardStorageService extends GetxService {
  static const String _storageKey = 'home_card_config';

  /// 获取默认卡片配置
  List<MSXHomeCardModel> getDefaultCards() {
    final defaultCards = [
      // 搜索卡片 - 登录和未登录都显示（确保唯一性）
      // 交易所矩阵-搜索转移到头部，暂时去首页列表中的搜索卡片
      // MSXHomeCardModel(
      //   id: 'search',
      //   type: MSXHomeCardType.search,
      //   isVisible: true,
      //   showWhenLoggedIn: true,
      //   showWhenNotLoggedIn: true, // 搜索栏登录和未登录都显示
      // ),
      // 顶部top Gift 卡片 - 未登录显示
      MSXHomeCardModel(
        id: 'unlogin_gift',
        type: MSXHomeCardType.unLoginGift,
        isVisible: true,
        showWhenLoggedIn: false,
        showWhenNotLoggedIn: true, // 搜索栏登录和未登录都显示
      ),
      MSXHomeCardModel(
        id: 'hot_coins',
        type: MSXHomeCardType.hotCoins,
        isVisible: true,
        showWhenLoggedIn: false,
        showWhenNotLoggedIn: true, // 热门币种只在未登录时显示
      ),
      // 交易所矩阵-暂无探索JU模块，暂时去掉
      // MSXHomeCardModel(
      //   id: 'explore_ju_no_login',
      //   type: MSXHomeCardType.exploreJuNoLogin,
      //   isVisible: true,
      //   showWhenLoggedIn: false,
      //   showWhenNotLoggedIn: true, // 探索JU（未登录版）只在未登录时显示
      // ),
      MSXHomeCardModel(
        id: 'quick_actions',
        type: MSXHomeCardType.quickActions,
        isVisible: true,
        showWhenLoggedIn: true,
        showWhenNotLoggedIn: false, // 快捷操作只在登录时显示
      ),
      // MSXHomeCardModel(
      //   id: 'safety_tip',
      //   type: MSXHomeCardType.safetyTip,
      //   isVisible: true,
      //   showWhenLoggedIn: false,
      //   showWhenNotLoggedIn: true, // 安全提示只在未登录时显示
      // ),
      // 其他卡片 - 按固定顺序，不可编辑
      MSXHomeCardModel(
        id: 'balance',
        type: MSXHomeCardType.balance,
        isVisible: true,
        showWhenLoggedIn: true,
        showWhenNotLoggedIn: false, // 余额卡片只在登录时显示
      ),
      MSXHomeCardModel(
        id: 'vajra',
        type: MSXHomeCardType.vajra,
        isVisible: true,
        showWhenLoggedIn: true,
        showWhenNotLoggedIn: false, // vajra卡片只在登录时显示
      ),
      MSXHomeCardModel(
        id: 'news',
        type: MSXHomeCardType.news,
        isVisible: true,
        showWhenLoggedIn: true,
        showWhenNotLoggedIn: true, // 首页轮播图在登录和未登录时均显示
      ),
      // MSXHomeCardModel(
      //   id: 'explore_ju',
      //   type: MSXHomeCardType.exploreJu,
      //   isVisible: true,
      //   showWhenLoggedIn: true,
      //   showWhenNotLoggedIn: false, // 探索JU（登录版）只在登录时显示
      // ),
      // 核心市场卡片 - 这四个卡片的顺序可以编辑，放在探索JU后边，社区卡片前边
      // MSXHomeCardModel(
      //   id: 'spotlight_coin',
      //   type: MSXHomeCardType.spotlightCoin,
      //   isVisible: true,
      //   showWhenLoggedIn: true,
      //   showWhenNotLoggedIn: false, // 未登录时不显示，避免异常
      // ),
      // 交易所矩阵-暂无此模块，暂时去掉
      // MSXHomeCardModel(
      //   id: 'savings',
      //   type: MSXHomeCardType.savings,
      //   isVisible: true,
      //   showWhenLoggedIn: true,
      //   showWhenNotLoggedIn: false, // 未登录时不显示，避免异常
      // ),
      MSXHomeCardModel(
        id: 'upcoming',
        type: MSXHomeCardType.upcoming,
        isVisible: true,
        showWhenLoggedIn: true,
        showWhenNotLoggedIn: false, // 未登录时不显示，避免异常
      ),
      // MSXHomeCardModel(
      //   id: 'fear_greed_index',
      //   type: MSXHomeCardType.fearGreedIndex,
      //   isVisible: true,
      //   showWhenLoggedIn: true,
      //   showWhenNotLoggedIn: false, // 未登录时不显示，避免异常
      // ),
      MSXHomeCardModel(
        id: 'market_coin',
        type: MSXHomeCardType.marketRanking,
        isVisible: true,
        showWhenLoggedIn: true,
        showWhenNotLoggedIn: true, // 未登录时不显示，避免异常
      ),
      MSXHomeCardModel(
        id: 'community',
        type: MSXHomeCardType.community,
        isVisible: true,
        showWhenLoggedIn: true,
        showWhenNotLoggedIn: false, // 社区卡片只在登录时显示，避免异常
      ),
    ];

    return defaultCards;
  }

  /// 保存卡片配置到本地
  Future<bool> saveCardConfig(List<MSXHomeCardModel> cards) async {
    try {

      // 直接保存传入的卡片列表
      final mmkv = MMKV.defaultMMKV();
      final jsonList = cards.map((card) => card.toJson()).toList();
      final jsonString = jsonEncode(jsonList);
      final result = mmkv.encodeString(_storageKey, jsonString);

      return result;
    } catch (e) {
      return false;
    }
  }

  /// 从本地读取卡片配置
  Future<List<MSXHomeCardModel>> loadCardConfig() async {
    try {
      final mmkv = MMKV.defaultMMKV();
      final jsonString = mmkv.decodeString(_storageKey);

      if (jsonString == null || jsonString.isEmpty) {
        // 如果没有保存的配置，返回默认配置
        return getDefaultCards();
      }

      try {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        final savedCards = jsonList.map((json) => MSXHomeCardModel.fromJson(json)).toList();
        // 交易所矩阵-搜索转移到头部，暂时去首页列表中的搜索卡片
        // 交易所矩阵-暂无探索Ju模块，暂时去掉
        savedCards.removeWhere((item) =>
            item.id == 'search' ||
            item.id == 'explore_ju_no_login' ||
            item.id == 'explore_ju' ||
            item.id == 'spotlight_coin' ||
            item.id == 'savings' ||
            item.id == 'fear_greed_index'
        );
        // 去重处理：确保没有重复的卡片ID
        final uniqueCards = _removeDuplicateCards(savedCards);
        if (!uniqueCards.any((item) => item.type == MSXHomeCardType.news || item.id == 'news')) {
          uniqueCards.add(
            MSXHomeCardModel(
              id: 'news',
              type: MSXHomeCardType.news,
              isVisible: true,
              showWhenLoggedIn: true,
              showWhenNotLoggedIn: true,
            ),
          );
        }

        // 直接返回去重后的配置
        return uniqueCards;
      } catch (parseError) {
        return getDefaultCards();
      }
    } catch (e) {
      // 出错时返回默认配置
      return getDefaultCards();
    }
  }

  /// 清除本地存储的卡片配置
  Future<bool> clearCardConfig() async {
    try {
      final mmkv = MMKV.defaultMMKV();
      mmkv.removeValue(_storageKey);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// 重置为默认配置
  Future<bool> resetToDefault() async {
    return await saveCardConfig(getDefaultCards());
  }

  /// 获取根据登录态和设置排序的卡片
  Future<List<MSXHomeCardModel>> getCardsForDisplay(bool isLoggedIn) async {
    try {
      // 获取保存的卡片配置
      final savedCards = await loadCardConfig();

      // 过滤根据登录态显示的卡片
      final filteredCards = savedCards.where((card) {
        if (!card.isVisible) return false;
        return isLoggedIn ? card.showWhenLoggedIn : card.showWhenNotLoggedIn;
      }).toList();

      // 直接返回过滤后的卡片，保持保存时的顺序

      return filteredCards;
    } catch (e) {
      // 出错时返回默认配置
      return getDefaultCards();
    }
  }

  /// 去除重复卡片（根据ID去重）
  List<MSXHomeCardModel> _removeDuplicateCards(List<MSXHomeCardModel> cards) {
    final Map<String, MSXHomeCardModel> uniqueCardsMap = {};

    for (final card in cards) {
      if (!uniqueCardsMap.containsKey(card.id)) {
        uniqueCardsMap[card.id] = card;
      } else {
      }
    }

    final uniqueCards = uniqueCardsMap.values.toList();
    if (uniqueCards.length != cards.length) {
    }

    return uniqueCards;
  }
}
