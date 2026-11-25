import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';

import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXStockCheckKYCController {
  // 单例实现
  static final MSXStockCheckKYCController _instance = MSXStockCheckKYCController._internal();
  factory MSXStockCheckKYCController() => _instance;
  MSXStockCheckKYCController._internal();

  /// 认证
  MSXStockAuthModel? authModel;

  Future<void> getAuthModel() async {
    if (!MSXUserInfoManager().isLogin()) {
      return;
    }
    await MSXStocksApi.getAuthInfo().then((value) {
      if (value != null) {
        authModel = value;
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  Future<bool> checkKYC(BuildContext context) async {
    final lastIsOpenAccount = authModel?.isOpenAccount ?? false;
    if (!lastIsOpenAccount) {
      MSXLoading.show();
      await getAuthModel();
      MSXLoading.dismiss();
    }

    // 邮箱校验
    final isAuthEmail = authModel?.isAuthEmail ?? false;
    // 是否实名认证(0为未提交，1，审核中，2审核通过，3审核不通过)
    final advancedStatus = authModel?.advancedStatus ?? 0;
    // 是否地址认证（0:未认证 1:审核中 2:审核通过 3:审核不通过）
    final addressAuth = authModel?.addressAuth ?? 0;
    // 是否已开户
    final isOpenAccount = authModel?.isOpenAccount ?? false;

    if (!isAuthEmail) {
      _reminderAlert(context, context.l10n().email_bind_title, context.l10n().email_bind_content,
          context.l10n().email_bind, 0);
      return false;
    } else if (advancedStatus == 1) {
      XCMToast.warning(context.l10n().auth_real_name_reviewing);
      return false;
    } else if (advancedStatus == 0 || advancedStatus == 3) {
      _reminderAlert(context, context.l10n().auth_real_name_title,
          context.l10n().auth_real_name_content, context.l10n().wallet_fiat_deposit_verify, 1,
      );
      return false;
    }
    if (addressAuth == 1) {
      XCMToast.warning(context.l10n().address_auth_reviewing);
      return false;
    } else if (addressAuth == 0 || addressAuth == 3) {
      _reminderAlert(context, context.l10n().address_auth_title,
          context.l10n().address_auth_content, context.l10n().wallet_fiat_deposit_verify, 2);
      return false;
    } else if (!isOpenAccount) {
      _reminderAlert(context, context.l10n().stock_open_title, context.l10n().stock_open_content,
          context.l10n().stock_open_account, 3);
      return false;
    }
    return true;
  }

  // 提示弹窗
  void _reminderAlert(
      BuildContext context, String? title, String? content, String? positiveText, int type) {
    showBasicDialog(
      context: context,
      contentIsCenter: true,
      title: title ?? "--",
      content: content ?? "--",
      negativeText: context.l10n().back,
      positiveText: positiveText,
      iconWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsDialogInfoIcon, width: 44, height: 44),
      positiveOnPressed: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }

        if (type == 0) {
          // 邮箱
          MSXSecurityCenterRouters.goFaItemManagementPage(context, faType: MSXSecurityFaType.email);
        } else if (type == 1) {
          // 实名认证
          pushToVerification(context);
        } else if (type == 2) {
          // 地址证明
          pushToAddressVerification(context);
        } else if (type == 3) {
          final appHost = MSXLineSwitchManager().appBaseUrl;
          final lang = MSXAppInfoManager().getWebLang();
          // https://www.jcwork.club/zh-CN/accounts/equity/open-account
          final url = '$appHost/$lang/accounts/equity/open-account';
          pushToWebView(url: url, title: context.l10n().stock_open_account);
        }
      },
    );
  }
}
