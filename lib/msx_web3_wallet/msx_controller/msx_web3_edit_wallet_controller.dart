import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_dao/msx_user_dao_extension.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_user/user_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:get/get_rx/src/rx_types/rx_types.dart';

import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

class MSXWeb3EditWalletController extends MSXBaseController {
  final pwdText = ''.obs;
  final isPasswordValid = false.obs;

  RxBool visPrivate = false.obs;
  RxBool visMnem = false.obs;

  late Rx<WalletEntity> walletInfo;
  Rx<UserEntity?> userInfo = Rx(null);

  void getWalletInfo(WalletEntity walletEntity) async {
    walletInfo = Rx<WalletEntity>(walletEntity);
    if (walletEntity.source == "importByPriKey") {
      visPrivate.value = true;
    } else if (walletEntity.source == "create" || walletEntity.source == "importByMnemonic") {
      visMnem.value = true;
      visPrivate.value = true;
    }
    var user = await MSXDao.ins.user.getUserByUserId(walletEntity.userId);
    if (user != null) {
      userInfo.value = user;
    }
  }

  Future<bool> deleteWallet(WalletEntity entity) async {
    var result = false;
    try {
      result = await MSXWeb3AccountService.ins.deleteWallet(entity.account, entity.userId);
      MSXWeb3AccountService.ins.addressDelete(entity);
      return result;
    } catch (e) {
      return result;
    }
  }

  Future<bool> updateWalletName(String name) async {
    var localUpdateResult = false; //页面更新
    var updateResult = false; //数据库更新
    try {
      walletInfo.update((value) {
        if (value != null) {
          value.name = name;
          localUpdateResult = true;
        }
      });
      if (localUpdateResult) {
        updateResult = await MSXWeb3AccountService.ins.updateWallet(walletInfo.value);
        return updateResult;
      }
    } catch (e) {}

    return updateResult;
  }

  void checkPasswordValid() {
    isPasswordValid.value = MSXCommonUtils.isButtonEnable(pwdText.value);
  }
}
