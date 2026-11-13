import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

class MSXXCardTransactionRecordsController extends GetxController {
  final MSXXCardRepository _repository;

  MSXXCardRepository get repository => _repository;

  MSXXCardTransactionRecordsController({
    MSXXCardRepository? repository,
  }) : _repository = repository ??
            (Get.isRegistered<MSXXcardController>()
                ? Get.find<MSXXcardController>().repository
                : MSXXCardRepository());

  var records = <Map<String, dynamic>>[].obs;
  var isLoading = false.obs;
  var currentPage = 1.obs;
  var totalPages = 1.obs;
  var totalCount = 0.obs;
  var holderVisible = false.obs;

  final int _pageSize = 10;

  String? currentCardNo;

  void initLoad(String? cardNo) {
    if (cardNo == null || cardNo.isEmpty) return;
    currentCardNo = cardNo;
    currentPage.value = 1;
    holderVisible.value = false;
    records.clear();
    _loadData();
  }

  void loadPage(int page) {
    if (isLoading.value || currentCardNo == null) return;
    if (page < 1 || page > totalPages.value) return;
    if (page == currentPage.value) return;
    currentPage.value = page;
    _loadData();
  }

  Future<void> _loadData() async {
    isLoading.value = true;

    try {
      final res = await _repository.cardOperationTransaction({
        'pageIndex': currentPage.value,
        'pageSize': _pageSize,
        'card_no': currentCardNo,
      });

      if (res != null) {
        final List<dynamic> list = res['list'] ?? [];
        final int count = res['count'] ?? 0;

        totalCount.value = count;
        int computedPages = (count / _pageSize).ceil();
        totalPages.value = computedPages > 0 ? computedPages : 1;

        records.value = list
            .map((item) => _transformRecordData(item is Map
                ? Map<String, dynamic>.from(item)
                : item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('Failed to load transaction records: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<String?> verifyHolderView({
    required String cardNo,
    String? cardNumber,
    required String twoFACode,
  }) async {
    try {
      if ((cardNumber == null || cardNumber.isEmpty) && cardNo.isEmpty) {
        return MSXGlobalTransferStrings.tr(
          Get.context,
          'xcard_err_card_number_required',
        );
      }

      final res = await _repository.xcardCardPrivacy({
        'cardNo': cardNo,
        'cardNumber': cardNumber,
        'twoFACode': twoFACode,
      });

      if (res is Map &&
          res.containsKey('code') &&
          res['code'] != 0 &&
          res['code'] != '0' &&
          res['code'] != 200 &&
          res['code'] != '200') {
        final actionRes = MSXXCardRepository.parseActionResponse(res);
        return actionRes.errorMessage ??
            MSXGlobalTransferStrings.tr(
              Get.context,
              'xcard_err_verify_failed_retry',
            );
      }

      holderVisible.value = true;
      return null; // success
    } catch (e) {
      final actionRes = MSXXCardRepository.mapActionException(
        e,
        operation: 'verifyHolderView',
      );
      return actionRes.errorMessage ??
          MSXGlobalTransferStrings.tr(
            Get.context,
            'xcard_err_verify_failed_retry',
          );
    }
  }

  void toggleHolderVisible() {
    holderVisible.value = !holderVisible.value;
  }

  Map<String, dynamic> _transformRecordData(Map<String, dynamic> apiData) {
    try {
      // 实际到账金额使用纯 Decimal 解析与格式化，禁止调用 toDouble() 产生二进制浮点舍入误差
      final rawReceived = apiData['received_amount']?.toString().trim() ?? '';
      final parsedReceived = Decimal.tryParse(rawReceived);
      final receivedStr = parsedReceived != null
          ? MSXXCardRechargeController.formatCleanDecimal(parsedReceived)
          : (rawReceived.isNotEmpty ? rawReceived : '0');
      return {
        'amount': _formatAmount(apiData['amt']),
        'receivedAmount': _formatAmount(receivedStr),
        'transactionId': apiData['order_no']?.toString().isNotEmpty == true
            ? apiData['order_no']
            : '-',
        'cardNumber': apiData['card_number']?.toString().isNotEmpty == true
            ? apiData['card_number']
            : '-',
        'type': apiData['type'],
        'fee': _formatAmount(apiData['fee']),
        'totalAmount': _formatAmount(apiData['amt']),
        'transactionTime': apiData['created_by'] != null
            ? noTranslateTimeFormat(
                int.tryParse(apiData['created_by'].toString()) ?? 0)
            : '-',
        'billAmount':
            apiData['amt'] != null ? _formatAmount(apiData['amt']) : null,
        'status': apiData['status'],
        'cardholderName':
            _formatCardholderName(apiData['firstName'], apiData['lastName']) ??
                (apiData['card_holder_name']?.toString().trim() ?? ''),
      };
    } catch (e, stack) {
      debugPrint('Transform error: $e\n$stack');
      return {
        'amount': '-',
        'receivedAmount': '-',
        'transactionId': '-',
        'cardNumber': '-',
        'type': '-',
        'fee': '-',
        'totalAmount': '-',
        'transactionTime': '-',
        'status': 'success',
        'cardholderName': '-'
      };
    }
  }

  String _formatAmount(dynamic amount, {String currency = 'USD'}) {
    if (amount == null) return '-';
    return '$amount $currency';
  }

  // 拼接持卡人姓名：过滤空白字符串，避免 firstName/lastName 为空串时生成纯空格而阻断回退字段
  String? _formatCardholderName(dynamic firstName, dynamic lastName) {
    final first = firstName?.toString().trim() ?? '';
    final last = lastName?.toString().trim() ?? '';
    if (first.isEmpty && last.isEmpty) {
      return null;
    }
    return [first, last].where((e) => e.isNotEmpty).join(' ');
  }
}
