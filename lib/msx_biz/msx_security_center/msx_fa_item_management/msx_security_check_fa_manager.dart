import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_check_fa_item_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

class MSXSecurityCheckFaManager {
  static final MSXSecurityCheckFaManager _singleton =
      MSXSecurityCheckFaManager._internal();

  factory MSXSecurityCheckFaManager() {
    return _singleton;
  }

  MSXSecurityCheckFaManager._internal();

  /// 提现入口使用局部加载状态，其他调用方保留原有全局加载行为。
  Future<void> checkSecurityInline(BuildContext context, VoidCallback callback) async {
    try {
      final value = await MSXSecurityCenterRepository().getUserFa();
      if (!context.mounted) return;
      if (value == null) {
        XCMToast.error(context.l10n().auth_request_failed);
        return;
      }
      final configs = MSXUserFaConfigs.fromList(value);
      if (configs.level == MSXSecurityFaLevel.low) {
        showCheckFaItemDialog(context: context, configs: configs);
      } else {
        callback();
      }
    } catch (e) {
      final connectivity = await Connectivity().checkConnectivity();
      if (!context.mounted) return;
      if (connectivity.contains(ConnectivityResult.none)) {
        XCMToast.error(context.l10n().network_disconnected_pls_set_it);
      } else if (e is DioException) {
        XCMToast.error(e.message ?? context.l10n().auth_request_failed);
      } else {
        XCMToast.error(context.l10n().auth_request_failed);
      }
    }
  }

  ///forcePass=true 强制通过
  checkSecurity(BuildContext context, VoidCallback callback,
      {bool? forcePass}) {
    MSXLoading.show();
    if (forcePass == true) {
      callback();
    } else {
      MSXSecurityCenterRepository().getUserFa().then((value) {
        MSXLoading.dismiss();
        if (value != null) {
          MSXUserFaConfigs configs = MSXUserFaConfigs.fromList(value);
          if (configs.level == MSXSecurityFaLevel.low) {
            showCheckFaItemDialog(context: context, configs: configs);
          } else {
            callback();
          }
        }
      }, onError: (e) {
        MSXLoading.dismiss();
        Connectivity().checkConnectivity().then((value) {
          if (value.contains(ConnectivityResult.none)) {
            XCMToast.error(context.l10n().network_disconnected_pls_set_it);
          } else {
            if (e is DioException) {
              XCMToast.error(e.message);
            }
          }
          // switch (value) {
          //   case ConnectivityResult.none:
          //     XCMToast.error(context.l10n().network_disconnected_pls_set_it);
          //     break;
          //   default:
          //     if (e is DioException) {
          //       XCMToast.error(e.message);
          //     }
          // }
        });
        // Connectivity().checkConnectivity().then((value) {
        //   switch (value) {
        //     case ConnectivityResult.none:
        //       XCMToast.error(context.l10n().network_disconnected_pls_set_it);
        //       break;
        //     default:
        //       if (e is DioException) {
        //         XCMToast.error(e.message);
        //       }
        //   }
        // });
      });
    }
  }
}
