import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_card_model.dart';

/// 控制器：MSXPayHomeController
class MSXPayCardManagementController extends GetxController {
  final networkRepository = MSXPayRepository();
  RxBool isEdit = false.obs;
  RxBool isLoading = false.obs;
  final cards = <MSXPayCardModel>[].obs;

  void deleteCard() {}

  @override
  void onInit() {
    super.onInit();
    refreshCards(init: true);
  }

  Future<List<MSXPayCardModel>?> refreshCards({bool init = false}) async {
    if (init) {
      isLoading.value = true;
    }
    await Future.delayed(const Duration(seconds: 1));
    isLoading.value = false;
    return [];
    cards.add(MSXPayCardModel(
        id: 0,
        cardNum: '2325543',
        currency: 'USD',
        cardStatus: 1,
        currentUse: 1));

    cards.add(MSXPayCardModel(
        id: 0,
        cardNum: '88888',
        currency: 'USD',
        cardStatus: 0,
        currentUse: 0));

    cards.add(MSXPayCardModel(
        id: 0,
        cardNum: '99999',
        currency: 'USD',
        cardStatus: 1,
        currentUse: 0));

    isLoading.value = false;

    return null;

    List<MSXPayCardModel>? result =
        await networkRepository.getFiatCards(null, null);
    isLoading.value = false;
    if (result != null) {
      cards.assignAll(result);
      return result;
    }
  }

  Future<bool> delCard(MSXPayCardModel card) async {
    MSXLoading.show();
    final result = await networkRepository.delFiatCards(card.id);
    MSXLoading.dismiss();
    if (result) {
      cards.remove(card);
    }
    return result;
  }

  @override
  void onClose() {
    super.onClose();
  }
}
