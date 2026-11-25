import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 沿用记录列表已格式化的字段，预览不保存卡号或持卡人信息。
class MSXXCardTransactionPreviewData {
  MSXXCardTransactionPreviewData.fromRecord(Map<String, dynamic> record)
      : id = _text(record['transactionId']),
        amount = _text(record['amount']),
        fee = _text(record['fee']),
        receivedAmount = _text(record['receivedAmount']),
        time = _text(record['transactionTime']),
        type = int.tryParse(record['type']?.toString() ?? ''),
        status = record['status']?.toString() ?? 'success';

  final String id;
  final String amount;
  final String fee;
  final String receivedAmount;
  final String time;
  final int? type;
  final String status;

  static String _text(Object? value) {
    final text = value?.toString() ?? '';
    return text.isEmpty ? '-' : text;
  }

  String typeLabel(BuildContext context) {
    switch (type) {
      case 1:
        return context.l10n().xcard_apply_title;
      case 2:
        return context.l10n().commonall_column_tab_receive;
      case 4:
        return context.l10n().futures_deduction;
      case 7:
        return context.l10n().send;
      default:
        return '-';
    }
  }

  String statusLabel(BuildContext context) {
    switch (status) {
      case 'processing':
        return context.l10n().msx_pay_in_progress;
      case 'fail':
        return context.l10n().failed;
      default:
        return context.l10n().xcard_success;
    }
  }
}

class MSXXCardTransactionPreview extends StatelessWidget {
  const MSXXCardTransactionPreview({super.key, this.transaction});

  final MSXXCardTransactionPreviewData? transaction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final record = transaction;
    return SingleChildScrollView(
      key: const Key('xcard_transaction_preview'),
      primary: false,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.xcard_transaction_details,
              style: TextStyle(
                color: colors.textFirst,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (record == null)
            Text(l10n.xcard_transaction_preview_hint,
                style: TextStyle(color: colors.textSecond))
          else ...[
            Text(
              record.amount,
              style: TextStyle(
                color: colors.textFirst,
                fontSize: 28,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(record.statusLabel(context),
                style: TextStyle(color: colors.textSecond)),
            const SizedBox(height: 16),
            _detailRow(context, l10n.xcard_transaction_id, record.id),
            _detailRow(context, l10n.xcard_transaction_type,
                record.typeLabel(context)),
            _detailRow(context, l10n.xcard_auth_fee, record.fee),
            _detailRow(
                context, l10n.actual_amount_obtained, record.receivedAmount),
            _detailRow(context, l10n.xcard_trade_time, record.time),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              child: Text(label, style: TextStyle(color: colors.textSecond))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(color: colors.textFirst)),
          ),
        ],
      ),
    );
  }
}
