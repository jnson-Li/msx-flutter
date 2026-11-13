/// 麦点分类区块的展示形态
enum MSXNewsPointDisplayStyle {
  /// 横向滑动大卡（Featured Insights）
  horizontal,

  /// 整组浅灰卡内的圆点标题列表（Market News 等要闻盒）
  textGroup,

  /// 左文右图纵向列表（默认形态）
  vertical,
}

/// 文章条目 meta 行的展示类型
enum MSXNewsPointMetaKind {
  /// 来源 · 相对时间，如 `MyStonks · 2h ago`
  source,

  /// 作者头像 + 作者名 · 相对时间
  author,

  /// 栏目 · 周期，如 `Weekly Review · 08.03-08.07`
  period,

  /// 仅时分，如 `01:34`
  clock,

  /// 今天/昨天/今年/跨年四种口径的发布时间
  compact,

  /// 季度文案，如 `Q3 2025`
  quarter,

  /// 相对时间，如 `4h ago` / `Yesterday`（默认）
  relative,
}

/// 将接口返回的整型或数字字符串解析为 int，非法值返回 null
int? msxNewsPointParseInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is String) return int.tryParse(raw.trim());
  return null;
}

/// 从 `langs` 多语言数组或直接字段中提取分类/标签名称
String msxNewsPointExtractName(Map json,
    {List<String> fallbackKeys = const ['title', 'name']}) {
  final langs = json['langs'];
  if (langs is List && langs.isNotEmpty) {
    final first = langs.first;
    if (first is Map) {
      final content = (first['content'] ?? '').toString().trim();
      if (content.isNotEmpty) return content;
    }
  }
  for (final key in fallbackKeys) {
    final value = (json[key] ?? '').toString().trim();
    if (value.isNotEmpty) return value;
  }
  return '';
}

/// 麦点分类区块的展示配置
///
/// 接口不下发展示字段，端上按分类英文名（`class_name`，不随语言变化）映射本地配置；
/// `class_key` 由后台按时间戳生成、各环境不一致，只有快讯分类固定为 [MSXNewsPointClassify.marketFlashKey]。
/// 未命中映射的分类使用 [fallback]，保证后台新增或改名的分类也能正常渲染。
class MSXNewsPointSectionConfig {
  /// 默认最大展示条数（右图卡）
  static const int defaultMaxItems = 3;

  /// 要闻盒与横滑卡最大展示条数
  static const int textGroupMaxItems = 5;

  /// 精选（Featured Insights）条数上限：不再沿用要闻盒的 5 条，
  /// 接口 `size` 必须为正数，这里取足够大的值以展示后台配置的全部精选文章
  static const int featuredMaxItems = 100;

  final MSXNewsPointDisplayStyle displayStyle;
  final int maxItems;

  /// 首页区块内条目的 meta 类型
  final MSXNewsPointMetaKind metaKind;

  /// Section 列表页（More）条目的 meta 类型，与首页可能不同
  final MSXNewsPointMetaKind listMetaKind;

  /// Section 列表页是否按日期分组
  final bool groupedByDate;

  /// 是否为市场快讯分类：More 进入快讯时间流，而不是 Section 列表页
  final bool isMarketFlash;

  /// 是否为精选区块（Featured Insights）：首页区块不展示 More，
  /// 数据来自精选接口（`article/selected`）而不是分类文章接口
  final bool isFeatured;

  const MSXNewsPointSectionConfig({
    this.displayStyle = MSXNewsPointDisplayStyle.vertical,
    this.maxItems = defaultMaxItems,
    this.metaKind = MSXNewsPointMetaKind.relative,
    this.listMetaKind = MSXNewsPointMetaKind.relative,
    this.groupedByDate = false,
    this.isMarketFlash = false,
    this.isFeatured = false,
  });

  /// 未知分类使用的默认配置：右图卡、3 条、相对时间
  static const MSXNewsPointSectionConfig fallback = MSXNewsPointSectionConfig();

  /// Featured Insights（精选接口）：横滑卡、条数上限见 [featuredMaxItems]，首页不展示 More
  static const MSXNewsPointSectionConfig featured = MSXNewsPointSectionConfig(
    displayStyle: MSXNewsPointDisplayStyle.horizontal,
    maxItems: featuredMaxItems,
    metaKind: MSXNewsPointMetaKind.compact,
    isFeatured: true,
  );

  /// Market News（快讯）：要闻盒、5 条，More 进入快讯时间流
  static const MSXNewsPointSectionConfig marketNews = MSXNewsPointSectionConfig(
    displayStyle: MSXNewsPointDisplayStyle.textGroup,
    maxItems: textGroupMaxItems,
    metaKind: MSXNewsPointMetaKind.compact,
    isMarketFlash: true,
  );

  /// 按英文名映射的已知分类配置，key 为小写去空格后的 `class_name`
  static const Map<String, MSXNewsPointSectionConfig> _byEnglishName = {
    'market news': marketNews,
    // 列表页按日期分组时组标题已含日期，条目只需显示时分
    'earnings & events': MSXNewsPointSectionConfig(
      displayStyle: MSXNewsPointDisplayStyle.textGroup,
      maxItems: textGroupMaxItems,
      listMetaKind: MSXNewsPointMetaKind.clock,
      groupedByDate: true,
    ),
    'recaps & weekly': MSXNewsPointSectionConfig(
      displayStyle: MSXNewsPointDisplayStyle.textGroup,
      maxItems: textGroupMaxItems,
    ),
  };

  /// 解析分类的展示配置：快讯分类按 key 识别，其余按英文名映射，未命中返回默认配置
  static MSXNewsPointSectionConfig resolve({
    required String classKey,
    required String englishName,
  }) {
    if (classKey == MSXNewsPointClassify.marketFlashKey) return marketNews;
    return _byEnglishName[englishName.trim().toLowerCase()] ?? fallback;
  }
}

/// 麦点分类（分类弹窗选项）
class MSXNewsPointClassify {
  /// 聚合分类（Insights）的固定 key，选中后展示全部区块；该分类由端上固定插入，不来自接口
  static const String aggregateKey = '';

  /// 市场快讯分类的固定 key，文章来自快讯接口而不是分类文章接口
  static const String marketFlashKey = 'm-point-market';

  /// 分类唯一标识（接口 `class_key`）
  final String classKey;

  /// 当前语言名称，缺失时为英文名
  final String name;

  /// 分类英文名（接口 `class_name`），用于本地展示配置映射
  final String englishName;

  const MSXNewsPointClassify({
    required this.classKey,
    required this.name,
    this.englishName = '',
  });

  /// 聚合分类
  static const MSXNewsPointClassify aggregate =
      MSXNewsPointClassify(classKey: aggregateKey, name: '');

  /// 是否为聚合分类
  bool get isAggregate => classKey == aggregateKey;

  /// 是否为市场快讯分类
  bool get isMarketFlash => classKey == marketFlashKey;

  /// 该分类的展示配置
  MSXNewsPointSectionConfig get config => MSXNewsPointSectionConfig.resolve(
      classKey: classKey, englishName: englishName);

  /// 解析单个分类，缺少 key 或名称时返回 null 以便整体过滤
  static MSXNewsPointClassify? fromJson(Map json) {
    final classKey = (json['class_key'] ?? '').toString().trim();
    final englishName = (json['class_name'] ?? '').toString().trim();
    final name =
        msxNewsPointExtractName(json, fallbackKeys: const ['class_name']);
    if (classKey.isEmpty || name.isEmpty) return null;
    return MSXNewsPointClassify(
      classKey: classKey,
      name: name,
      englishName: englishName,
    );
  }
}
