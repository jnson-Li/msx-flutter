import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

class MSXXCardAuthTransactionsController extends GetxController {
  MSXXCardAuthTransactionsController({
    MSXXCardRepository? repository,
  }) : _repository = repository ??
            (Get.isRegistered<MSXXcardController>()
                ? Get.find<MSXXcardController>().repository
                : MSXXCardRepository());

  final MSXXCardRepository _repository;

  var transactions = <Map<String, dynamic>>[].obs;
  var isLoading = false.obs;
  var currentPage = 1.obs;
  var totalPages = 1.obs;
  var totalCount = 0.obs;

  final int _pageSize = 10;
  String? _currentCardNo;

  void initLoad(String? cardNo) {
    if (cardNo == null || cardNo.isEmpty) return;
    _currentCardNo = cardNo;
    currentPage.value = 1;
    transactions.clear();
    _loadData();
  }

  void loadPage(int page) {
    if (isLoading.value || _currentCardNo == null) return;
    if (page < 1 || page > totalPages.value) return;
    if (page == currentPage.value) return;
    currentPage.value = page;
    _loadData();
  }

  Future<void> _loadData() async {
    isLoading.value = true;

    try {
      final res = await _repository.xcardCardAuthTransaction({
        'pageIndex': currentPage.value,
        'pageSize': _pageSize,
        'card_no': _currentCardNo,
      });

      // 兼容 MSXRequest 解包后的 data Map 与原始包含 data 外层的响应结构
      if (res is Map) {
        final Map<String, dynamic> payload = res['data'] is Map
            ? Map<String, dynamic>.from(res['data'] as Map)
            : Map<String, dynamic>.from(res);
        final List<dynamic> list = payload['list'] as List<dynamic>? ?? [];
        final int count = int.tryParse(payload['count']?.toString() ?? '0') ?? 0;

        totalCount.value = count;
        final int computedPages = (count + _pageSize - 1) ~/ _pageSize;
        totalPages.value = computedPages > 0 ? computedPages : 1;

        transactions.value = list
            .whereType<Map>()
            .map((e) => _transformTransactionData(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      debugPrint('Load auth transactions failed: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// 解析卡授权交易类型展示文案（对齐 Web `CardAuthTransactions.jsx`：`apiData.type === 'auth' ? t('xcard_auth_type') : apiData.type`）
  static String resolveTransactionTypeText(
    BuildContext context,
    dynamic rawType,
  ) {
    final typeStr = rawType?.toString().trim() ?? '';
    if (typeStr.isEmpty || typeStr == '-') {
      return '-';
    }
    if (typeStr.toLowerCase() == 'auth') {
      return context.l10n().xcard_auth_type;
    }
    return typeStr;
  }

  Map<String, dynamic> _transformTransactionData(Map<String, dynamic> apiData) {
    // 保留后端原始类型值（如 'auth'），由 UI 层结合当前语言环境渲染为多语言文案
    final rawType = apiData['type']?.toString().trim() ?? '';
    final String typeStr = rawType.isNotEmpty ? rawType : '-';

    final settleAndCrossBoard = _computeSettleAndCrossBoardFee(apiData);

    final feeVal =
        Decimal.tryParse(apiData['fee']?.toString() ?? '0') ?? Decimal.zero;
    final showFee = feeVal != Decimal.zero;

    final transactionTime = apiData['transactionTime'];
    final settleDate = apiData['settleDate'];

    final timeStr = transactionTime != null
        ? noTranslateTimeFormat(int.parse(transactionTime.toString()),
            newPattern: 'yyyy-MM-dd HH:mm:ss')
        : '-';

    final dateStr = settleDate != null
        ? noTranslateTimeFormat(int.parse(settleDate.toString()),
            newPattern: 'yyyy-MM-dd')
        : '-';

    return {
      'amount': _formatAmount(apiData['amount'], apiData['currency']),
      'merchant': apiData['merchantName']?.toString() ?? '-',
      'transactionId': apiData['trade_no']?.toString() ?? '-',
      'cardNumber': _formatCardNumber(apiData['card_number']?.toString()),
      'type': typeStr,
      'paymentAmount': _authorizedAmountCustom(apiData),
      'fee': _formatAmount(apiData['fee'], apiData['feeCurrency']),
      'showFee': showFee,
      'totalAmount': settleAndCrossBoard['totalAmount'],
      'showCrossBoardFee': settleAndCrossBoard['showCrossBoardFee'],
      'crossBoardFeeFormatted': settleAndCrossBoard['crossBoardFeeFormatted'],
      'billDate': dateStr,
      'billAmount': _formatAmount(apiData['amount'], apiData['currency']),
      'description': apiData['description']?.toString() ?? '',
      'transactionTime': timeStr,
      'status': apiData['status']?.toString() ?? '',
    };
  }

  String _formatAmount(dynamic amount, dynamic currency) {
    final amtStr = amount?.toString();
    if (amtStr == null || amtStr.isEmpty) return '-';
    final currStr = currency?.toString() ?? 'USD';
    return '$amtStr $currStr';
  }

  String _formatCardNumber(String? cardNumber) {
    if (cardNumber == null || cardNumber == '0' || cardNumber.isEmpty) {
      return '-';
    }
    if (cardNumber.contains('*')) return cardNumber;
    if (cardNumber.length >= 8) {
      final firstFour = cardNumber.substring(0, 4);
      final lastFour = cardNumber.substring(cardNumber.length - 4);
      return '$firstFour******$lastFour';
    }
    return cardNumber;
  }

  Map<String, dynamic> _computeSettleAndCrossBoardFee(
      Map<String, dynamic> apiData) {
    final settleAmount =
        Decimal.tryParse(apiData['settleAmount']?.toString() ?? '0') ??
            Decimal.zero;
    final settleCurrency = apiData['settleCurrency']?.toString();

    final crossBoardFee =
        Decimal.tryParse(apiData['crossBoardFee']?.toString() ?? '0') ??
            Decimal.zero;
    final crossBoardFeeCurrency = apiData['crossBoardFeeCurrency']?.toString();

    final currency = apiData['currency']?.toString();

    final hasCrossBoardFee = crossBoardFee > Decimal.zero;
    final isUsd = currency == null || currency.toUpperCase() == 'USD';

    final isCaseC =
        settleAmount == Decimal.zero || settleCurrency != crossBoardFeeCurrency;

    String totalAmountStr;
    bool showCrossBoardFee = false;

    if (hasCrossBoardFee && !isCaseC) {
      if (isUsd) {
        totalAmountStr = _formatAmount(settleAmount.toString(), settleCurrency);
        showCrossBoardFee = true;
      } else {
        totalAmountStr = _formatAmount(
            (crossBoardFee + settleAmount).toString(), settleCurrency);
        showCrossBoardFee = false;
      }
    } else {
      totalAmountStr = _formatAmount(settleAmount.toString(), settleCurrency);
    }

    return {
      'totalAmount': totalAmountStr,
      'showCrossBoardFee': showCrossBoardFee,
      'crossBoardFeeFormatted': showCrossBoardFee
          ? _formatAmount(crossBoardFee.toString(), crossBoardFeeCurrency)
          : null,
    };
  }

  String _authorizedAmountCustom(Map<String, dynamic> apiData) {
    final currency = apiData['currency']?.toString();
    final isUsd = currency == null || currency.toUpperCase() == 'USD';

    final authorizedAmount =
        Decimal.tryParse(apiData['authorizedAmount']?.toString() ?? '0') ??
            Decimal.zero;
    final authorizedCurrency = apiData['authorizedCurrency']?.toString();

    final crossBoardFee =
        Decimal.tryParse(apiData['crossBoardFee']?.toString() ?? '0') ??
            Decimal.zero;
    final crossBoardFeeCurrency = apiData['crossBoardFeeCurrency']?.toString();

    if (authorizedAmount > Decimal.zero &&
        authorizedCurrency == crossBoardFeeCurrency &&
        !isUsd) {
      return _formatAmount(
          (authorizedAmount + crossBoardFee).toString(), authorizedCurrency);
    } else {
      return _formatAmount(authorizedAmount.toString(), authorizedCurrency);
    }
  }
}
