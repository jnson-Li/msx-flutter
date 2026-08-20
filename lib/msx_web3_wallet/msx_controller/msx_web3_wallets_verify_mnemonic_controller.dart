import 'dart:math';

import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:get/get.dart';

import 'package:msx/msx_web3_wallet/msx_models/msx_mnemonic_entity.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';

class MSXWeb3WalletsVerifyMnemonicController extends MSXBaseController {
  RxList<MSXMnemonicEntity> mneList = RxList.empty();
  final Random _random = Random();
  final verifySuccess = false.obs;
  var verifyMap = <int, String>{}.obs;
  final buttonEnable = false.obs;
  final needVerifyNum = 3.obs;
  final errorVerifyList = [].obs;

  List<MSXMnemonicEntity> editList() {
    List<int> selectedIndices = [];
    while (selectedIndices.length < needVerifyNum.value) {
      int index = _random.nextInt(mneList.length);
      if (!selectedIndices.contains(index)) {
        selectedIndices.add(index);
        mneList[index].canEdit = true;
      }
    }
    return mneList;
  }

  Future<bool> verifyMnemonic({bool? isVault}) async{
    MSXLoading.show();
    errorVerifyList.clear();
    verifyMap.forEach((index, txt) {
      if (mneList[index].name != txt) {
        errorVerifyList.add(index);
      }
    });
    try{
      if (verifyMap.length == needVerifyNum.value && errorVerifyList.isEmpty) {
        await MSXWeb3AccountService.ins.setIsBackUp(isBackup: true, isVault: isVault);
        verifySuccess.value = true;
      } else {
        verifySuccess.value = false;
      }

    }catch(e){

    }finally{
      MSXLoading.dismiss();
    }

    return verifySuccess.value;
  }

  void updateVerifyMap(int index, String value) {
    if (verifyMap.containsKey(index) && value.isEmpty) {
      verifyMap.remove(index);
    }
    if (value.isNotEmpty) {
      verifyMap[index] = value;
    }

    buttonEnable.value = verifyMap.length == needVerifyNum.value;
  }

  @override
  void onClose() {
    super.onClose();
    buttonEnable.value = false;
    verifySuccess.value = false;
    verifyMap.clear();
    errorVerifyList.clear();
    for (var bean in mneList) {
      bean.canEdit = false;
    }
  }
}
