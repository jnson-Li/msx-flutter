import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 按交易对发布市价限制：休市或 canPlaceOrder=false；页面销毁后自动释放。
final rwaFuturesSessionClosedProvider =
    StateProvider.autoDispose.family<bool, int>((ref, symbolId) => false);
