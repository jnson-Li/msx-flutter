import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../main.dart';

/// 谷歌认证器绑定和更换的第一步：展示新认证器的二维码和密钥。
class MSXGoogleAuthenticatorBindAndChangePage extends StatefulWidget {
  const MSXGoogleAuthenticatorBindAndChangePage({
    super.key,
    required this.faResultId,
    required this.isBind,
    required this.faBizType,
  });

  final String faResultId;
  final bool isBind;
  final MSXFaBizType faBizType;

  @override
  State<MSXGoogleAuthenticatorBindAndChangePage> createState() =>
      MSXGoogleAuthenticatorBindAndChangePageState();
}

class MSXGoogleAuthenticatorBindAndChangePageState
    extends State<MSXGoogleAuthenticatorBindAndChangePage> {
  final _repository = MSXSecurityCenterRepository();
  String? _secretKey;

  @override
  void initState() {
    super.initState();
    _getGoogleSecret();
  }

  // 二维码和密钥区域：帮助用户在 Google Authenticator 中添加新的令牌。
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _pageTitle(context),
                        style: context.cvColors().textFirst.s24W700,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${context.l10n().tfa_bindGoogle_tip2}\n${context.l10n().tfa_google_bindtips}',
                        style: context.cvColors().textThird.s12W400,
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: context.cvColors().bgSecond,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: QrImageView(
                            padding: EdgeInsets.zero,
                            data: _generateGoogleAuthenticatorUri(),
                            size: 128,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildSecretKeyField(context),
                    ],
                  ),
                ),
              ),
              MSXCommonButton(
                context.l10n().copytrade_next_step,
                height: 48,
                borderRadius: 24,
                btnStyle: MSXCommonButtonStyle.black,
                enable: _secretKey?.isNotEmpty == true,
                onTap: _onNext,
              ),
              const SizedBox(height: 12),
              Center(
                child: InkWell(
                  onTap: _onDownloadTap,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      context.l10n().download_google_authenticator,
                      style: context.cvColors().textFirst.s14W500.copyWith(
                            decoration: TextDecoration.underline,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _pageTitle(BuildContext context) {
    return widget.isBind
        ? context.l10n().install_google_authenticator
        : context.l10n().change_ga_title;
  }

  Widget _buildSecretKeyField(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      height: 48,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: AutoSizeText(
              _secretKey ?? '',
              maxLines: 1,
              minFontSize: 8,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textFirst.s14W500,
            ),
          ),
          InkWell(
            onTap: _copySecretKey,
            child: Container(
              padding: const EdgeInsets.only(left: 5),
              height: 24,
              width: 24,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxUserCopyIcon,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _generateGoogleAuthenticatorUri() {
    final secretKey = _secretKey;
    if (secretKey == null || secretKey.isEmpty) {
      return '';
    }

    final userInfo = MSXUserInfoManager().getUserInfo();
    final accountName = userInfo?.userName ?? userInfo?.email ?? 'MSXUser';
    final issuer = Global.channelConfigModel?.appName ?? '';
    return 'otpauth://totp/$issuer:$accountName?secret=$secretKey&issuer=$issuer';
  }

  void _copySecretKey() {
    final text = _secretKey;
    if (text == null || text.isEmpty) {
      return;
    }
    Clipboard.setData(ClipboardData(text: text));
    XCMToast.success(context.l10n().copy_success);
  }

  void _onNext() {
    final secretKey = _secretKey;
    if (secretKey == null || secretKey.isEmpty) {
      return;
    }
    MSXSecurityCenterRouters.goGoogleAuthenticatorVerificationPage(
      context,
      faResultId: widget.faResultId,
      isBind: widget.isBind,
      faBizType: widget.faBizType,
      secretKey: secretKey,
    );
  }

  Future<void> _getGoogleSecret() async {
    MSXLoading.show();
    try {
      final value = await _repository.getGoogleSecret();
      MSXLoading.dismiss();
      if (!mounted) {
        return;
      }
      setState(() {
        _secretKey = value;
      });
    } catch (error, stackTrace) {
      MSXLoading.dismiss();
      logger.e('Failed to get Google Authenticator secret: $error',
          stackTrace: stackTrace);
    }
  }

  Future<void> _onDownloadTap() async {
    final url = Platform.isAndroid
        ? 'https://play.google.com/store/apps/details?id=com.google.android.apps.authenticator2'
        : 'https://apps.apple.com/cn/app/google-authenticator/id388497605';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
