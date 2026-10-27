import 'package:flutter/material.dart';
import 'package:msx/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

/// RWA 独立开户组件，固定账户市场，其他场景无需传入或判断合约类型。
/// 开户表单、地区邀请码和提交校验复用普通合约实现，标题使用 RWA 本地化文案。
class MSXRwaFuturesOpenAccountWidget extends StatelessWidget {
  const MSXRwaFuturesOpenAccountWidget({
    super.key,
    required this.needAuthCode,
    this.needReadRiskBook = false,
    this.onOpened,
  });

  final bool needAuthCode;
  final bool needReadRiskBook;
  final VoidCallback? onOpened;

  @override
  Widget build(BuildContext context) => MSXOpenFuturesAccountDialog(
        coinType: MSXKlineMarketType.rwaFutures,
        needAuthCode: needAuthCode,
        needReadRiskBook: needReadRiskBook,
        onTapOpen: onOpened,
      );
}
