import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_upload_image_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_title_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXResetFaItemKycPage extends StatefulWidget {
  const MSXResetFaItemKycPage({
    super.key,
    required this.faBizType,
    required this.faCheckId,
    required this.faResultId,
    this.faResetAuthId,
    this.answerArr,
  });

  final MSXFaBizType faBizType;
  final String faCheckId;
  final String faResultId;
  final String? faResetAuthId;
  final List<Map<String, dynamic>>? answerArr;

  @override
  State<MSXResetFaItemKycPage> createState() => MSX_ResetFaItemKycPageState();
}

class MSX_ResetFaItemKycPageState extends State<MSXResetFaItemKycPage>
    with LifecycleAware, LifecycleMixin {
  final _repository = MSXSecurityCenterRepository();

  /// 认证信息
  MSXUserAuthInfoVo? _authInfo;

  /// 是否可提交
  bool _submitEnable = false;

  String? _imageUrl;
  final _kycImageController = MSXUploadImageController();

  @override
  void initState() {
    super.initState();
    _kycImageController.addListener(() {
      _imageUrl = _kycImageController.imageUrl;
      _checkData();
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        _getResetKycInfo();
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSXResetTitleWidget(),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              height: 1,
              decoration: BoxDecoration(
                color: context.cvColors().bgStrokeTertiaryLine,
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _kycInfoWidget(context),
                  _uploadImgWidget(context),
                  const SizedBox(height: 40),
                  MSXCommonButton(
                    context.l10n().submint,
                    onTap: _onNext,
                    enable: _submitEnable,
                  ),
                ],
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 10),
          ],
        ),
      ),
    );
  }

  /// KYC认证信息
  Widget _kycInfoWidget(BuildContext context) {
    if (_authInfo?.countryName != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n().tfa_kyc_info, style: context.h2()),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: context.cvColors().bgThird,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                _titleValueWidget(context,
                    title: context.l10n().country_area,
                    value: _authInfo?.countryName),
                _titleValueWidget(context,
                    title: context.l10n().tfa_card,
                    value: _authInfo?.cardType?.title(context)),
                _titleValueWidget(context,
                    title: context.l10n().tfa_card_no,
                    value: _authInfo?.cardId),
                _titleValueWidget(context,
                    title: context.l10n().wallet_fiat_name,
                    value: _authInfo?.realName),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  Widget _uploadImgWidget(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n().tfa_kyc_uploadpic, style: context.h2()),
        const SizedBox(height: 15),
        _authInfo?.advanceAuthStatus == MSXUserAuthStatus.approved
            ? EasyRichText(
                context
                    .l10n()
                    .tfa_kyc_uploadtip
                    .format([context.l10n().tfa_kyc_card]),
                patternList: [
                  EasyRichTextPattern(
                    targetString: context.l10n().tfa_kyc_card,
                    style: context
                        .h3()
                        .copyWith(color: context.cvColors().textIconBrandRed),
                  )
                ],
                defaultStyle: context
                    .h3()
                    .copyWith(color: context.cvColors().textDisable),
              )
            : Text(
                context
                    .l10n()
                    .tfa_kyc_uploadtip
                    .format([context.l10n().tfa_identity_doc]),
                style: context
                    .font16()
                    .copyWith(color: context.cvColors().textDisable),
              ),
        const SizedBox(height: 20),
        MSXUploadImageWidget(
          controller: _kycImageController,
          bizType: MSXBizType.resetSecurityCenter,
          faCheckId: widget.faCheckId,
          logo: context.assetNoDark(MsximageAsset.assetPngMsxSecurityResetImg),
          isSvg: false,
          width: 320,
          height: 176,
        ),
      ],
    );
  }

  Widget _titleValueWidget(BuildContext context,
      {required String title, String? value}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: context
                  .h3()
                  .copyWith(color: context.cvColors().textDisable)),
          Text(
            value ?? '',
            style: context.h3(),
          ),
        ],
      ),
    );
  }

  void _checkData() {
    setState(() {
      _submitEnable = _imageUrl != null;
    });
  }

  /// 下一步
  void _onNext() {
    final authImg = _imageUrl;
    if (_submitEnable && authImg != null) {
      _resetFaInfo(authImg: authImg);
    }
  }

  /// 获取 kyc 信息
  void _getResetKycInfo() {
    MSXLoading.show();
    _repository
        .getResetKycInfo(
            faResultId: MSXUserInfoManager().isLogin() ? null : widget.faResultId)
        .then((value) {
      MSXLoading.dismiss();
      setState(() {
        _authInfo = value;
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 申请重置
  void _resetFaInfo({required String authImg}) {
    MSXLoading.show();
    _repository
        .resetFaItem(
            faResultId: widget.faResultId,
            faResetAuthId: widget.faResetAuthId,
            authImg: authImg,
            faBizType: widget.faBizType.value,
            faAnswerDTOS: widget.answerArr)
        .then((value) {
      MSXLoading.dismiss();
      MSXSecurityCenterRouters.goResetFaItemSuccessPage(context,
          faBizType: widget.faBizType);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }
}
