import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_bottom_sheets.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_media_preview.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_upload_card.dart';
import 'package:msx/msx_common/msx_image_format.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:path/path.dart' as path;
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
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
      this.faResultId,
      this.uploadFileOverride,
      this.recordVideoOverride,
      this.pickImageOverride});

  /// 证件照最大 5MB 限制
  static const int maxImageSizeInBytes = 5 * 1024 * 1024;

  /// 认证视频最大 50MB 限制
  static const int maxVideoSizeInBytes = 50 * 1024 * 1024;

  /// 支持的视频扩展名
  static const List<String> allowedVideoExtensions = [
    '.mp4',
    '.ogg',
    '.webm',
    '.3gp',
    '.mov',
  ];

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

  /// 测试覆盖：自定义文件上传实现
  final Future<String?> Function(String filePath)? uploadFileOverride;

  /// 测试覆盖：自定义录制视频返回本地路径
  final Future<String?> Function()? recordVideoOverride;

  /// 测试覆盖：自定义相册/相机选取图片
  final Future<File?> Function(ImageSource source)? pickImageOverride;

  /// 同步校验证件图片前 12 字节魔数是否属于 jpg / jpeg / png，避免读取整图占用内存
  static bool isValidImageFileSync(File file) {
    if (!file.existsSync()) return false;
    final raf = file.openSync();
    try {
      final bytes = raf.readSync(12);
      for (final type in const [
        MSXImageMIMEType.jpg,
        MSXImageMIMEType.jpeg,
        MSXImageMIMEType.png,
      ]) {
        if (type.isType(bytes)) {
          return true;
        }
      }
      return false;
    } finally {
      raf.closeSync();
    }
  }

  /// 校验证件图片魔数格式是否属于 jpg / jpeg / png
  static Future<bool> isValidImageFile(File file) async {
    return isValidImageFileSync(file);
  }

  /// 校验视频扩展名是否支持（无扩展名时交由服务端判定）
  static bool isValidVideoExtension(String filePath) {
    final ext = path.extension(filePath).toLowerCase();
    if (ext.isEmpty) return true;
    return allowedVideoExtensions.contains(ext);
  }

  @override
  State<MSXDefaultVerificationPhotoPage> createState() =>
      MSX_DefaultVerificationPhotoPageState();
}

class MSX_DefaultVerificationPhotoPageState
    extends State<MSXDefaultVerificationPhotoPage> {
  static const Key frontCardKey = ValueKey('kyc-front-upload-card');
  static const Key backCardKey = ValueKey('kyc-back-upload-card');
  static const Key videoCardKey = ValueKey('kyc-video-upload-card');
  static const Key frontDeleteKey = ValueKey('kyc-front-delete-btn');
  static const Key backDeleteKey = ValueKey('kyc-back-delete-btn');
  static const Key videoDeleteKey = ValueKey('kyc-video-delete-btn');

  final _repository = MSXIdentityVerificationRepository();
  final _imagePicker = ImagePicker();

  String? _frontImageUrl;
  String? _frontLocalPath;
  MSXKycUploadStatus _frontStatus = MSXKycUploadStatus.ready;
  int _frontSeq = 0;

  String? _backImageUrl;
  String? _backLocalPath;
  MSXKycUploadStatus _backStatus = MSXKycUploadStatus.ready;
  int _backSeq = 0;

  String? _videoUrl;
  String? _videoLocalPath;
  String? _videoThumbnail;
  MSXKycUploadStatus _videoStatus = MSXKycUploadStatus.ready;
  int _videoSeq = 0;

  /// 2FA 认证凭据，优先复用前置流程传入的凭据；超时或缺失时可在此处重新获取
  String? _faResultId;

  /// 是否为护照证件类型（护照仅有一页个人信息页，无需上传反面照）
  bool get _isPassport =>
      MSXAuthCardType.fromString(widget.cardType.toInt) ==
          MSXAuthCardType.passport ||
      widget.cardType == '${MSXAuthCardType.passport.value}';

  /// 必填资料是否均已上传成功且无项处于上传中
  bool get _canSubmit =>
      _frontImageUrl != null &&
      (_isPassport || _backImageUrl != null) &&
      _videoUrl != null &&
      _frontStatus != MSXKycUploadStatus.uploading &&
      _backStatus != MSXKycUploadStatus.uploading &&
      _videoStatus != MSXKycUploadStatus.uploading;

  @override
  void initState() {
    super.initState();
    _faResultId = widget.faResultId;
  }

  @override
  void didUpdateWidget(covariant MSXDefaultVerificationPhotoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.faResultId != oldWidget.faResultId && widget.faResultId != null) {
      _faResultId = widget.faResultId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();

    return Scaffold(
      appBar: const MSXJCAppBar(title: ''),
      body: Column(
        children: [
          // 主滚动区域：大标题与提示 + 证件照并排上传 + 验证码与认证视频上传
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.identity,
                    style: colors.textFirst.s24W600.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.kyc_real_name_tip,
                    style: colors.textSecond.s14W400,
                  ),
                  const SizedBox(height: 24),
                  _buildIdPhotosSection(context),
                  const SizedBox(height: 24),
                  _buildVideoSection(context),
                ],
              ),
            ),
          ),
          _bottomWidget(context),
        ],
      ),
    );
  }

  /// 上传证件照区域：标题 + 限制说明 + 正反面并排卡片（护照仅展示左侧正面）
  Widget _buildIdPhotosSection(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.kyc_upload_id_photo_title, style: colors.textFirst.s16W600),
        const SizedBox(height: 6),
        Text(l10n.kyc_upload_id_photo_desc, style: colors.textSecond.s14W400),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MSXKycUploadCard(
                key: frontCardKey,
                status: _frontStatus,
                lightPlaceholderAsset:
                    MsximageAsset.assetSvgMsxKycIdFrontPlaceholder,
                darkPlaceholderAsset:
                    MsximageAsset.assetSvgMsxKycIdFrontPlaceholderDark,
                actionLabel: l10n.photograph,
                localThumbnailPath: _frontLocalPath,
                caption: _isPassport
                    ? l10n.front_of_passport
                    : l10n.kyc_id_front_photo,
                deleteButtonKey: frontDeleteKey,
                onActionTap: () => _handlePhotoCardTap(isFront: true),
                onDeleteTap: () => _resetPhotoSlot(isFront: true),
                onPreviewTap: () {
                  final localPath = _frontLocalPath;
                  if (localPath != null) {
                    showKycImagePreview(context, filePath: localPath);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _isPassport
                  ? const SizedBox()
                  : MSXKycUploadCard(
                      key: backCardKey,
                      status: _backStatus,
                      lightPlaceholderAsset:
                          MsximageAsset.assetSvgMsxKycIdBackPlaceholder,
                      darkPlaceholderAsset:
                          MsximageAsset.assetSvgMsxKycIdBackPlaceholderDark,
                      actionLabel: l10n.photograph,
                      localThumbnailPath: _backLocalPath,
                      caption: l10n.kyc_id_back_photo,
                      deleteButtonKey: backDeleteKey,
                      onActionTap: () => _handlePhotoCardTap(isFront: false),
                      onDeleteTap: () => _resetPhotoSlot(isFront: false),
                      onPreviewTap: () {
                        final localPath = _backLocalPath;
                        if (localPath != null) {
                          showKycImagePreview(context, filePath: localPath);
                        }
                      },
                    ),
            ),
          ],
        ),
      ],
    );
  }

  /// 上传认证视频区域：步骤说明 + 数字验证码展示框 + 视频上传卡片
  Widget _buildVideoSection(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final digits = widget.verifyCode.split('');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.upload_auth_video, style: colors.textFirst.s16W600),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: l10n.kyc_upload_video_step1,
            style: colors.textSecond.s14W400,
            children: [
              TextSpan(text: widget.verifyCode, style: colors.textFirst.s14W500),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 验证码数字展示箱：独立圆角边框，均匀排列每位数字
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.borderSubtle, width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final digit in digits)
                Text(digit, style: colors.textFirst.s20W500),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(l10n.kyc_upload_video_step2, style: colors.textSecond.s14W400),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: MSXKycUploadCard(
                key: videoCardKey,
                status: _videoStatus,
                lightPlaceholderAsset:
                    MsximageAsset.assetSvgMsxKycVideoPlaceholder,
                darkPlaceholderAsset:
                    MsximageAsset.assetSvgMsxKycVideoPlaceholderDark,
                actionLabel: l10n.kyc_upload_action,
                localThumbnailPath: _videoThumbnail,
                isVideo: true,
                deleteButtonKey: videoDeleteKey,
                onActionTap: _handleVideoCardTap,
                onDeleteTap: _resetVideoSlot,
                onPreviewTap: () {
                  final videoPath = _videoLocalPath;
                  if (videoPath != null) {
                    showKycVideoPreview(context, filePath: videoPath);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  /// 清除已选/已上传的证件照并递增并发序号
  void _resetPhotoSlot({required bool isFront}) {
    setState(() {
      if (isFront) {
        _frontSeq++;
        _frontImageUrl = null;
        _frontLocalPath = null;
        _frontStatus = MSXKycUploadStatus.ready;
      } else {
        _backSeq++;
        _backImageUrl = null;
        _backLocalPath = null;
        _backStatus = MSXKycUploadStatus.ready;
      }
    });
  }

  /// 清除已录/已上传的视频状态并递增并发序号
  void _resetVideoSlot() {
    setState(() {
      _videoSeq++;
      _videoUrl = null;
      _videoLocalPath = null;
      _videoThumbnail = null;
      _videoStatus = MSXKycUploadStatus.ready;
    });
  }

  /// 处理正面或反面证件照卡片点击：待上传时弹出「相册/相机」选择；失败时优先重传已有本地文件
  Future<void> _handlePhotoCardTap({required bool isFront}) async {
    final currentStatus = isFront ? _frontStatus : _backStatus;
    final currentLocalPath = isFront ? _frontLocalPath : _backLocalPath;

    if (currentStatus == MSXKycUploadStatus.failure &&
        currentLocalPath != null &&
        File(currentLocalPath).existsSync()) {
      await _uploadImageFile(File(currentLocalPath), isFront: isFront);
      return;
    }

    final source = await showKycUploadMethodSheet(context);
    if (source == null || !mounted) return;

    final picked = await _pickImage(source);
    if (picked == null || !mounted) return;

    final fileSize = picked.existsSync() ? picked.lengthSync() : 0;
    if (fileSize > MSXDefaultVerificationPhotoPage.maxImageSizeInBytes) {
      XCMToast.warning(context.l10n().kyc_image_size_exceed_5m);
      return;
    }

    final validFormat =
        MSXDefaultVerificationPhotoPage.isValidImageFileSync(picked);
    if (!validFormat) {
      XCMToast.warning(context.l10n().image_format_error);
      return;
    }

    await _uploadImageFile(picked, isFront: isFront);
  }

  /// 从相册或相机安全获取图片文件，取消选择时返回 null 而不抛出异常
  Future<File?> _pickImage(ImageSource source) async {
    if (widget.pickImageOverride != null) {
      return widget.pickImageOverride!(source);
    }
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 100,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (picked == null) return null;
      return File(picked.path);
    } catch (e) {
      logger.e('pick image error: $e');
      if (source == ImageSource.camera && mounted) {
        MSXJCPermission.camera.permissionSettingPrompt(context);
      }
      return null;
    }
  }

  /// 上传证件照并按并发序号更新卡片状态，防止删除或重传后旧请求回写覆盖
  Future<void> _uploadImageFile(File file, {required bool isFront}) async {
    final seq = isFront ? ++_frontSeq : ++_backSeq;
    setState(() {
      if (isFront) {
        _frontStatus = MSXKycUploadStatus.uploading;
        _frontLocalPath = file.path;
        _frontImageUrl = null;
      } else {
        _backStatus = MSXKycUploadStatus.uploading;
        _backLocalPath = file.path;
        _backImageUrl = null;
      }
    });

    try {
      final url = await _performUpload(file.path);
      if (!mounted) return;
      if ((isFront && seq != _frontSeq) || (!isFront && seq != _backSeq)) {
        return;
      }
      if (url != null && url.isNotEmpty) {
        setState(() {
          if (isFront) {
            _frontImageUrl = url;
            _frontStatus = MSXKycUploadStatus.success;
          } else {
            _backImageUrl = url;
            _backStatus = MSXKycUploadStatus.success;
          }
        });
      } else {
        throw StateError('empty upload url');
      }
    } catch (e) {
      logger.e('upload id photo error: $e');
      if (!mounted) return;
      if ((isFront && seq != _frontSeq) || (!isFront && seq != _backSeq)) {
        return;
      }
      XCMToast.warning(context.l10n().network_error_and_retry);
      setState(() {
        if (isFront) {
          _frontImageUrl = null;
          _frontStatus = MSXKycUploadStatus.failure;
        } else {
          _backImageUrl = null;
          _backStatus = MSXKycUploadStatus.failure;
        }
      });
    }
  }

  Future<String?> _performUpload(String filePath) {
    final override = widget.uploadFileOverride;
    if (override != null) {
      return override(filePath);
    }
    return _repository.upLoadFile(filePath: filePath);
  }

  /// 点击视频卡片：跳转录制页面拿回本地视频路径后，在当前卡片内校验并上传
  Future<void> _handleVideoCardTap() async {
    final existingPath = _videoLocalPath;
    if (_videoStatus == MSXKycUploadStatus.failure &&
        existingPath != null &&
        File(existingPath).existsSync()) {
      await _uploadVideoFile(existingPath);
      return;
    }

    final String? recordedPath;
    if (widget.recordVideoOverride != null) {
      recordedPath = await widget.recordVideoOverride!();
    } else {
      recordedPath =
          await MSXIdentityVerificationRouters.goDefaultVerificationVideoPage(
        context,
        verifyCode: widget.verifyCode,
        returnLocalFile: true,
      );
    }
    if (recordedPath == null || recordedPath.isEmpty || !mounted) return;

    if (!MSXDefaultVerificationPhotoPage.isValidVideoExtension(recordedPath)) {
      XCMToast.warning(context.l10n().network_error_and_retry);
      return;
    }

    final videoFile = File(recordedPath);
    if (videoFile.existsSync()) {
      final size = videoFile.lengthSync();
      if (size > MSXDefaultVerificationPhotoPage.maxVideoSizeInBytes) {
        XCMToast.warning(context.l10n().kyc_video_size_exceed_50m);
        return;
      }
    }

    await _uploadVideoFile(recordedPath);
  }

  /// 在卡片内上传本地录制的认证视频，并异步生成缩略图
  Future<void> _uploadVideoFile(String filePath) async {
    final seq = ++_videoSeq;
    setState(() {
      _videoStatus = MSXKycUploadStatus.uploading;
      _videoLocalPath = filePath;
      _videoUrl = null;
    });

    // 异步生成视频首帧缩略图，生成失败不阻断视频上传
    VideoThumbnail.thumbnailFile(
      video: filePath,
      imageFormat: ImageFormat.JPEG,
    ).then((thumb) {
      if (!mounted || seq != _videoSeq || thumb == null) return;
      setState(() {
        _videoThumbnail = thumb;
      });
    }).catchError((Object e) {
      logger.e('video thumbnail error: $e');
    });

    try {
      final url = await _performUpload(filePath);
      if (!mounted || seq != _videoSeq) return;
      if (url != null && url.isNotEmpty) {
        setState(() {
          _videoUrl = url;
          _videoStatus = MSXKycUploadStatus.success;
        });
      } else {
        throw StateError('empty video upload url');
      }
    } catch (e) {
      logger.e('upload auth video error: $e');
      if (!mounted || seq != _videoSeq) return;
      XCMToast.warning(context.l10n().network_error_and_retry);
      setState(() {
        _videoUrl = null;
        _videoStatus = MSXKycUploadStatus.failure;
      });
    }
  }

  /// 底部提交按钮：资料未全部上传完成时呈禁用态，全部上传成功后启用明暗反色胶囊按钮
  Widget _bottomWidget(BuildContext context) {
    final colors = context.cvColors();
    final canSubmit = _canSubmit;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: MSXRoundedButton(
          context.l10n().primary_auth_commit,
          height: 48,
          borderRadius: 24,
          onPressed: canSubmit ? _onConfirm : null,
          backgroundColor:
              canSubmit ? colors.bgInversePrimary : colors.bgInput,
          textColor: canSubmit ? colors.textInverseMain : colors.textDisable,
        ),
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
      if (_frontStatus == MSXKycUploadStatus.uploading) {
        XCMToast.warning(context.l10n().waiting_upload_front);
      } else {
        XCMToast.warning(context.l10n().please_upload_front);
      }
      return;
    }
    // 非护照证件类型必须上传反面照片；护照类型只有个人信息页，无需反面照
    if (!_isPassport && _backImageUrl == null) {
      if (_backStatus == MSXKycUploadStatus.uploading) {
        XCMToast.warning(context.l10n().waiting_upload_back);
      } else {
        XCMToast.warning(context.l10n().please_upload_back);
      }
      return;
    }
    if (_videoUrl == null) {
      if (_videoStatus == MSXKycUploadStatus.uploading) {
        XCMToast.warning(context.l10n().kyc_waiting_upload_video);
      } else {
        XCMToast.warning(context.l10n().please_upload_auth_video);
      }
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
