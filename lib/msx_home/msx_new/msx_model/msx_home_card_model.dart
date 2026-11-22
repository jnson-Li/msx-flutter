
/// 首页卡片类型枚举
enum MSXHomeCardType {
  /// 未登录 top 显示
  unLoginGift,

  /// 搜索栏
  search,

  /// 余额卡片 (登录状态)
  balance,

  /// 快捷操作
  quickActions,

  /// 热门币种 (未登录状态)
  hotCoins,

  /// 已退役的未登录探索卡片，保留枚举值以读取历史卡片配置。
  exploreJuNoLogin,

  /// 已退役的探索卡片，保留枚举值以读取历史卡片配置。
  exploreJu,

  /// 恐慌情绪指数
  fearGreedIndex,

  /// 排行榜
  marketRanking,

  /// 已退役的社区公告卡片，保留枚举值以读取历史卡片配置。
  community,

  /// 安全提示
  safetyTip,

  /// Spotlight Coin
  spotlightCoin,

  /// Upcoming
  upcoming,

  /// News
  news,

  /// vajra
  vajra,

  /// 已退役的理财卡片，保留枚举值以读取历史卡片配置。
  savings,
}

/// 首页卡片基础模型
class MSXHomeCardModel {
  /// 卡片ID
  final String id;

  /// 卡片类型
  final MSXHomeCardType type;

  /// 是否显示
  final bool isVisible;

  /// 登录状态显示
  final bool showWhenLoggedIn;

  /// 未登录状态显示
  final bool showWhenNotLoggedIn;

  MSXHomeCardModel({
    required this.id,
    required this.type,
    this.isVisible = true,
    this.showWhenLoggedIn = true,
    this.showWhenNotLoggedIn = true,
  });

  /// 从JSON创建
  factory MSXHomeCardModel.fromJson(Map<String, dynamic> json) {
    MSXHomeCardType cardType;
    try {
      final typeString = json['type']?.toString() ?? '';
      if (typeString.contains('.')) {
        // 处理 "MSXHomeCardType.spotlightCoin" 格式
        final enumValue = typeString.split('.').last;
        cardType = MSXHomeCardType.values.firstWhere(
          (e) => e.toString().split('.').last == enumValue,
          orElse: () => MSXHomeCardType.search,
        );
      } else {
        // 处理直接枚举值
        cardType = MSXHomeCardType.values.firstWhere(
          (e) => e.toString().split('.').last == typeString,
          orElse: () => MSXHomeCardType.search,
        );
      }
    } catch (e) {
      cardType = MSXHomeCardType.search;
    }

    final isNewsBanner =
        cardType == MSXHomeCardType.news || json['id'] == 'news';
    return MSXHomeCardModel(
      id: json['id'] ?? '',
      type: cardType,
      isVisible: json['isVisible'] ?? true,
      showWhenLoggedIn:
          isNewsBanner ? true : (json['showWhenLoggedIn'] ?? true),
      showWhenNotLoggedIn:
          isNewsBanner ? true : (json['showWhenNotLoggedIn'] ?? true),
    );
  }

  /// 转换为JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString(),
      'isVisible': isVisible,
      'showWhenLoggedIn': showWhenLoggedIn,
      'showWhenNotLoggedIn': showWhenNotLoggedIn,
    };
  }

  /// 复制并更新
  MSXHomeCardModel copyWith({
    String? id,
    MSXHomeCardType? type,
    String? title,
    bool? isVisible,
    bool? showWhenLoggedIn,
    bool? showWhenNotLoggedIn,
    Map<String, dynamic>? data,
    DateTime? updatedAt,
  }) {
    return MSXHomeCardModel(
      id: id ?? this.id,
      type: type ?? this.type,
      isVisible: isVisible ?? this.isVisible,
      showWhenLoggedIn: showWhenLoggedIn ?? this.showWhenLoggedIn,
      showWhenNotLoggedIn: showWhenNotLoggedIn ?? this.showWhenNotLoggedIn,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MSXHomeCardModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
