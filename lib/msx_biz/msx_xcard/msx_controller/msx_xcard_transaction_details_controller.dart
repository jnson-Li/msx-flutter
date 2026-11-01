import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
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

  final isLoading = true.obs;
  final isRefreshing = false.obs;
  final cardInfo = {}.obs;

  String cardNo = '';
  String cardNumber = '';

  Future<void> fetchCardDetail({bool isRefresh = false}) async {
    if (cardNo.isEmpty && cardNumber.isEmpty) return;

    if (isRefresh) {
      isRefreshing.value = true;
    } else {
      isLoading.value = true;
    }

    try {
      final res = await _repository.cardDetailInfoV2({
        "cardNo": cardNo,
        "cardNumber": cardNumber,
      });

      if (res is Map) {
        cardInfo.value = Map<dynamic, dynamic>.from(res);
      } else {
        XCMToast.message('Error: Failed to load card details');
      }
    } catch (e) {
      // 统一通过脱敏异常映射提取可读业务错误，避免直接向 Toast 输出原始异常堆栈或响应串
      final actionRes = MSXXCardRepository.mapActionException(
        e,
        operation: 'fetchCardDetail',
      );
      XCMToast.message(
        actionRes.errorMessage ?? 'Error: Failed to load card details',
      );
    } finally {
      isLoading.value = false;
      isRefreshing.value = false;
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
        return 'Card number is required';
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
        return actionRes.errorMessage ?? 'Verification failed, please try again';
      }

      if (res != null) {
        final payload = (res is Map &&
                res['data'] is Map &&
                (res.containsKey('code') || res.containsKey('msg')))
            ? res['data'] as Map
            : (res is Map ? res : null);
        cardPrivacyInfo.value =
            payload != null ? Map<String, dynamic>.from(payload) : null;
      }
      return null; // success
    } catch (e) {
      final actionRes = MSXXCardRepository.mapActionException(
        e,
        operation: 'verifyCardPrivacy',
      );
      return actionRes.errorMessage ?? 'Verification failed, please try again';
    }
  }

  void togglePrivacyInfo() {
    if (cardPrivacyInfo.value != null) {
      cardPrivacyInfo.value = null; // hide
    }
  }

  void clearPrivacyInfo() {
    cardPrivacyInfo.value = null;
  }
}
