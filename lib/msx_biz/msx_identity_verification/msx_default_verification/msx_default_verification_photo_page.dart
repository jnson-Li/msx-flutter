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
      this.kycType});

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

  @override
  void initState() {
    super.initState();
    _frontImageController.addListener(() {
      _frontImageUrl = _frontImageController.imageUrl;
    });
    _backImageController.addListener(() {
      _backImageUrl = _backImageController.imageUrl;
    });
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
                    MSXUploadImageWidget(
                      controller: _frontImageController,
                      logo: context.asset(
                          MsximageAsset.assetSvgMsxIdentityVerificationPhotoFront),
                      title: context.l10n().primary_auth_upload_front_text,
                    ),
                    const SizedBox(height: 15),
                    MSXUploadImageWidget(
                      controller: _backImageController,
                      logo: context.asset(
                          MsximageAsset.assetSvgMsxIdentityVerificationPhotoBack),
                      title: context.l10n().primary_auth_upload_reverse_text,
                    ),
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

  Widget _bottomWidget(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 15, 16, 15 + MediaQuery.of(context).padding.bottom),
      child: MSXRoundedButton(
        context.l10n().primary_auth_commit,
        height: 48,
        borderRadius: 24,
        onPressed: _onConfirm,
        backgroundColor: context.cvColors().main,
        textColor: context.cvColors().textWhite,
      ),
    );
  }

  /// 提交审核
  void _onConfirm() {
    if (_frontImageUrl == null) {
      if (_frontImageController.isUploading) {
        XCMToast.warning(context.l10n().waiting_upload_front);
      } else {
        XCMToast.warning(context.l10n().please_upload_front);
      }
      return;
    }
    if (_backImageUrl == null) {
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

    /// 进行2fa认证
    getFaCheckItem(
            faBizType: MSXFaBizType.advanceAuth.value,
            faCheckId: null,
            userName: null)
        .then((value) {
      MSXSecurityAuthenticationRouters()
          .flutterPushToAuth(context,
              faBizType: MSXFaBizType.advanceAuth,
              model: value,
              puzzleValidateString: "")
          .then((faResultId) {
        if (faResultId != null && faResultId.isNotNullOrBlank) {
          _humanAuth(faResultId);
        }
      });
    });
  }

  /// 提交认证
  void _humanAuth(String faResultId) {
    final videoUrl = _videoUrl;
    final frontImg = _frontImageUrl;
    final backImg = _backImageUrl;
    if (videoUrl == null || frontImg == null || backImg == null) {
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
          backImg: backImg,
          faResultId: faResultId,
          verifyCode: widget.verifyCode);
      MSXLoading.show();
      _repository.humanAuth(data: data).then((value) {
        MSXLoading.dismiss();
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
      });
    }
  }
}
