import 'package:msx/msx_pay/msx_aeon/msx_pay_aeon_controller.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_pay_krw_bank_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';
import 'package:get/get.dart';

import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';

class MSXPayService {
  MSXUserInfoModel? userInfoModelCache;

  MSXPayService._internal() {
    userInfoModelCache = MSXUserInfoManager().getUserInfo();
  }

  static final MSXPayService _instance = MSXPayService._internal();

  //用于检测 JuPay页面是否存在
  static bool hasPushHomePage = false;

  // static MSXPayService get instance => _instance;
  MSXPayHomeController? _homeController;
  MSXJpAeonController? _aeonController;
  MSXPayKrwBankController? _krwController;

  static MSXPayHomeController? get homeController => _instance._homeController;

  static MSXJpAeonController? get aeonController => _instance._aeonController;

  static MSXPayKrwBankController? get krwController => _instance._krwController;

  static MSXPayAssetOverviewModel? get userAssetOverviewModel {
    return homeController?.assetOverviewModel;
  }

  static Future<MSXPayAssetOverviewModel?> refreshUserAsset() async {
    final result = await homeController?.pullDownRequestData();
    return result != null ? userAssetOverviewModel : null;
  }

  static Future<bool> start({bool delCache = false}) async {
    if (!MSXUserInfoManager().isLogin()) return false;

    if (delCache == false) {
      final tmpUserInfo = MSXUserInfoManager().getUserInfo();
      delCache = tmpUserInfo?.token != _instance.userInfoModelCache?.token;
      _instance.userInfoModelCache = tmpUserInfo;
    }

    _instance._homeController =
        initController<MSXPayHomeController>(() => MSXPayHomeController(), delCache: delCache);
    _instance._aeonController =
        initController<MSXJpAeonController>(() => MSXJpAeonController(), delCache: delCache);
    _instance._krwController =
        initController<MSXPayKrwBankController>(() => MSXPayKrwBankController(), delCache: delCache);

    return true;
  }

  static Future<bool> close({bool force = true}) async {
    await Future.wait([
      deInitController<MSXPayHomeController>(force: force),
      deInitController<MSXJpAeonController>(force: force),
      deInitController<MSXPayKrwBankController>(force: force),
    ]);

    _instance.userInfoModelCache = null;
    _instance._homeController = null;
    _instance._aeonController = null;
    _instance._krwController = null;

    return true;
  }

  static T initController<T extends GetxController>(
    T Function() builder, {
    bool delCache = false,
    bool permanent = true,
  }) {
    if (delCache) {
      Get.delete<T>(force: true);
    }
    if (!Get.isRegistered<T>()) {
      return Get.put<T>(builder(), permanent: permanent);
    }
    return Get.find<T>();
  }

  static Future<bool> deInitController<T extends GetxController>({bool force = true}) async {
    return await Get.delete<T>(force: force);
  }
}
