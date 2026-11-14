import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// 按交易对发布市价限制：休市或 canPlaceOrder=false；页面销毁后自动释放。
final rwaFuturesSessionClosedProvider =
    StateProvider.autoDispose.family<bool, int>((ref, symbolId) => false);

/// 实际市场时段独立于下单许可，用于区分真实休市与盘中权限限制。
final rwaFuturesMarketSessionProvider =
    StateProvider.autoDispose.family<MSXMarketSession?, int>((ref, symbolId) => null);
