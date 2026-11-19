import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_cashback_records_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_pagination_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

class MSXXCardCashbackRecordsWidget extends StatefulWidget {
  final String cardNo;

  const MSXXCardCashbackRecordsWidget({
    Key? key,
    required this.cardNo,
  }) : super(key: key);

  @override
  State<MSXXCardCashbackRecordsWidget> createState() =>
      _MSXXCardCashbackRecordsWidgetState();
}

class _MSXXCardCashbackRecordsWidgetState
    extends State<MSXXCardCashbackRecordsWidget>
    with AutomaticKeepAliveClientMixin {
  late final MSXXCardCashbackRecordsController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller =
        Get.isRegistered<MSXXCardCashbackRecordsController>(tag: widget.cardNo)
            ? Get.find<MSXXCardCashbackRecordsController>(tag: widget.cardNo)
            : Get.put(MSXXCardCashbackRecordsController(), tag: widget.cardNo);
    _controller.initLoad(widget.cardNo);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Obx(() {
      if (_controller.isLoading.value && _controller.records.isEmpty) {
        return const Center(child: MSXLogoLoadingIndicator());
      }

      if (_controller.records.isEmpty) {
        return MSXXCardEmptyListPlaceholder(
          title: context.l10n().no_data,
        );
      }

      return Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              itemCount: _controller.records.length,
              itemBuilder: (context, index) {
                final record = _controller.records[index];
                return _buildCashbackRecordItem(context, record);
              },
            ),
          ),
          MSXPaginationWidget(
            currentPage: _controller.currentPage.value,
            totalPages: _controller.totalPages.value,
            onPageChanged: (page) {
              _controller.loadPage(page);
            },
          ),
        ],
      );
    });
  }

  String _formatAmount(dynamic amount, dynamic currency) {
    if (amount == null || amount.toString().isEmpty) return '-';
    return '${amount.toString()} ${currency?.toString() ?? 'USD'}';
  }

  Widget _buildCashbackRecordItem(
      BuildContext context, Map<String, dynamic> record) {
    final cashbackAmountStr =
        _formatAmount(record['cashbackAmount'], record['cashbackCurrency']);
    final tradeAmountStr =
        _formatAmount(record['tradeAmount'], record['tradeCurrency']);
    final settleAmountStr =
        _formatAmount(record['settleAmount'], record['settleCurrency']);

    // Date formatting
    String tradeTimeStr = '-';
    if (record['tradeTime'] != null) {
      final intTime = int.tryParse(record['tradeTime'].toString());
      if (intTime != null) {
        tradeTimeStr = noTranslateTimeFormat(intTime);
      } else {
        tradeTimeStr = record['tradeTime'].toString();
      }
    }

    final isDark = Get.isDarkMode;
    final statusBgColor =
        isDark ? const Color(0xFF33373D) : const Color(0xFFF2F4F6);
    const statusTextColor = Color(0xFF87909F);

    return Container(
      margin: const EdgeInsets.only(bottom: 0.0),
      padding: const EdgeInsets.only(top: 16.0, bottom: 16.0),
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border(
          bottom: BorderSide(
            color: context.cvColors().borderSubtle,
            width: 1.0,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '+$cashbackAmountStr',
                style: context.fontTextStyle(
                  fontSize: 20,
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: Text(
                  context
                      .l10n()
                      .xcard_card_cashback, // "Consumption" equivalent
                  style: context.fontTextStyle(
                    fontSize: 12,
                    color: statusTextColor,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          _buildDetailRow(
              context, context.l10n().msx_pay_order_num, record['tradeNo']),
          _buildDetailRow(
              context, context.l10n().xcard_card_number, record['cardNumber']),
          _buildDetailRow(
            context,
            context.l10n().xcard_transaction_type,
            MSXXCardAuthTransactionsController.formatTransactionType(
              record['type'],
              authTypeLabel: context.l10n().xcard_auth_type,
              emptyFallback: context.l10n().xcard_auth_type,
            ),
          ),
          _buildDetailRow(context, context.l10n().amount, tradeAmountStr),
          _buildDetailRow(
              context, context.l10n().xcard_settle_amount, settleAmountStr),
          _buildDetailRow(
              context, context.l10n().xcard_trade_time, tradeTimeStr),
          _buildDetailRow(
              context, context.l10n().xcard_description, record['description']),
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.fontTextStyle(
              fontSize: 12,
              color: context.cvColors().textSecond,
              fontWeight: MSXFontWeightXT.regular,
            ),
          ),
          const SizedBox(width: 16.0),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              textAlign: TextAlign.right,
              style: context.fontTextStyle(
                fontSize: 12,
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
