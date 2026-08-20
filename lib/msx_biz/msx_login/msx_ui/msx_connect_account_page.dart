import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_connect_account_controller.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_bottom_btn_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';

import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_untils/msx_zendesk_check_result.dart';
import 'package:msx/msx_routers_host.dart';

/// 三方账号关联页面
class MSXConnectAccountPage extends StatelessWidget {
  const MSXConnectAccountPage({
    super.key,
    required this.email,
    this.countryCode,
    this.thirdAuthDTO,
    this.hasSetPwd = false,
  });

  /// 邮箱地址
  final String email;
  
  /// 国家代码
  final String? countryCode;
  
  /// 第三方授权信息
  final MSXThirdAuthDTO? thirdAuthDTO;
  
  /// 是否已设置密码
  final bool hasSetPwd;

  @override
  Widget build(BuildContext context) {
    // 初始化控制器
    final controller = Get.put(MSXConnectAccountController());
    
    // 初始化绑定参数
    controller.initConnectParams(
      email: email,
      countryCode: countryCode,
      thirdAuthDTO: thirdAuthDTO,
      hasSetPwd: hasSetPwd,
    );

    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(44.0),
        child: Container(
          color: context.cvColors().bgFirst,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 左侧返回按钮
              InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                },
                child: Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10, right: 0),
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxIconsIconBack,
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst,
                      BlendMode.srcATop,
                    ),
                  ),
                ),
              ),
              
              // 右侧客服按钮
              InkWell(
                onTap: () {
                  pushToHelp();
                },
                child: Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.only(left: 0, top: 10, bottom: 10, right: 16),
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxUserHelp,
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textFirst,
                      BlendMode.srcATop,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          // 主要内容区域
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  // Connect Account 标题
                  Text(
                    context.l10n().third_login_connect_account,
                    style: TextStyle(
                      color: context.cvColors().textFirst,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      height: 34 / 26, // line-height: 34px
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 说明文字
                  Text(
                    context.l10n().third_login_connect_account_tips,
                    style: context.cvColors().textThird.s12W400,
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // 邮箱显示
                  Container(
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          MsximageAsset.assetSvgMsxLoginUser,
                          colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcATop,
                          ),
                          width: 17,
                          height: 17,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            email,
                            style: context.cvColors().textFirst.s14W400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // 密码输入框（根据是否设置密码显示）
                  if (hasSetPwd) ...[
                    MSXSecurityCenterInputWidget(
                      inputType: MSXSecurityCenterInputType.password,
                      hintText: context.l10n().please_enter_login_password,
                      isNeedCheckPassword: false,
                      onChanged: controller.onPasswordChanged,
                    ),

                    const SizedBox(height: 4),

                    // 忘记密码链接
                    InkWell(
                      onTap: () => controller.onForgetPassword(context),
                      child: Text(
                        context.l10n().login_not_password2,
                        style: context.cvColors().textFirst.s14W400.copyWith(
                          color: context.cvColors().textFirst,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 100), // 为底部按钮留出空间
                ],
              ),
            ),
          
          // 底部按钮区域
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Obx(() => MSXBottomBtnWidget(
              isEnable: controller.canSubmit,
              onTap: controller.onSubmit,
              title: context.l10n().confirm,
            )),
          ),
        ],
      ),
    );
  }
}
