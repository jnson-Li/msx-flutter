import 'package:decimal/decimal.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';

/// 后台接口 JSON 的解析工具：字段缺失、类型不一致都在这里收敛成安全默认值。
class MSXConsoleJson {
  MSXConsoleJson._();

  static Map<String, dynamic> map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  /// 列表中非对象的元素直接丢弃。
  static List<Map<String, dynamic>> list(dynamic value) => value is List
      ? value.whereType<Map>().map(Map<String, dynamic>.from).toList()
      : <Map<String, dynamic>>[];

  static String string(dynamic value) => value?.toString().trim() ?? '';

  /// 金额、比例等十进制数值，返回可被 Decimal 解析的字符串；缺失或非法时返回 [fallback]。
  ///
  /// 接口下发字符串时原样保留（含末尾的 0），展示层按 Web 规则可能需要原始小数位数。
  /// 下发 JSON 数字时 Dio 已解码为 double，这里取其最短往返表示：15 位有效数字以内与
  /// 原始字面量一致，超出部分在解码时已丢失，与 Web 端 JS 数字的精度相同。
  /// 只在解析边界转换一次，后续计算全部使用 Decimal。
  static String decimal(dynamic value, {String fallback = '0'}) {
    if (value is num && !value.isFinite) {
      return fallback;
    }
    final text = string(value);
    final parsed = Decimal.tryParse(text);
    if (parsed == null) {
      return fallback;
    }
    // 科学计数法和数字类型统一转为普通十进制写法
    return value is String && !text.contains(RegExp('[eE]'))
        ? text
        : parsed.toString();
  }

  static int? integer(dynamic value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(string(value));
  }

  /// 接口的布尔标记可能是 true / 1 / "1" / "true"。
  static bool flag(dynamic value) {
    if (value is bool) {
      return value;
    }
    final text = string(value).toLowerCase();
    return text == '1' || text == 'true';
  }

  /// 毫秒时间戳（数字或数字字符串）转为本地时间；缺失或非法时返回空。
  static DateTime? time(dynamic value) {
    final millis = integer(value);
    if (millis == null || millis <= 0) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// 游标分页响应 `{items, hasNext}`：下一页游标取本页最后一条的 [idKey]。
  static MSXConsolePage<T> cursorPage<T>(
    dynamic json,
    T Function(Map<String, dynamic> item) parse, {
    String idKey = 'id',
  }) {
    final body = map(json);
    final raw = list(body['items']);
    final cursor = raw.isEmpty ? '' : string(raw.last[idKey]);
    return MSXConsolePage(
      items: raw.map(parse).toList(),
      hasMore: flag(body['hasNext']) && cursor.isNotEmpty,
      nextCursor: cursor.isEmpty ? null : cursor,
    );
  }
}
