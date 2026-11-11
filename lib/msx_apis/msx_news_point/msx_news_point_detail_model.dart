import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_symbol_key.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

/// 文章详情页结构
enum MSXNewsPointDetailStyle {
  /// 常规 AppBar + 白底正文（默认）
  standard,

  /// 无字封面通栏 + 导航浮层渐变
  immersive,
}

/// 关联标的类型（接口 `coin_type`）
enum MSXNewsPointCoinType {
  /// 1：美股现货（RWA 现货），接入实时行情与自选
  usStockSpot(1),

  /// 2：加密货币合约
  cryptoFutures(2),

  /// 3：美股合约（RWA 合约）
  usStockFutures(3),

  /// 5：币币现货
  cryptoSpot(5);

  final int code;

  const MSXNewsPointCoinType(this.code);

  /// 解析接口类型码，未知值返回 null
  static MSXNewsPointCoinType? fromCode(dynamic raw) {
    final code = msxNewsPointParseInt(raw);
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

/// 关联标的类型对应的 K 线市场类型
MSXKlineMarketType msxNewsPointKlineMarketType(MSXNewsPointCoinType type) {
  switch (type) {
    case MSXNewsPointCoinType.usStockSpot:
      return MSXKlineMarketType.stock;
    case MSXNewsPointCoinType.cryptoFutures:
      return MSXKlineMarketType.uType;
    case MSXNewsPointCoinType.usStockFutures:
      return MSXKlineMarketType.rwaFutures;
    case MSXNewsPointCoinType.cryptoSpot:
      return MSXKlineMarketType.spot;
  }
}

/// 把接口数值字段转为十进制文本，非法值返回 null
///
/// `coins` 的价格与涨幅是 JSON number（服务端 float64），这里是唯一的解析边界：
/// 只取数值序列化后的十进制文本，后续正负判断与格式化全部使用 Decimal，不对 double 做运算。
/// 该文本只能保留接口返回的数值，无法恢复服务端舍入前的精度（见需求文档 6.6）。
String? msxNewsPointJsonDecimalText(dynamic raw) {
  final String text;
  if (raw is String) {
    text = raw.trim();
  } else if (raw is int) {
    text = raw.toString();
  } else if (raw is double && raw.isFinite) {
    text = raw.toString();
  } else {
    return null;
  }
  // 归一化科学计数法等写法为普通十进制文本
  return Decimal.tryParse(text)?.toString();
}

/// 文章关联标的（接口 `coins[]`）
class MSXNewsPointRelatedSymbol {
  /// 标的代码，接口 `coin` 原值，用于展示、跳转与行情匹配
  final String symbol;
  final String name;
  final MSXNewsPointCoinType coinType;

  /// 接口快照报价；默认行情模式（价格与涨幅均为 0）时为 null
  final MSXNewsPointQuote? snapshot;

  const MSXNewsPointRelatedSymbol({
    required this.symbol,
    required this.name,
    this.coinType = MSXNewsPointCoinType.usStockSpot,
    this.snapshot,
  });

  /// 是否接入 RWA 现货实时行情与自选（仅美股现货）
  bool get supportsRealtime => coinType == MSXNewsPointCoinType.usStockSpot;

  /// 行情与自选使用的归一化交易对键
  String get symbolKey => msxRwaSpotSymbolKey(symbol);

  /// 解析单个关联标的，缺少代码或类型未知时返回 null
  static MSXNewsPointRelatedSymbol? fromJson(dynamic json) {
    if (json is! Map) return null;
    final symbol = (json['coin'] ?? '').toString().trim();
    final coinType = MSXNewsPointCoinType.fromCode(json['coin_type']);
    if (symbol.isEmpty || coinType == null) return null;
    final name = (json['coin_name'] ?? '').toString().trim();
    return MSXNewsPointRelatedSymbol(
      symbol: symbol,
      name: name.isEmpty ? symbol : name,
      coinType: coinType,
      snapshot: _parseSnapshot(json, msxRwaSpotSymbolKey(symbol)),
    );
  }

  /// 接口快照：`current_rate` 按百分数值解释（1.5 表示 +1.50%），用 Decimal 除以 100 转为涨跌比；
  /// 价格与涨幅同时为 0 是接口默认行情模式，视为无行情
  static MSXNewsPointQuote? _parseSnapshot(Map json, String symbolKey) {
    final price = msxNewsPointJsonDecimalText(json['current_price']);
    final ratePercent = msxNewsPointJsonDecimalText(json['current_rate']);
    final priceValue = price == null ? null : Decimal.parse(price);
    final rateValue = ratePercent == null ? null : Decimal.parse(ratePercent);
    if ((priceValue == null || priceValue == Decimal.zero) &&
        (rateValue == null || rateValue == Decimal.zero)) {
      return null;
    }
    final changeRate = rateValue == null
        ? null
        : (rateValue / Decimal.fromInt(100)).toDecimal().toString();
    final session = (json['market_session'] ?? '').toString().trim();
    return MSXNewsPointQuote(
      symbolKey: symbolKey,
      close: priceValue == null || priceValue == Decimal.zero ? null : price,
      changeRate: changeRate,
      marketSession: session.isEmpty ? null : session,
    );
  }
}

/// 麦点文章详情实体模型（接口 `ArticleData`）
class MSXNewsPointDetailModel {
  final int id;
  final String title;
  final String abstractText;
  final String contentHtml;

  /// 展示时间（毫秒时间戳）：优先 `publish_time`，缺失时为 `ctime`
  final dynamic ctime;

  /// 副标题来源位：接口无来源字段，取作者，缺失时取分类名
  final String? source;

  /// 标签列表，为空时整行不渲染
  final List<String> tags;

  /// 关联标的，为空时整块不渲染
  final List<MSXNewsPointRelatedSymbol> relatedSymbols;

  /// 详情结构：仅当后端明确下发沉浸式且提供无字封面时使用沉浸式；当前接口无该字段，固定标准结构
  final MSXNewsPointDetailStyle detailStyle;
  final String? immersiveCoverUrl;

  const MSXNewsPointDetailModel({
    required this.id,
    required this.title,
    required this.abstractText,
    required this.contentHtml,
    this.ctime,
    this.source,
    this.tags = const [],
    this.relatedSymbols = const [],
    this.detailStyle = MSXNewsPointDetailStyle.standard,
    this.immersiveCoverUrl,
  });

  /// 从多语言数组或直接字符串中安全提取第一项文本内容
  static String _extractFirstContent(dynamic field) {
    if (field == null) return '';
    if (field is String) return field.trim();
    if (field is List && field.isNotEmpty) {
      final first = field.first;
      if (first is Map) {
        return (first['content'] ?? '').toString().trim();
      }
      return first.toString().trim();
    }
    return '';
  }

  static String? _optionalText(dynamic raw) {
    if (raw is! String) return null;
    final value = raw.trim();
    return value.isEmpty ? null : value;
  }

  /// 从接口 JSON 解析文章详情，并完成 HTML 预清洗与 CDN 域名替换
  ///
  /// 文章不存在时接口仍返回成功和全零对象，`id` 不是正数时返回 null，由页面展示错误态。
  static MSXNewsPointDetailModel? fromJson(Map<String, dynamic> json) {
    final articleId = msxNewsPointParseInt(json['id']) ?? 0;
    if (articleId <= 0) return null;

    // 标签：接口展示标签在 tag_contents（已按 level 排序），过滤空白项避免渲染空胶囊
    final tags = <String>[];
    final rawTags = json['tag_contents'];
    if (rawTags is List) {
      for (final tag in rawTags) {
        final text = tag is Map
            ? (tag['content'] ?? '').toString().trim()
            : (tag?.toString().trim() ?? '');
        if (text.isNotEmpty) tags.add(text);
      }
    }

    // 关联标的：按代码与类型去重，非法项丢弃
    final symbols = <MSXNewsPointRelatedSymbol>[];
    final rawSymbols = json['coins'];
    if (rawSymbols is List) {
      for (final raw in rawSymbols) {
        final item = MSXNewsPointRelatedSymbol.fromJson(raw);
        if (item != null &&
            symbols.every((e) =>
                e.symbol != item.symbol || e.coinType != item.coinType)) {
          symbols.add(item);
        }
      }
    }

    // 沉浸式必须同时满足：后端标记 immersive 且下发无字封面，否则退回标准结构
    final immersiveCover = MSXNewsPointHelper.normalizeImageUrl(
        _optionalText(json['immersive_cover_url']));
    final isImmersive = json['detail_style']?.toString() == 'immersive' &&
        immersiveCover != null &&
        immersiveCover.isNotEmpty;

    return MSXNewsPointDetailModel(
      id: articleId,
      title: _extractFirstContent(json['title']),
      abstractText: _extractFirstContent(json['abstract']),
      contentHtml: MSXNewsPointHelper.normalizeContentHtml(
          _extractFirstContent(json['content'])),
      ctime: msxNewsPointResolveTime(json),
      source: _optionalText(json['author']) ??
          _optionalText(json['class_name']) ??
          _optionalText(json['class_name_en']),
      tags: tags,
      relatedSymbols: symbols,
      detailStyle: isImmersive
          ? MSXNewsPointDetailStyle.immersive
          : MSXNewsPointDetailStyle.standard,
      immersiveCoverUrl: isImmersive ? immersiveCover : null,
    );
  }
}
