import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_pagination_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

class MSXXCardAuthTransactionsWidget extends StatefulWidget {
  final String cardNo;
  final MSXXCardRepository? repository;

  const MSXXCardAuthTransactionsWidget({
    Key? key,
    required this.cardNo,
    this.repository,
  }) : super(key: key);

  @override
  State<MSXXCardAuthTransactionsWidget> createState() =>
      _MSXXCardAuthTransactionsWidgetState();
}

class _MSXXCardAuthTransactionsWidgetState
    extends State<MSXXCardAuthTransactionsWidget>
    with AutomaticKeepAliveClientMixin {
  late final MSXXCardAuthTransactionsController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller =
        Get.isRegistered<MSXXCardAuthTransactionsController>(tag: widget.cardNo)
            ? Get.find<MSXXCardAuthTransactionsController>(tag: widget.cardNo)
            : Get.put(
                MSXXCardAuthTransactionsController(
                  repository: widget.repository,
                ),
                tag: widget.cardNo,
              );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.initLoad(widget.cardNo);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Obx(() {
      if (_controller.isLoading.value && _controller.transactions.isEmpty) {
        return const Center(child: MSXLogoLoadingIndicator());
      }

      if (_controller.transactions.isEmpty) {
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
              itemCount: _controller.transactions.length,
              itemBuilder: (context, index) {
                final transaction = _controller.transactions[index];
                return _buildTransactionItem(context, transaction);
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

  Widget _buildTransactionItem(
      BuildContext context, Map<String, dynamic> transaction) {
    final status = transaction['status']?.toString() ?? 'succeed';
    String statusText;
    Color statusBgColor;
    Color statusTextColor;

    final isDark = Get.isDarkMode;

    if (status == 'authorized' || status == 'processing') {
      statusText = context.l10n().xcard_auth_status;
      statusBgColor =
          isDark ? const Color(0xFF33373D) : const Color(0xFFF2F4F6);
      statusTextColor = const Color(0xFF87909F);
    } else if (status == 'failed' || status == 'fail') {
      statusText = context.l10n().failed;
      statusBgColor =
          isDark ? const Color(0xFF381015) : const Color(0xFFFEF2F2);
      statusTextColor = const Color(0xFFEF4444);
    } else {
      statusText = context.l10n().xcard_success;
      statusBgColor =
          isDark ? const Color(0xFF022B1B) : const Color(0xFFF0FDF4);
      statusTextColor = const Color(0xFF22C55E);
    }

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
          // Amount and Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                transaction['amount']?.toString() ?? '',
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
                  statusText,
                  style: context.fontTextStyle(
                    fontSize: 12,
                    color: statusTextColor,
                    fontWeight: MSXFontWeightXT.medium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          // Merchant
          Container(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                transaction['merchant']?.toString() ?? '',
                style: context.fontTextStyle(
                  fontSize: 14,
                  color: context.cvColors().textFirst,
                  fontWeight: MSXFontWeightXT.regular,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12.0),
          // Details
          _buildDetailRow(context, context.l10n().xcard_transaction_id,
              transaction['transactionId']),
          _buildDetailRow(context, context.l10n().xcard_card_number,
              transaction['cardNumber']),
          _buildDetailRow(
            context,
            context.l10n().xcard_transaction_type,
            MSXXCardAuthTransactionsController.formatTransactionType(
              transaction['type'],
              authTypeLabel: context.l10n().xcard_auth_type,
            ),
          ),
          _buildDetailRow(context, context.l10n().xcard_auth_amount,
              transaction['paymentAmount']),

          if (transaction['showFee'] == true)
            _buildDetailRow(
                context, context.l10n().xcard_auth_fee, transaction['fee']),

          if (transaction['showCrossBoardFee'] == true)
            _buildDetailRow(context, context.l10n().xcard_cross_board_fee,
                transaction['crossBoardFeeFormatted']),

          _buildDetailRow(context, context.l10n().xcard_settle_amount,
              transaction['totalAmount']),
          _buildDetailRow(context, context.l10n().xcard_settle_time,
              transaction['billDate']),
          _buildDetailRow(context, context.l10n().xcard_consume_amount,
              transaction['billAmount']),

          if (transaction['description'] != null &&
              transaction['description'].toString().isNotEmpty)
            _buildDetailRow(context, context.l10n().xcard_description,
                transaction['description']),

          _buildDetailRow(context, context.l10n().xcard_trade_time,
              transaction['transactionTime']),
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
              value?.toString() ?? '',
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
