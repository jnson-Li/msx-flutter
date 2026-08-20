import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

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
          SizedBox(height: 40),
          SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxSecurityFaGoogleLogo)),
          SizedBox(height: 16),
          Text(context.l10n().install_google_authenticator,
              style: context.cvColors().textFirst.s16W600),
          Padding(
            padding:
                const EdgeInsets.only(left: 16, right: 16, top: 32, bottom: 20),
            child: MSXCommonButton(
              context.l10n().next_step,
              onTap: () {
                if (widget.faResultId?.isNotEmpty == true) {
                  MSXSecurityCenterRouters.goGoogleAuthenticatorSecretKeyPage(
                      context,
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
                          .flutterPushToAuth(context,
                              faBizType: faBizType, model: value)
                          .then((faResultId) {
                        this.faResultId = faResultId;
                        if (faResultId != null && faResultId.isNotNullOrBlank) {
                          MSXSecurityCenterRouters
                              .goGoogleAuthenticatorSecretKeyPage(context,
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
              },
            ),
          ),
          InkWell(
            onTap: () async {
              // 下载
              String url;
              if (Platform.isAndroid) {
                url =
                    'https://play.google.com/store/apps/details?id=com.google.android.apps.authenticator2';
              } else {
                url =
                    'https://apps.apple.com/cn/app/google-authenticator/id388497605';
              }
              if (await canLaunch(url)) {
                await launch(url);
              }
            },
            child: Text(context.l10n().download_google_authenticator,
                style: context.cvColors().textFirst.s14W500),
          ),
        ],
      ),
    );
  }
}
