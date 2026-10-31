import 'package:flutter/material.dart';
import 'package:msx/msx_widgets/msx_rwa_trade_header_status.dart';

/// 合约保持原有时段解析和占位标识，标签布局与 RWA 现货共用。
class MSXRwaFuturesHeaderStatus extends MSXRwaTradeHeaderStatus {
  const MSXRwaFuturesHeaderStatus({
    super.key,
    required super.session,
    required super.changeRate,
    required super.changeColor,
    super.sessionOf,
    super.loading = false,
  }) : super(loadingPlaceholderKey: skeletonKey);

  static const skeletonKey = Key('rwa_futures_header_status_skeleton');
}
