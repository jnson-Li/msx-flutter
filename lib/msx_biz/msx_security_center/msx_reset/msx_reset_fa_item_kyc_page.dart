import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_upload_image_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_warning_banner.dart';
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 内容区：大标题、正在重置的安全项说明、警告条、KYC 信息与照片上传
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 大标题“重置安全验证”
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 15),
                    child: Text(
                      context.l10n().tfa_reset_auth,
                      style: context
                          .font28()
                          .copyWith(fontWeight: FontWeight.w500),
                    ),
                  ),
                  // 正在重置的安全项说明：灰色前缀 + 加粗业务名列表
                  _resettingItemsWidget(context),
                  const SizedBox(height: 12),
                  const MSXResetWarningBanner(),
                  const SizedBox(height: 30),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _kycInfoWidget(context),
                        _uploadImgWidget(context),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 底部操作区：固定在下方的提交按钮，选择照片后可用
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: MSXCommonButton(
              context.l10n().submint,
              btnStyle: MSXCommonButtonStyle.black,
              onTap: _onNext,
              height: 48,
              borderRadius: 24,
              enable: _submitEnable,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  /// 正在重置的安全项说明行
  ///
  /// 前缀文案灰色，业务名按组合重置类型拼接（如“重置邮箱、重置谷歌验证”）并加粗显示
  Widget _resettingItemsWidget(BuildContext context) {
    final names = _bizNames(context);
    // 列表分隔符：中文使用顿号，其他语言使用逗号，属于标点差异不新增文案
    final separator =
        Localizations.localeOf(context).languageCode == 'zh' ? '、' : ', ';
    final joined = names.join(separator);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text.rich(
        TextSpan(
          style: context.font15(),
          children: [
            TextSpan(
              text: context.l10n().tfa_reset_biz_prefix,
              style: context.cvColors().textSecond.s14W400,
            ),
            TextSpan(
              text: joined,
              style: context.cvColors().textFirst.s14W500,
            ),
          ],
        ),
      ),
    );
  }

  /// 按重置业务组合返回对应的业务名多语言文案
  ///
  /// 组合类型的顺序为 谷歌、手机、邮箱，与接口枚举组合顺序保持一致
  List<String> _bizNames(BuildContext context) {
    switch (widget.faBizType) {
      case MSXFaBizType.resetEmail:
      case MSXFaBizType.notLoginResetEmail:
        return [context.l10n().tfa_resetEmail];
      case MSXFaBizType.resetMobile:
      case MSXFaBizType.notLoginResetMobile:
        return [context.l10n().reset_phone];
      case MSXFaBizType.resetGa:
      case MSXFaBizType.notLoginResetGa:
        return [context.l10n().reset_google_auth];
      case MSXFaBizType.resetGaMobile:
      case MSXFaBizType.notLoginResetGaMobile:
        return [context.l10n().reset_google_auth, context.l10n().reset_phone];
      case MSXFaBizType.resetGaEmail:
      case MSXFaBizType.notLoginResetGaEmail:
        return [
          context.l10n().reset_google_auth,
          context.l10n().tfa_resetEmail
        ];
      case MSXFaBizType.resetEmailMobile:
      case MSXFaBizType.notLoginResetEmailMobile:
        return [context.l10n().tfa_resetEmail, context.l10n().reset_phone];
      case MSXFaBizType.resetGaMobileEmail:
      case MSXFaBizType.notLoginResetGaMobileEmail:
        return [
          context.l10n().reset_google_auth,
          context.l10n().reset_phone,
          context.l10n().tfa_resetEmail
        ];
      default:
        return [];
    }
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
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: context.cvColors().borderStrong, // 边框颜色，按需替换
                width: 1,                                // 默认就是 1，可省略
              ),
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
      crossAxisAlignment: CrossAxisAlignment.start,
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
                    .font14()
                    .copyWith(color: context.cvColors().textDisable),
              ),
        const SizedBox(height: 20),
        MSXUploadImageWidget(
          controller: _kycImageController,
          bizType: MSXBizType.resetSecurityCenter,
          faCheckId: widget.faCheckId,
          logo: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxSecurityResetImg),
        colorFilter: ColorFilter.mode(
            context.cvColors().textFirst, BlendMode.srcIn),
      ),
          width: 115,
          height: 115,
          showBorder: false,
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
              style:
                   context.cvColors().textFirst.s14W400),
          Text(
            value ?? '',
            style: context.cvColors().textFirst.s14W400,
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
            faResultId:
                MSXUserInfoManager().isLogin() ? null : widget.faResultId)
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
