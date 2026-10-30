import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXXCardTransactionDetailsController extends GetxController {
  final _repository = MSXXCardRepository();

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

      if (res != null) {
        cardInfo.value = res;
      } else {
        XCMToast.message('Error: Failed to load card details');
      }
    } catch (e) {
      XCMToast.message(e.toString());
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

      if (res != null) {
        cardPrivacyInfo.value =
            res is Map ? Map<String, dynamic>.from(res) : null;
      }
      return null; // success
    } catch (e) {
      debugPrint('verifyCardPrivacy error: $e');
      if (e is Map && e['msg'] != null) {
        return e['msg'].toString();
      }
      return e.toString();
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
