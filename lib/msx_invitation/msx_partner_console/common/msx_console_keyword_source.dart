import 'package:flutter/foundation.dart';

/// 外部跳转带入的搜索关键词来源，例如直属直客「查看订单」带入 UID。
abstract class MSXConsoleKeywordSource {
  /// 取走待生效的关键词，只生效一次；没有时返回 null
  String? takeKeyword();

  /// 有新的关键词时回调，返回取消监听的函数
  void Function() listen(VoidCallback onKeyword);
}
