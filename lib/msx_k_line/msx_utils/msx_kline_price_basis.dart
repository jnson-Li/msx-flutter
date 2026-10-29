import 'package:decimal/decimal.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 竖屏 K 线详情的价格基准。默认最新价，下拉先最新价再标记价。
enum MSXKlinePriceBasis {
  latest,
  mark,
}

/// 下拉顺序固定为最新价在前，标记价在后。
const List<MSXKlinePriceBasis> msxKlinePriceBasisMenuOrder = [
  MSXKlinePriceBasis.latest,
  MSXKlinePriceBasis.mark,
];

const String msxKlinePriceBasisStorageKey = 'klineDetailPriceBasis';

/// 没有记录或记录无法识别时回到最新价。
MSXKlinePriceBasis msxKlinePriceBasisFromStored(String? raw) {
  if (raw == MSXKlinePriceBasis.mark.name) {
    return MSXKlinePriceBasis.mark;
  }
  return MSXKlinePriceBasis.latest;
}

/// 币币合约和 RWA 合约共用一份竖屏选择，全屏不读取。
class MSXKlinePriceBasisPrefs {
  static MSXKlinePriceBasis read() {
    return msxKlinePriceBasisFromStored(
      MSXMMKVUtil.getString(msxKlinePriceBasisStorageKey),
    );
  }

  static void write(MSXKlinePriceBasis basis) {
    MSXMMKVUtil.setString(msxKlinePriceBasisStorageKey, basis.name);
  }
}

/// 按当前基准挑出要展示的价格、涨跌幅和折合价。
class MSXKlineDisplayedPrice {
  const MSXKlineDisplayedPrice({
    required this.price,
    required this.changeRate,
    required this.equivalentConverted,
    required this.priceCompare,
  });

  final String? price;

  /// 小数比率，例如 0.0604 表示 +6.04%。
  final String? changeRate;

  /// 已折算好的法币金额，不含约等于和单位。由数据层按对应价格算出。
  final String? equivalentConverted;

  /// 大号价格的跳动方向。1 涨，-1 跌，空表示还没有上一笔。
  final int? priceCompare;
}

/// 最新价沿用 ticker 涨跌幅。标记价用同一开盘价重算：(标记价 - 开盘价) / 开盘价。
/// 开盘价优先用时区今开，没有时退回 ticker 原始开盘价。开盘价无效时涨跌幅为空。
MSXKlineDisplayedPrice msxKlineDisplayedPrice({
  required MSXKlinePriceBasis basis,
  required String? latestPrice,
  required String? markPrice,
  required String? latestChangeRate,
  required String? openPrice,
  required String? rawOpen,
  required int? latestPriceCompare,
  required int? markPriceCompare,
  String? latestEqPrice,
  String? markEqPrice,
}) {
  if (basis == MSXKlinePriceBasis.mark) {
    return MSXKlineDisplayedPrice(
      price: markPrice,
      changeRate: msxKlineMarkChangeRate(
        markPrice: markPrice,
        openPrice: openPrice,
        rawOpen: rawOpen,
      ),
      equivalentConverted: markEqPrice,
      priceCompare: markPriceCompare,
    );
  }
  return MSXKlineDisplayedPrice(
    price: latestPrice,
    changeRate: latestChangeRate,
    equivalentConverted: latestEqPrice,
    priceCompare: latestPriceCompare,
  );
}

/// 标记价相对开盘价的比率。开盘价不是正数时换下一个来源，两边都没有则无法计算。
String? msxKlineMarkChangeRate({
  required String? markPrice,
  required String? openPrice,
  required String? rawOpen,
}) {
  final mark = Decimal.tryParse(markPrice ?? '');
  final open = _positiveDecimal(openPrice) ?? _positiveDecimal(rawOpen);
  if (mark == null || open == null) {
    return null;
  }
  return ((mark - open) / open)
      .toDecimal(scaleOnInfinitePrecision: 5)
      .toString();
}

/// 标记价相对上一笔的方向。缺价或价格没变时返回空，调用方保留上一次方向。
int? msxKlinePriceTickCompare(String? previous, String? next) {
  final before = double.tryParse(previous ?? '');
  final after = double.tryParse(next ?? '');
  if (before == null || after == null || before == after) {
    return null;
  }
  return after.compareTo(before);
}

/// 折合价文案。converted 已经是法币金额，这里只补约等于和单位。
String? msxKlineFormatEquivalent({String? converted, String? unit}) {
  if (converted == null || converted.isEmpty) {
    return null;
  }
  return '≈${unit ?? ''}$converted';
}

Decimal? _positiveDecimal(String? raw) {
  final value = Decimal.tryParse((raw ?? '').trim());
  if (value == null || value <= Decimal.zero) {
    return null;
  }
  return value;
}
