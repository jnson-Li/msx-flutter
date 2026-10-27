import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

/// 谷歌验证器下载/绑定引导页
class MSXGoogleAuthenticatorDownloadPage extends StatefulWidget {
  const MSXGoogleAuthenticatorDownloadPage({super.key, this.faResultId});

  final String? faResultId;

  @override
  State<MSXGoogleAuthenticatorDownloadPage> createState() =>
      MSX_GoogleAuthenticatorDownloadPageState();
}

class MSX_GoogleAuthenticatorDownloadPageState
    extends State<MSXGoogleAuthenticatorDownloadPage> {
  String? faResultId;

  @override
  void initState() {
    super.initState();
    faResultId = widget.faResultId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().ga_verify),
      body: Column(
        children: [
          const SizedBox(height: 100),
          // Google 验证器图标 assetSvgMsx2faGoogleAuth
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxSecurityFaGoogleLogo),
            width: 110,
            height: 110,
          ),
          const SizedBox(height: 24),
          // 标题：身份验证器App
          Text(
            context.l10n().install_google_authenticator,
            style: context.cvColors().textFirst.s24W700,
          ),
          const SizedBox(height: 12),
          // 未绑定状态指示
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsToastError),
                width: 16,
                height: 16,
              ),
              const SizedBox(width: 4),
              Text(
                context.l10n().safewallet_status_unbind,
                style: context.cvColors().textSecond.s14W400,
              ),
            ],
          ),
          const Spacer(),
          // 绑定按钮
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: MSXCommonButton(
              borderRadius: 24,
              btnStyle: MSXCommonButtonStyle.black,
              context.l10n().binding,
              onTap: _onBindTap,
            ),
          ),
          const SizedBox(height: 16),
          // 下载谷歌验证器链接
          InkWell(
            onTap: _onDownloadTap,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: Text(
                context.l10n().download_google_authenticator,
                style: context.cvColors().textFirst.s14W500.copyWith(
                      decoration: TextDecoration.underline,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 绑定按钮点击
  void _onBindTap() {
    if (widget.faResultId?.isNotEmpty == true) {
      MSXSecurityCenterRouters.goGoogleAuthenticatorSecretKeyPage(context,
          faResultId: widget.faResultId,
          faBizType: MSXUserInfoManager().isSubAccount()
              ? MSXFaBizType.bindSubAccountGa
              : MSXFaBizType.bindGa,
          isBind: true);
    } else {
      MSXLoading.show();
      final faBizType = MSXUserInfoManager().isSubAccount()
          ? MSXFaBizType.bindSubAccountGa
          : MSXFaBizType.bindGa;
      MSXSecurityCenterRepository()
          .getFaCheckItem(faBizType: faBizType.value)
          .then((value) {
        MSXLoading.dismiss();
        if (value != null) {
          MSXSecurityAuthenticationRouters()
              .flutterPushToAuth(context, faBizType: faBizType, model: value)
              .then((faResultId) {
            this.faResultId = faResultId;
            if (faResultId != null && faResultId.isNotNullOrBlank) {
              MSXSecurityCenterRouters.goGoogleAuthenticatorSecretKeyPage(
                  context,
                  faResultId: faResultId,
                  faBizType: faBizType,
                  isBind: true);
            }
          });
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    }
  }

  /// 下载谷歌验证器
  void _onDownloadTap() async {
    String url;
    if (Platform.isAndroid) {
      url =
          'https://play.google.com/store/apps/details?id=com.google.android.apps.authenticator2';
    } else {
      url = 'https://apps.apple.com/cn/app/google-authenticator/id388497605';
    }
    if (await canLaunch(url)) {
      await launch(url);
    }
  }
}
