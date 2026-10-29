import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 顶部发布按交易对隔离的休市状态，市价操作复用同一结果，页面销毁后自动释放。
final rwaFuturesSessionClosedProvider =
    StateProvider.autoDispose.family<bool, int>((ref, symbolId) => false);
