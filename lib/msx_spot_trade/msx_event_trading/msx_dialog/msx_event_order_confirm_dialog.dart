import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_alert_bottom_sheet.dart';

import 'package:msx/msx_spot_trade/msx_event_trading/msx_widget/msx_event_gain_icon.dart';

/// 事件合约下单数据模型(测试)
class MSXEventOrderData {
  final String symbol;
  final String timeUnit;
  final String quantity;
  final String bonusPaymentRate;
  final String estimatedEarnings;
  final String paymentAccount;
  final String profit;

  MSXEventOrderData({
    required this.symbol,
    required this.timeUnit,
    required this.quantity,
    required this.bonusPaymentRate,
    required this.estimatedEarnings,
    required this.paymentAccount,
    required this.profit,
  });
}

/// 显示事件合约下单确认弹窗
Future showEventOrderConfirmDialog(
  BuildContext context, {
  required MSXEventOrderData orderData,
  VoidCallback? onConfirm,
}) {
  return showCustomBottomSheet(
    context,
    title: '',
    isShowCancel: false,
    isShowConfirm: false,
    customWidgets: [
      MSXEventOrderConfirmDialog(
        orderData: orderData,
        onConfirm: onConfirm,
      ),
    ],
  );
}

/// 事件合约下单确认弹窗
class MSXEventOrderConfirmDialog extends StatelessWidget {
  const MSXEventOrderConfirmDialog({
    super.key,
    required this.orderData,
    this.onConfirm,
  });

  final MSXEventOrderData orderData;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        // 交易对
        _buildSymbolRow(context, true),
        const SizedBox(height: 16),
        // 信息列表
        _buildInfoList(context),
        const SizedBox(height: 16),
        // 确认按钮
        _buildConfirmButton(context),
      ],
    );
  }

  /// 交易对行
  Widget _buildSymbolRow(BuildContext context, bool isGain) {
    return Row(
      children: [
        const MSXEventGainIcon(isGain: true),
        const SizedBox(width: 8),
        Text(
          orderData.symbol,
          style: context.cvColors().textFirst.s16W500,
        ),
      ],
    );
  }

  /// 信息列表
  Widget _buildInfoList(BuildContext context) {
    // 根据用户涨跌颜色偏好设置获取对应颜色
    final upColor = context.cvColors().positive;
    final downColor = context.cvColors().negative;
    return Column(
      children: [
        _buildInfoRow(
          context,
          label: context.l10n().unit_of_time,
          value: orderData.timeUnit,
        ),
        const SizedBox(height: 8),
        _buildInfoRow(
          context,
          label: context.l10n().count,
          value: orderData.quantity,
        ),
        const SizedBox(height: 8),
        _buildInfoRow( // todo 显示对应的涨跌颜色
          context,
          label: context.l10n().event_bonus_pay_p,
          value: orderData.bonusPaymentRate,
          valueColor: context.cvColors().green,
        ),
        const SizedBox(height: 8),
        _buildInfoRow( //todo 收益要显示 + 或 - ，还要显示对应涨跌颜色
          context,
          label: context.l10n().event_estimated_earnings,
          value: orderData.estimatedEarnings,
          valueColor: context.cvColors().green,
        ),
        const SizedBox(height: 8),
        _buildInfoRow(
          context,
          label: context.l10n().event_account_of_payment,
          value: orderData.paymentAccount,
        ),
      ],
    );
  }

  /// 信息行
  Widget _buildInfoRow(
    BuildContext context, {
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.cvColors().textThird.s14W400,
        ),
        Text(
          value,
          style: (valueColor ?? context.cvColors().textFirst).s14W500,
        ),
      ],
    );
  }

  /// 确认按钮
  Widget _buildConfirmButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: MSXCommonButton(
        context.l10n().confirm,
        height: 40,
        onTap: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          onConfirm?.call();
        },
      ),
    );
  }
}
