import 'package:flutter/services.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_wallet_home_tab_wallet_controller.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_models/msx_address_book_data.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';


enum MSXSaveResult {
  success, // 成功
  failed, // 失败
  repeat, // 重复地址
}

class MSXWeb3AddOrEditAddressController extends MSXBaseController{


  TextEditingController nameController = TextEditingController();

  TextEditingController addressController = TextEditingController();

  RxBool saveEnable = false.obs;
  RxString inputName = "".obs;
  RxString inputAddress = "".obs;
  Rx<WalletEntity?> walletEntity = Rx(null);
  RxString chainType = "".obs;
  Rx<ChainInfo?> selectChainInfo = Rx(null);
  RxInt selectChainId = 0.obs;
  RxList<ChainInfo> chainInfoList = MSXChainService.ins.allChainInfo.obs;

  final RxString decimal = "18".obs;

  final RxBool hasModel = false.obs;

  final RxString addressErrorMsg = "".obs;

  final RxBool isCorrectAddress = false.obs;

  @override
  void onInit(){
    super.onInit();

    walletEntity = Get.find<MSXWalletHomeTabWalletController>().walletEntity;

    chainType = Get.find<MSXWalletHomeTabWalletController>().chainType;

    chainInfoList = MSXChainService().chainInfoList;
  }

  void addressValid(BuildContext context) {
    addressErrorMsg.value = "";
    bool isValid = false;
    if (selectChainInfo.value != null) {

      isValid = Get.put(MSXSendCryptoContoller())
          .isValidAddress(selectChainInfo.value!, inputAddress.value);
      if (!isValid) {
        addressErrorMsg.value = context.l10n().web3_error_address_input;
        isCorrectAddress.value = false;
      } else {

        isCorrectAddress.value = true;
      }
    }else{
      isCorrectAddress.value = false;
    }
  }


  void addTextFieldListener(BuildContext context) {

    nameController.addListener((){
      inputName.value = nameController.text;
      isSaveEnable();
    });

    addressController.addListener(() {
      inputAddress.value = addressController.text;

      if (inputAddress.value.isNotEmpty) {
        addressValid(context);
      } else {
        isCorrectAddress.value = false;
      }
      isSaveEnable();
    });
  }

  Future changeDiffChain(int chainId, BuildContext context) async {
    for(var item in chainInfoList){
      if(item.chainId == chainId){
        selectChainInfo.value = item;
        selectChainId.value = chainId;
        break;
      }
    }
    addressValid(context);
    isSaveEnable();
  }

  bool isSaveEnable() {
    if (inputName.isNotEmpty && inputAddress.isNotEmpty) {
      if (isCorrectAddress.value) {
       return saveEnable.value = true;
      }
    }
    return saveEnable.value = false;
  }

  void onPaste() async {
    ClipboardData? data = await Clipboard.getData('text/plain');
    if (data != null && data.text != null) {
      addressController.text = (data.text ?? "").trim();
    }
  }

  Future<MSXSaveResult> saveData({MSXAddressBook? oldAddress}) async{
    if (selectChainInfo.value == null) {
      return MSXSaveResult.failed;
    }

    //新新地址的bean
    var data = MSXAddressBook(
        chainInfo: selectChainInfo.value!,
        name: inputName.value,
        address: inputAddress.value
    );

    //检查地址是否有相同的
    bool isAddressExists = await _checkAddressExists(
      newAddress: data.address,
      newChainId: data.chainInfo.chainId,
      excludedAddress: oldAddress?.address,
      excludedChainId: oldAddress?.chainInfo.chainId,
    );

    if (isAddressExists) {
      return MSXSaveResult.repeat;
    }

    //编辑地址
    if(oldAddress != null){
      bool success = await MSXWeb3AccountService.ins.updateAddressBookData(oldAddress,data);
      if(success){
        return MSXSaveResult.success;
      }
      return MSXSaveResult.failed;
    }

    //新增地址
    bool success = await MSXWeb3AccountService.ins.setAddressBookData(data);

    if(success){
      return MSXSaveResult.success;
    }
    return MSXSaveResult.failed;
  }


  //检查地址是否已存在
  Future<bool> _checkAddressExists({
    required String newAddress,
    required int newChainId,
    String? excludedAddress,
    int? excludedChainId,
  }) async {
    try {
      List<MSXAddressBook> existingList = await MSXWeb3AccountService.ins.getAddressBookListData();

      bool isUpdate = excludedAddress!=null &&  excludedChainId !=null;

      return existingList.any((item) {

        if (excludedAddress != null &&
            excludedChainId != null &&
            item.address == excludedAddress &&
            item.chainInfo.chainId == excludedChainId &&
            isUpdate
        ) {
          return false; // 跳过这条记录，继续检查其他记录
        }


        // 检查地址和chainId是否相同
        return item.address == newAddress &&
            item.chainInfo.chainId == newChainId;
      });
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteData(MSXAddressBook data) async{
    if (selectChainInfo.value == null) {
      return false;
    }
    bool success = await MSXWeb3AccountService.ins.deleteAddressBookData(data);
    return success;
  }
}