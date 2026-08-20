import 'dart:convert';

import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_new_page.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';

class MSXSecurityAuthenticationMainPage extends StatefulWidget {
  const MSXSecurityAuthenticationMainPage(
      {super.key,
      required this.faBizType,
      required this.securityResp,
      this.puzzleValidateString,
      this.ifCloseLastPage,
      this.withdrawData,
      this.loginType});

  /// 业务类型
  final MSXFaBizType faBizType;

  /// 2fa检查项JSON字符串
  final String securityResp;

  /// 极验
  final String? puzzleValidateString;

  /// 是否关闭上一个页面
  final bool? ifCloseLastPage;

  /// 提现数据
  final String? withdrawData;

  /// 登录进入需要判断登录类型
  final MSXLoginType? loginType;

  @override
  State<MSXSecurityAuthenticationMainPage> createState() =>
      MSX_SecurityAuthenticationMainPage();
}

class MSX_SecurityAuthenticationMainPage
    extends State<MSXSecurityAuthenticationMainPage> {
  late MSXFaAuthItemsModel data;

  /// 通行密钥是否可用
  bool passKeyCanUse = false;

  @override
  void initState() {
    super.initState();
    getData();
  }

  ///获取需要验证的验证项
  void getData() {
    /// 解析2fa验证项
    Map<String, dynamic> jsonMap = {};
    try {
      jsonMap = json.decode(widget.securityResp);
    } catch (e) {
    }
    setState(() {
      data = MSXFaAuthItemsModel.fromMap(jsonMap);
    });

    /// 安全密钥是否可用
    passkeysEnable().then((value) {
      setState(() {
        passKeyCanUse = (data.passkeyEnable == true && value);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    ////data.faType ==1直接跳转到单项验证页面(可切换)
    return data.faType == 1
        ? MSXSecurityAuthenticationCodeMainPage(
            securityResp: widget.securityResp,
            type: (data.passkeyEnable == true && passKeyCanUse)
                ? MSXValidateItemType.passKey
                : null,
            faBizType: widget.faBizType,
            ifCloseLastPage: widget.ifCloseLastPage,
            withdrawData: widget.withdrawData,
            loginType: widget.loginType,
          )
        : MSXSecurityAuthenticationNewPage(
            faBizType: widget.faBizType,
            securityResp: widget.securityResp,
            puzzleValidateString: widget.puzzleValidateString,
            ifCloseLastPage: widget.ifCloseLastPage,
            withdrawData: widget.withdrawData,
            loginType: widget.loginType,
          );
  }
}
