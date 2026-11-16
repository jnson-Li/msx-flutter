import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_widgets/msx_common_tips_bottom_sheet.dart';

/// 交易页资金费用说明：沿用当前市场和币对打开合约信息的资金费率首个 Tab。
void showFuturesFundingFeeDialog(
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required String symbol,
  required String collectionInterval,
}) {
  // 在弹窗打开时固定导航参数，避免后台切币后跳到另一币对；先关闭弹窗再导航。
  final location = MSXJCFuturesRouters.inforsPage(
      coinType: coinType, symbol: symbol, index: '0');
  showCommonTipsBottomSheetDialog(
    context,
    title: context.l10n().funding_fee,
    content: context.l10n().flutter_funding_rates_tips_new.format([
      collectionInterval,
    ]),
    linkText: ' ${context.l10n().learn_more}',
    linkCallBack: () {
      if (!context.mounted) return;
      Navigator.of(context).pop();
      context.push(location);
    },
    useInverseButtonStyle: true,
  );
}
