import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_upload_image_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXDefaultVerificationPhotoPage extends StatefulWidget {
  const MSXDefaultVerificationPhotoPage(
      {super.key,
      required this.verifyCode,
      required this.realName,
      required this.cardType,
      required this.countryId,
      required this.countryCode,
      required this.cardId,
      this.kycLevel,
      this.kycType,
      this.faResultId});

  final String verifyCode;
  final String realName;
  final String cardType;
  final String countryId;
  final String countryCode;
  final String cardId;

  /// KYC 等级
  final String? kycLevel;

  /// KYC 类型
  final String? kycType;

  /// 2FA 认证凭证（前置安全验证获得）
  final String? faResultId;

  @override
  State<MSXDefaultVerificationPhotoPage> createState() =>
      MSX_DefaultVerificationPhotoPageState();
}

class MSX_DefaultVerificationPhotoPageState
    extends State<MSXDefaultVerificationPhotoPage> {
  final _repository = MSXIdentityVerificationRepository();

  String? _frontImageUrl;
  String? _backImageUrl;

  String? _videoThumbnail;

  String? _videoUrl;

  final _frontImageController = MSXUploadImageController();
  final _backImageController = MSXUploadImageController();

  /// 2FA 认证凭据，优先复用前置流程传入的凭据；超时或缺失时可在此处重新获取
  String? _faResultId;

  /// 是否为护照证件类型（护照仅有一页个人信息页，无需上传反面照）
  bool get _isPassport =>
      MSXAuthCardType.fromString(widget.cardType.toInt) ==
          MSXAuthCardType.passport ||
      widget.cardType == '${MSXAuthCardType.passport.value}';

  @override
  void initState() {
    super.initState();
    _faResultId = widget.faResultId;
    _frontImageController.addListener(() {
      _frontImageUrl = _frontImageController.imageUrl;
    });
    _backImageController.addListener(() {
      _backImageUrl = _backImageController.imageUrl;
    });
  }

  @override
  void didUpdateWidget(covariant MSXDefaultVerificationPhotoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.faResultId != oldWidget.faResultId && widget.faResultId != null) {
      _faResultId = widget.faResultId;
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardType =
        MSXAuthCardType.fromString(widget.cardType.toInt)?.title(context) ?? '';
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().copytrade_real_name),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context
                              .l10n()
                              .primary_auth_upload_tips1
                              .format([widget.realName, cardType]),
                          style: context.h3().copyWith(
                              color:
                                  context.cvColors().textSecond),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context
                              .l10n()
                              .primary_auth_upload_tips2
                              .format([cardType]),
                          style: context.h3().copyWith(
                              color:
                                  context.cvColors().textSecond),
                        ),
                      ],
                    ),
                    const SizedBox(height: 35),
                    // 证件照片上传区域：护照仅展示个人信息页（正面）上传组件，其他证件展示正反面两个上传组件
                    MSXUploadImageWidget(
                      controller: _frontImageController,
                      logo: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxIdentityVerificationPhotoBack)
      ),
                      title: _isPassport
                          ? context.l10n().front_of_passport
                          : context.l10n().primary_auth_upload_front_text,
                    ),
                    if (!_isPassport) ...[
                      const SizedBox(height: 15),
                      MSXUploadImageWidget(
                        controller: _backImageController,
                        logo: SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxIdentityVerificationPhotoBack)
        ),
                        title: context.l10n().primary_auth_upload_reverse_text,
                      ),
                    ],
                    const SizedBox(height: 15),
                    _cardWidget(
                      context,
                      imagePath: _videoThumbnail,
                      logo: context.asset(
                          MsximageAsset.assetSvgMsxIdentityVerificationVideo),
                      title: context.l10n().upload_auth_video,
                      onTap: () {
                        MSXIdentityVerificationRouters
                                .goDefaultVerificationVideoPage(context,
                                    verifyCode: widget.verifyCode)
                            .then((value) {
                          if (value != null) {
                            _videoUrl = value;
                            VideoThumbnail.thumbnailFile(
                                    video: value, imageFormat: ImageFormat.JPEG)
                                .then((value) {
                              setState(() {
                                _videoThumbnail = value;
                              });
                            });
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          _bottomWidget(context),
        ],
      ),
    );
  }

  Widget _cardWidget(BuildContext context,
      {required String logo,
      required String title,
      String? imagePath,
      VoidCallback? onTap}) {
    BorderSide borderSide = BorderSide(
      color: context.cvColors().divideFirstLine,
    );
    return Center(
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 150,
          width: 250,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: RDottedLineBorder(
                  dottedLength: 3,
                  dottedSpace: 2,
                  top: borderSide,
                  bottom: borderSide,
                  left: borderSide,
                  right: borderSide)),
          child: imagePath != null
              ? Image.file(
                  File(imagePath),
                  width: 250,
                  height: 150,
                  fit: BoxFit.cover,
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(logo),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: context.h4().copyWith(
                          color: context.cvColors().textSecond),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // 底部提交按钮：遵循明暗反色主按钮样式（浅色黑底白字、深色白底黑字）
  Widget _bottomWidget(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 15, 16, 15 + MediaQuery.of(context).padding.bottom),
      child: MSXRoundedButton(
        context.l10n().primary_auth_commit,
        height: 48,
        borderRadius: 24,
        onPressed: _onConfirm,
        backgroundColor: context.cvColors().bgInversePrimary,
        textColor: context.cvColors().textInverseMain,
      ),
    );
  }

  /// 校验接口返回的异常是否属于 2FA 凭据失效、超时或凭据不匹配
  /// 包含超时 (093)、无法操作当前流程 (094/030)、凭据不匹配 (115)、faCheckId 为空 (112) 等业务错误码
  bool _isFaCredentialError(Object? error) {
    if (error is MSXJCBizError) {
      final code = error.code;
      return code == 'UC_SERVICE_USER_IMPL_093' ||
          code == 'UC_SERVICE_USER_IMPL_094' ||
          code == 'UC_SERVICE_USER_IMPL_112' ||
          code == 'UC_SERVICE_USER_IMPL_115' ||
          code == 'UC_SERVICE_UAA_IMPL_030';
    }
    final errStr = error.toString();
    return errStr.contains('UC_SERVICE_USER_IMPL_093') ||
        errStr.contains('UC_SERVICE_USER_IMPL_094') ||
        errStr.contains('UC_SERVICE_USER_IMPL_112') ||
        errStr.contains('UC_SERVICE_USER_IMPL_115') ||
        errStr.contains('UC_SERVICE_UAA_IMPL_030');
  }

  /// 唤起 2FA 安全认证弹窗；成功获取新凭据后更新本地状态并重新提交审核
  void _request2FaAndSubmit() {
    getFaCheckItem(
            faBizType: MSXFaBizType.advanceAuth.value,
            faCheckId: null,
            userName: null)
        .then((value) {
      if (!mounted) return;
      MSXSecurityAuthenticationRouters()
          .flutterPushToAuth(context,
              faBizType: MSXFaBizType.advanceAuth,
              model: value,
              puzzleValidateString: "")
          .then((newFaResultId) {
        if (!mounted) return;
        if (newFaResultId != null && newFaResultId.isNotNullOrBlank) {
          _faResultId = newFaResultId;
          _humanAuth(newFaResultId);
        }
      });
    });
  }

  /// 提交审核：校验正面/反面/视频必填项；优先复用前置凭证，缺失时唤起 2FA
  void _onConfirm() {
    if (_frontImageUrl == null) {
      if (_frontImageController.isUploading) {
        XCMToast.warning(context.l10n().waiting_upload_front);
      } else {
        XCMToast.warning(context.l10n().please_upload_front);
      }
      return;
    }
    // 非护照证件类型必须上传反面照片；护照类型只有个人信息页，无需反面照
    if (!_isPassport && _backImageUrl == null) {
      if (_backImageController.isUploading) {
        XCMToast.warning(context.l10n().waiting_upload_back);
      } else {
        XCMToast.warning(context.l10n().please_upload_back);
      }
      return;
    }
    if (_videoUrl == null) {
      XCMToast.warning(context.l10n().please_upload_auth_video);
      return;
    }

    // 若前置流程已获得 2FA 凭据，直接复用提交；未获得或为空时在当前页发起 2FA 认证
    final currentFaResultId = _faResultId;
    if (currentFaResultId != null && currentFaResultId.isNotNullOrBlank) {
      _humanAuth(currentFaResultId);
    } else {
      _request2FaAndSubmit();
    }
  }

  /// 提交实名认证信息至后台审核
  void _humanAuth(String faResultId) {
    final videoUrl = _videoUrl;
    final frontImg = _frontImageUrl;
    // 护照类型由于无需反面照，反面字段兜底使用正面照或反面照（若存在），确保 DTO 结构与后端校验通过
    final backImg = _isPassport ? (_backImageUrl ?? _frontImageUrl) : _backImageUrl;
    if (videoUrl == null || frontImg == null || (!_isPassport && backImg == null)) {
      return;
    } else {
      final data = MSXKycAuthInfoDTO(
          realName: widget.realName,
          cardType: widget.cardType,
          countryId: widget.countryId,
          countryCode: widget.countryCode,
          cardId: widget.cardId,
          videoUrl: videoUrl,
          frontImg: frontImg,
          backImg: backImg ?? '',
          faResultId: faResultId,
          verifyCode: widget.verifyCode);
      MSXLoading.show();
      _repository.humanAuth(
        data: data,
        apiErrorHandler: (error) {
          // 若为凭据超时或无效错误，拦截全局默认错误弹窗，交由 onError 唤起重新认证
          if (_isFaCredentialError(error)) {
            return true;
          }
          return false;
        },
      ).then((value) {
        MSXLoading.dismiss();
        if (!mounted) return;
        showBasicDialog(
          context: context,
          barrierDismissible: false,
          title: context.l10n().jc_reminder,
          content: context.l10n().upload_info_success,
          positiveText: context.l10n().jc_sure,
          positiveOnPressed: () {
            context.popHybrid();
            context
                .popUntil(MSXIdentityVerificationRouters.identityVerificationMain);
          },
        );
        MSXEventsTrackUtil.track(MSXKYCEvent.kycSubmit.name, properties: {
          'nationality': data.countryId,
          'kyc_document_type': data.cardType,
        });
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
        if (!mounted) return;
        // 若前置 2FA 凭据在填写资料期间超时过期，在此处兜底重新拉起安全验证，避免用户上传的数据丢失
        if (_isFaCredentialError(error)) {
          _request2FaAndSubmit();
        }
      });
    }
  }
}
