import 'package:msx/msx_apis/msx_pay/msx_pay_krw_repository.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_card_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_cert/msx_cexpay_kyc_person_tool.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_model/msx_pay_krw_bank_info_model.dart';

class MSXPayKrwBankController extends GetxController {
  //用户默认的支付银行卡
  MSXPayKrwBankCardModel? defaultBankCardForPay;

  final networkRepository = MSXPayRepository();
  final krwRepository = MSXPayKrwRepository();
  RxBool isEdit = true.obs;
  RxBool isBankListLoading = false.obs;
  final cards = <MSXPayKrwBankCardModel>[].obs;

  // bank manage page need
  final RefreshController refreshController = RefreshController(initialRefresh: false);

  // add bank card need param
  MSXUserAuthInfoVo? userAuth;
  List<MSXPayKrwBankInfoModel> bankInfoLists = [];
  RxBool isLoadingAddBankCard = false.obs;
  final Rx<MSXPayKrwBankInfoModel?> addBankInfo = Rx<MSXPayKrwBankInfoModel?>(null);
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  RxBool isEnableAddBankCard = false.obs;

  @override
  void onInit() {
    super.onInit();
    accountNumberController.addListener(updateAddBankCardEnableState);
    cityController.addListener(updateAddBankCardEnableState);
    addressController.addListener(updateAddBankCardEnableState);
    _setup();
  }

  void _setup() async {
    refreshCards(init: true);
  }

  void setupAddBankCard() async {
    isLoadingAddBankCard.value = true;
    userAuth = await MSXPayKycPersonTool().getUserAuthInfo();
    bankInfoLists = await krwRepository.fetchBankInfoList();
    isLoadingAddBankCard.value = false;
  }

  Future<List<MSXPayKrwBankCardModel>?> refreshCards({bool init = false}) async {
    if (Global.channelConfigModel?.appConfig?.hindLegalTender != false) {
      return null;
    }
    if (init) {
      isLoadingAddBankCard.value = init;
    }
    try {
      final result = await krwRepository.fetchBankCardList();
      cards.clear();
      cards.addAll(result);
      isLoadingAddBankCard.value = false;
    } catch (e) {
      isLoadingAddBankCard.value = false;
    }
    return cards;
  }

  Future<bool> delCard(MSXPayKrwBankCardModel card) async {
    MSXLoading.show();
    final result = await krwRepository.delBankCard(id: card.id ?? -1);
    MSXLoading.dismiss();
    if (result) {
      cards.remove(card);
      if (card.id == defaultBankCardForPay?.id) {
        defaultBankCardForPay = null;
      }
    }
    return result;
  }

  /// MARK -- add bank card page function
  Future<bool?> addCard() async {
    final bankAccount = accountNumberController.text;
    final city = cityController.text;
    final address = addressController.text;
    MSXLoading.show();
    final result = await krwRepository.addBankCard(
        bankName: addBankInfo.value?.bankName ?? '',
        bankCode: addBankInfo.value?.bankCode ?? '',
        bankAccount: bankAccount,
        city: city,
        address: address);
    MSXLoading.dismiss();
    return result;
  }

  Future<bool> verifyCard(String code, ApiErrorHandler? apiErrorHandler) async {
    final bankAccount = accountNumberController.text;
    MSXLoading.show();
    final result = await krwRepository.verifyCodeBankCard(
        bankAccount: bankAccount, code: code, apiErrorHandler: apiErrorHandler);
    MSXLoading.dismiss();
    if (result) {
      refreshCards();
    }
    return result;
  }

  /// check is enable add bank card
  bool get _checkAddBankCardEnableState {
    final bankName = addBankInfo.value?.bankName;
    final bankCode = addBankInfo.value?.bankCode;
    final bankAccount = accountNumberController.text;
    final city = cityController.text;
    final address = addressController.text;

    if (bankName == null ||
        bankName.isEmpty ||
        bankCode == null ||
        bankCode.isEmpty ||
        bankAccount.isEmpty ||
        city.isEmpty ||
        address.isEmpty) {
      return false;
    }
    return true;
  }

  void updateAddBankCardEnableState() {
    isEnableAddBankCard.value = _checkAddBankCardEnableState;
  }

  @override
  void onClose() {
    accountNumberController.dispose();
    cityController.dispose();
    addressController.dispose();
    super.onClose();
  }
}
