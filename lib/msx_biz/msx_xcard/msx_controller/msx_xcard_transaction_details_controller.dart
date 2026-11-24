import 'dart:async';

import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXXCardTransactionDetailsController extends GetxController {
  final MSXXCardRepository _repository;

  MSXXCardRepository get repository => _repository;

  MSXXCardTransactionDetailsController({
    MSXXCardRepository? repository,
  }) : _repository = repository ??
            (Get.isRegistered<MSXXcardController>()
                ? Get.find<MSXXcardController>().repository
                : MSXXCardRepository());

  final isLoading = false.obs;
  final isRefreshing = false.obs;
  final cardInfo = {}.obs;

  String cardNo = '';
  String cardNumber = '';

  /// 从首页卡列表缓存预填基础卡片信息，实现详情页进入秒开，再由接口静默刷新最新字段
  void seedInitialCardInfoIfAvailable() {
    if (cardInfo.isNotEmpty || !Get.isRegistered<MSXXcardController>()) return;
    final list = Get.find<MSXXcardController>().cardList;
    final targetNo = cardNo.trim();
    final targetNum = cardNumber.trim();
    for (final item in list) {
      if (item is! Map) continue;
      final itemNo = (item['card_no'] ?? item['cardNo'] ?? '').toString().trim();
      final itemNum =
          (item['cardNumber'] ?? item['card_number'] ?? '').toString().trim();
      final matchedNo = targetNo.isNotEmpty && itemNo == targetNo;
      final matchedNum = targetNum.isNotEmpty && itemNum == targetNum;
      if (matchedNo || matchedNum) {
        cardInfo.value = Map<dynamic, dynamic>.from(item);
        break;
      }
    }
  }

  /// 缓存持卡人详情（包含修改持卡人姓名所需的 `merchantOrderNo`）
  Map<String, dynamic>? holderDetail;
  int _fetchCardSeq = 0;

  static Map<dynamic, dynamic> _unwrapResponseMap(Map<dynamic, dynamic> res) {
    if (res['data'] is Map &&
        (res.containsKey('code') ||
            res.containsKey('msg') ||
            res.containsKey('success'))) {
      return res['data'] as Map<dynamic, dynamic>;
    }
    return res;
  }

  Future<void> fetchCardDetail({bool isRefresh = false}) async {
    if (cardNo.isEmpty && cardNumber.isEmpty) return;
    final int seq = ++_fetchCardSeq;
    final String reqCardNo = cardNo;
    final String reqCardNumber = cardNumber;
    if (!isRefresh) {
      holderDetail = null;
    }

    if (isRefresh) {
      isRefreshing.value = true;
    }

    try {
      final res = await _repository.cardDetailInfoV2({
        "cardNo": reqCardNo,
        "cardNumber": reqCardNumber,
      });
      if (seq != _fetchCardSeq ||
          reqCardNo != cardNo ||
          reqCardNumber != cardNumber ||
          isClosed) {
        return;
      }

      if (res is Map) {
        final nextInfo = Map<dynamic, dynamic>.from(_unwrapResponseMap(res));
        if (nextInfo['holderId']?.toString() !=
            holderDetail?['holderId']?.toString()) {
          holderDetail = null;
        }
        cardInfo.value = nextInfo;
        // 若卡详情未直接返回邮箱且存在 holderId，后台异步静默拉取持卡人详情补齐邮箱与 merchantOrderNo（不阻塞主详情渲染）
        final wsb = nextInfo['wsbUserInfo'];
        final wsbEmail =
            wsb is Map ? (wsb['email']?.toString().trim() ?? '') : '';
        final directEmail = nextInfo['email']?.toString().trim() ?? '';
        final holderId = nextInfo['holderId'];
        if (holderId != null &&
            holderId.toString().trim().isNotEmpty &&
            wsbEmail.isEmpty &&
            directEmail.isEmpty) {
          unawaited(
            _loadHolderEmailSilently(
              holderId: holderId,
              seq: seq,
              reqCardNo: reqCardNo,
              reqCardNumber: reqCardNumber,
            ),
          );
        }
      } else {
        XCMToast.message(
          MSXGlobalTransferStrings.tr(Get.context, 'xcard_err_load_card_details'),
        );
      }
    } catch (e) {
      if (seq != _fetchCardSeq || isClosed) return;
      // 统一通过脱敏异常映射提取可读业务错误，避免直接向 Toast 输出原始异常堆栈或响应串
      final actionRes = MSXXCardRepository.mapActionException(
        e,
        operation: 'fetchCardDetail',
      );
      XCMToast.message(
        actionRes.errorMessage ??
            MSXGlobalTransferStrings.tr(
              Get.context,
              'xcard_err_load_card_details',
            ),
      );
    } finally {
      if (seq == _fetchCardSeq && !isClosed) {
        isLoading.value = false;
        isRefreshing.value = false;
      }
    }
  }

  /// 后台静默补齐持卡人邮箱，携带请求序列号防止切卡或页面销毁后旧响应回写
  Future<void> _loadHolderEmailSilently({
    required dynamic holderId,
    required int seq,
    required String reqCardNo,
    required String reqCardNumber,
  }) async {
    final detail = await fetchHolderDetail(holderId);
    if (seq != _fetchCardSeq ||
        reqCardNo != cardNo ||
        reqCardNumber != cardNumber ||
        isClosed) {
      return;
    }
    final holderEmail = detail?['email']?.toString().trim() ?? '';
    if (holderEmail.isNotEmpty) {
      cardInfo['email'] = holderEmail;
      cardInfo.refresh();
    }
  }

  void refreshCardDetail() {
    fetchCardDetail(isRefresh: true);
  }

  // --- Privacy Info (CVV/EXP) ---
  var cardPrivacyInfo = Rx<Map<String, dynamic>?>(null);

  Future<String?> verifyCardPrivacy({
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

      if (res != null) {
        final payload = (res is Map &&
                res['data'] is Map &&
                (res.containsKey('code') || res.containsKey('msg')))
            ? res['data'] as Map
            : (res is Map ? res : null);
        cardPrivacyInfo.value =
            payload != null ? Map<String, dynamic>.from(payload) : null;
        if (payload != null) {
          final pFirst = payload['firstName']?.toString().trim() ?? '';
          final pLast = payload['lastName']?.toString().trim() ?? '';
          bool updated = false;
          if (pFirst.isNotEmpty) {
            cardInfo['firstName'] = pFirst;
            updated = true;
          }
          if (pLast.isNotEmpty) {
            cardInfo['lastName'] = pLast;
            updated = true;
          }
          if (updated) {
            cardInfo.refresh();
          }
        }
      }
      return null; // success
    } catch (e) {
      final actionRes = MSXXCardRepository.mapActionException(
        e,
        operation: 'verifyCardPrivacy',
      );
      return actionRes.errorMessage ??
          MSXGlobalTransferStrings.tr(
            Get.context,
            'xcard_err_verify_failed_retry',
          );
    }
  }

  /// 查询并缓存持卡人详情（对齐 Web `fetchHolderDetail`：`POST /api/xcard/card/holder/detail`）
  Future<Map<String, dynamic>?> fetchHolderDetail([dynamic rawHolderId]) async {
    final holderIdVal = rawHolderId ?? cardInfo['holderId'];
    final holderIdStr = holderIdVal?.toString().trim() ?? '';
    if (holderIdStr.isEmpty) return null;

    try {
      final parsedId = int.tryParse(holderIdStr) ?? holderIdVal;
      final res = await _repository.getCardHolderDetail({
        'holderId': parsedId,
      });
      if (res is Map) {
        if (res.containsKey('code') &&
            res['code'] != 0 &&
            res['code'] != '0' &&
            res['code'] != 200 &&
            res['code'] != '200') {
          return null;
        }
        final data = res['data'] is Map ? res['data'] as Map : res;
        holderDetail = Map<String, dynamic>.from(data);
        return holderDetail;
      }
    } catch (e) {
      debugPrint(
        '[MSXXCardTransactionDetailsController] fetchHolderDetail failed: ${e.runtimeType}',
      );
    }
    return null;
  }

  /// 确保已获取非空的 `merchantOrderNo`（若本地未缓存则主动拉取 `getCardHolderDetail`）
  Future<String?> ensureMerchantOrderNo() async {
    final cached = holderDetail?['merchantOrderNo']?.toString().trim() ?? '';
    if (cached.isNotEmpty) return cached;
    await fetchHolderDetail(cardInfo['holderId']);
    final fetched = holderDetail?['merchantOrderNo']?.toString().trim() ?? '';
    return fetched.isNotEmpty ? fetched : null;
  }

  /// 提交修改持卡人姓名（对齐 Web `submitUpdateHolder`：`POST /api/xcard/card/update/username`）
  Future<MSXXCardActionResult> submitUpdateHolder({
    required String firstName,
    required String lastName,
    required String twoFACode,
  }) async {
    final holderIdStr = cardInfo['holderId']?.toString().trim() ?? '';
    final holderId = int.tryParse(holderIdStr) ?? 0;
    if (holderId <= 0) {
      return MSXXCardActionResult.failure(
        errorMessage: MSXGlobalTransferStrings.tr(
          Get.context,
          'xcard_err_holder_info_missing',
        ),
      );
    }
    final merchantOrderNo = (await ensureMerchantOrderNo())?.trim() ?? '';
    if (merchantOrderNo.isEmpty) {
      return MSXXCardActionResult.failure(
        errorMessage: MSXGlobalTransferStrings.tr(
          Get.context,
          'xcard_err_merchant_order_missing',
        ),
      );
    }

    final result = await _repository.submitUpdateCardUsername(
      firstName: firstName,
      lastName: lastName,
      holderId: holderId,
      merchantOrderNo: merchantOrderNo,
      twoFACode: twoFACode,
    );

    if (result.isSuccess) {
      cardInfo['firstName'] = firstName;
      cardInfo['lastName'] = lastName;
      cardInfo.refresh();

      if (Get.isRegistered<MSXXCardTransactionRecordsController>()) {
        final targetCardNo = cardNo.isNotEmpty
            ? cardNo
            : (cardInfo['card_no'] ?? cardInfo['cardNo'] ?? '').toString();
        Get.find<MSXXCardTransactionRecordsController>().initLoad(targetCardNo);
      }
    }
    return result;
  }

  void togglePrivacyInfo() {
    if (cardPrivacyInfo.value != null) {
      cardPrivacyInfo.value = null; // hide
    }
  }

  void clearPrivacyInfo() {
    cardPrivacyInfo.value = null;
    holderDetail = null;
  }
}
