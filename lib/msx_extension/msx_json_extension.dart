
extension MSXJsonExt on Map {
  int? getInt(dynamic key) {
    final value = this[key];
    if (value is int) {
      return value; // 如果是 int，直接返回
    } else if (value is double) {
      return value.toInt(); // 如果是 double，转成 int
    } else if (value is bool) {
      return value ? 1 : 0; // 如果是 bool，true 转 1，false 转 0
    } else if (value is String) {
      return int.tryParse(
        value,
      ); // 如果是 String，尝试解析为 int
    }
    return null;
  }

  double? getDouble(dynamic key) {
    final value = this[key];
    if (value is int) {
      return value.toDouble();
    } else if (value is String) {
      return double.tryParse(value);
    } else if (value is double) {
      return value;
    } else if (value is bool) {
      return value ? 1.0 : 0.0;
    }
    return null;
  }

  String? getString(dynamic key) {
    final value = this[key];
    if (value is int) {
      return value.toString(); // 如果是 int，转为字符串
    } else if (value is String) {
      return value; // 如果是 String，直接返回
    } else if (value is double) {
      return value.toString(); // 如果是 double，转为字符串
    } else if (value is bool) {
      return value.toString(); // 如果是 bool，转为字符串
    }
    return null;
  }

  DateTime? getDate(dynamic key) {
    final value = getString(key);
    if (value != null) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  bool getBool(dynamic key) {
    final value = this[key];
    if (value is int) {
      return value > 0; // int 大于 0 返回 true，否则返回 false
    } else if (value is String) {
      return value == 'true'; // 字符串为 'true' 返回 true，否则返回 false
    } else if (value is double) {
      return value > 0; // double 大于 0 返回 true，否则返回 false
    } else if (value is bool) {
      return value; // 如果已经是 bool，直接返回
    }
    return false;
  }

  Map<dynamic, dynamic> getMap(dynamic key) {
    final value = this[key];
    if (value is Map) {
      return value;
    }
    return <dynamic, dynamic>{};
  }


  List<dynamic> getList(dynamic key) {
    final value = this[key];
    if (value != null && value is List) {
      return value;
    }
    return [];
  }
}
