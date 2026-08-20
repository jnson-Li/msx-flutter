import 'dart:io';

import 'package:msx/msx_biz/msx_login/msx_service/msx_third_party_login_service.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_utils/msx_google_services_utils.dart';
import 'package:msx/generated/jc_assets.dart';

/// 三方登录按钮组件
/// 提供 Apple 和 Google 登录按钮，供登录和注册页面使用
class MSXThirdPartyLoginButtons extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final Function(String message)? onLoginError;
  final String? title; // 可选标题，如"或使用以下方式登录"

  const MSXThirdPartyLoginButtons({
    super.key,
    this.onLoginSuccess,
    this.onLoginError,
    this.title,
  });

  @override
  State<MSXThirdPartyLoginButtons> createState() => MSX_ThirdPartyLoginButtonsState();
}

class MSX_ThirdPartyLoginButtonsState extends State<MSXThirdPartyLoginButtons> {

  bool isGoogleServicesAvailable = false;

  @override
  void initState() {
    super.initState();
    MSXGoogleServicesUtils.isGoogleServicesAvailable().then((value){
      setState(() {
        isGoogleServicesAvailable = value;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isAndroid && !isGoogleServicesAvailable) {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        if (widget.title != null) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 1,
                  color: context.cvColors().borderSubtle,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  widget.title!,
                  style: context.font14().copyWith(
                    color: context.cvColors().textSecond,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 1,
                  color: context.cvColors().borderSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],

        // 三方登录按钮行
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 暂时屏蔽 Google 登录：无法注册 Firebase，恢复时改回 if (Platform.isIOS || isGoogleServicesAvailable)
            // if (Platform.isIOS || isGoogleServicesAvailable) ...[
            //   _buildGoogleLoginButton(context),
            // ],

            // Apple 登录按钮（仅在 iOS 上显示）
            if (Platform.isIOS) ...[
              const SizedBox(width: 32),
              _buildAppleLoginButton(context),
            ],
          ],
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  /// 构建 Apple 登录按钮
  Widget _buildAppleLoginButton(BuildContext context) {
    return InkWell(
      onTap: () => _handleAppleLogin(context),
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().borderSubtle,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(100),
        ),
        child: SvgPicture.asset(
          context.assetNoDark(MsximageAsset.assetSvgMsxLoginAppleIcon),
          colorFilter: ColorFilter.mode(
            context.cvColors().textFirst,
            BlendMode.srcATop,
          ),
        ),
      ),
    );
  }

  /// 构建 Google 登录按钮
  Widget _buildGoogleLoginButton(BuildContext context) {
    return InkWell(
      onTap: () => _handleGoogleLogin(context),
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().borderSubtle,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(100),
        ),
        child: SvgPicture.asset(
          context.assetNoDark(MsximageAsset.assetSvgMsxLoginGoogleIcon),
        ),
      ),
    );
  }

  /// 处理 Apple 登录
  void _handleAppleLogin(BuildContext context) {
    MSXThirdPartyLoginService.handleAppleLogin(
      context: context,
      onSuccess: () {
        widget.onLoginSuccess?.call();
      },
      onError: (message) {
        widget.onLoginError?.call(message);
      },
    );
  }

  /// 处理 Google 登录
  void _handleGoogleLogin(BuildContext context) {
    MSXThirdPartyLoginService.handleGoogleLogin(
      context: context,
      onSuccess: () {
        widget.onLoginSuccess?.call();
      },
      onError: (message) {
        widget.onLoginError?.call(message);
      },
    );
  }
}
