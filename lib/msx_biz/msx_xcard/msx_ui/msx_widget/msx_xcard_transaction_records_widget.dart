import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_pagination_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_preview.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

class MSXXCardTransactionRecordsWidget extends StatefulWidget {
  final String cardNo;
  final ValueChanged<MSXXCardTransactionPreviewData>? onTransactionSelected;

  const MSXXCardTransactionRecordsWidget({
    Key? key,
    required this.cardNo,
    this.onTransactionSelected,
  }) : super(key: key);

  @override
  State<MSXXCardTransactionRecordsWidget> createState() =>
      _MSXXCardTransactionRecordsWidgetState();
}

class _MSXXCardTransactionRecordsWidgetState
    extends State<MSXXCardTransactionRecordsWidget>
    with AutomaticKeepAliveClientMixin {
  late final MSXXCardTransactionRecordsController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller =
        Get.put(MSXXCardTransactionRecordsController(), tag: widget.cardNo);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.initLoad(widget.cardNo);
    });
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
                final preview =
                    MSXXCardTransactionPreviewData.fromRecord(record);
                final item =
                    _buildTransactionRecordItem(context, record, preview);
                final onSelected = widget.onTransactionSelected;
                if (onSelected == null) return item;
                return Material(
                  type: MaterialType.transparency,
                  child: InkWell(onTap: () => onSelected(preview), child: item),
                );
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

  Widget _buildTransactionRecordItem(
    BuildContext context,
    Map<String, dynamic> record,
    MSXXCardTransactionPreviewData preview,
  ) {
    final status = preview.status;
    final statusText = preview.statusLabel(context);
    Color statusBgColor;
    Color statusTextColor;
    final isDark = Get.isDarkMode;

    if (status == 'processing') {
      statusBgColor =
          isDark ? const Color(0xFF33373D) : const Color(0xFFF2F4F6);
      statusTextColor = const Color(0xFF87909F);
    } else if (status == 'fail') {
      statusBgColor =
          isDark ? const Color(0xFF381015) : const Color(0xFFFEF2F2);
      statusTextColor = const Color(0xFFEF4444);
    } else {
      statusBgColor =
          isDark ? const Color(0xFF022B1B) : const Color(0xFFF0FDF4);
      statusTextColor = const Color(0xFF22C55E);
    }

    final typeText = preview.typeLabel(context);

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record['amount']?.toString() ?? '',
                      style: context.fontTextStyle(
                        fontSize: 20,
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      typeText,
                      style: context.fontTextStyle(
                        fontSize: 12,
                        color: context.cvColors().textSecond,
                        fontWeight: MSXFontWeightXT.regular,
                      ),
                    ),
                  ],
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
          const SizedBox(height: 12.0),
          _buildDetailRow(context, context.l10n().xcard_transaction_id,
              record['transactionId']),
          _buildDetailRow(
              context, context.l10n().xcard_card_number, record['cardNumber']),
          _buildDetailRow(
              context, context.l10n().xcard_transaction_type, typeText),
          _buildDetailRow(
              context, context.l10n().xcard_auth_fee, record['fee']),
          _buildDetailRow(context, context.l10n().amount, record['amount']),
          _buildDetailRow(context, context.l10n().actual_amount_obtained,
              record['receivedAmount']),
          _buildDetailRow(context, context.l10n().xcard_trade_time,
              record['transactionTime']),
          _buildCardholderRow(context, record['cardholderName']),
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

  Widget _buildCardholderRow(BuildContext context, dynamic name) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().identity_verification_name,
            style: context.fontTextStyle(
              fontSize: 12,
              color: context.cvColors().textSecond,
              fontWeight: MSXFontWeightXT.regular,
            ),
          ),
          const SizedBox(width: 16.0),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () {
                  if (_controller.holderVisible.value) {
                    _controller.toggleHolderVisible();
                  } else {
                    final dialogKey = GlobalKey<MSXXCardVerifyDialogState>();
                    showXCardVerifyDialog(
                      context,
                      dialogKey: dialogKey,
                      title: context.l10n().xcard_view_sensitive_info_title,
                      subtitle: MSXGlobalTransferStrings.tr(
                        context,
                        'xcard_verify_google_view_holder_desc',
                      ),
                      repository: _controller.repository,
                      onConfirm: (code) async {
                        final errorMsg = await _controller.verifyHolderView(
                          cardNo: _controller.currentCardNo ?? '',
                          twoFACode: code,
                        );
                        if (errorMsg == null) {
                          dialogKey.currentState?.closeDialog();
                        } else {
                          dialogKey.currentState?.showErrorMsg(errorMsg);
                        }
                      },
                    );
                  }
                },
                child: Obx(() {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _getMaskedName(name?.toString() ?? '',
                            _controller.holderVisible.value),
                        style: context.fontTextStyle(
                          fontSize: 12,
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium,
                        ),
                      ),
                      const SizedBox(width: 4.0),
                      SvgPicture.asset(
                        _controller.holderVisible.value
                            ? MsximageAsset.assetSvgMsxSecurityEyeOpen
                            : MsximageAsset.assetSvgMsxSecurityEyeClose,
                        width: 16.0,
                        height: 16.0,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 脱敏持卡人姓名：对空白字符串与占位符做边界保护，防止分词后数组越界
  String _getMaskedName(String name, bool visible) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == '-') return '-';
    if (visible) return trimmed;

    final isCjk =
        RegExp(r'[\u4e00-\u9fff\u3040-\u30ff\uac00-\ud7a3]').hasMatch(trimmed);

    if (isCjk) {
      final chars = trimmed.replaceAll(RegExp(r'\s+'), '').split('');
      if (chars.isEmpty) return '-';
      if (chars.length == 1) return chars[0];
      if (chars.length == 2) return '${chars[0]}*';
      return '${chars[0]}*${chars[chars.length - 1]}';
    } else {
      final parts =
          trimmed.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
      if (parts.isEmpty) return '-';
      if (parts.length == 1) return parts[0];
      return '* ${parts[parts.length - 1]}';
    }
  }
}
