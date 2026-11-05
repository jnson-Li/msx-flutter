import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

import 'package:msx/msx_common/msx_common_export.dart';

/// Email 相关错误类型
enum MSXPayKycEmailType {
  userNotBindEmail, // 用户未绑定邮箱
  networkError, // 网络错误
  networkException, // 网络异常
  authFailed, // 认证失败
  successfully,
}

extension MSXPayKycEmailErrorTypeExtension on MSXPayKycEmailType {
  String get value {
    switch (this) {
      case MSXPayKycEmailType.userNotBindEmail:
        return '用户未绑定邮箱';
      case MSXPayKycEmailType.networkError:
        return '网络错误';
      case MSXPayKycEmailType.networkException:
        return '网络异常';
      case MSXPayKycEmailType.authFailed:
        return '认证失败';
      case MSXPayKycEmailType.successfully:
        return '成功';
    }
  }
}

typedef JuPayKycEmailCallback = void Function(
    String? userEmail, MSXPayKycEmailType? type, String? error);

class MSXPayUserBindEmailTool {
  final _repository = MSXSecurityCenterRepository();
  MSXUserFaConfigs? _configs;
  MSXUserInfoModel? _userInfo;
  JuPayKycEmailCallback? _callback;
  late BuildContext _context;

  Future<bool> isBindEmailCert(BuildContext context,
      {String? tipContent = null,
      JuPayKycEmailCallback? callback = null}) async {
    _context = context;
    _callback = callback;
    try {
      final result = await _repository.getUserFa();
      if (result != null) {
        _configs = MSXUserFaConfigs.fromList(result);
      } else {
        _callback?.call(null, MSXPayKycEmailType.networkError,
            MSXPayKycEmailType.networkError.value);
        return false;
      }
    } catch (e) {
      _callback?.call(null, MSXPayKycEmailType.networkException,
          MSXPayKycEmailType.networkException.value);
      return false;
    }

    if (_configs?.email.bind == 1) {
      return true;
      //
    } else {
      _tipNotSupportUnBindEmail(_context, tipContent);
      _callback?.call(null, MSXPayKycEmailType.networkException,
          MSXPayKycEmailType.networkException.value);
    }

    return false;
  }

  void _tipNotSupportUnBindEmail(BuildContext context, String? tipContent) {
    showBasicDialog(
      title: context.l10n().tips,
      content: tipContent ?? context.l10n().msx_pay_scan_payment_need_bind_email,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().msx_pay_go_bind,
      positiveOnPressed: () {
        context.pop();
        MSXSecurityCenterRouters.goFaItemManagementPage(context,
            faType: MSXSecurityFaType.email, configs: _configs);
      },
      context: context,
    );
  }
}
