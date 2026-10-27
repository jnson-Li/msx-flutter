import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_idensic_mobile_sdk_plugin/flutter_idensic_mobile_sdk_plugin.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';
import 'package:msx/generated/jc_assets.dart';

/// 新版-KYC认证主页
class MSXIdentityVerificationMainV2Page extends StatefulWidget {
  const MSXIdentityVerificationMainV2Page(
      {super.key, this.country, this.authType});

  final MSXCountry? country;

  final MSXIdentityVerificationAuthType? authType;

  @override
  State<MSXIdentityVerificationMainV2Page> createState() =>
      MSX_IdentityVerificationMainV2PageState();
}

class MSX_IdentityVerificationMainV2PageState
    extends State<MSXIdentityVerificationMainV2Page>
    with LifecycleAware, LifecycleMixin {
  final _repository = MSXIdentityVerificationRepository();

  /// 认证方式
  MSXIdentityVerificationAuthType? _authType;

  /// 用户选择的国家
  MSXCountry? _userCountry;

  /// 个人认证信息
  MSXUserAuthInfoVo? _userAuthInfo;

  /// 股票认证
  MSXStockAuthModel? _stockAuthModel;

  /// 是否地址认证（0:未认证 1:审核中 2:审核通过 3:审核不通过）
  int? _addressAuth;

  /// 认证等级
  MSXAuthLevel get _authLevel {
    final userAuthStatus = _userAuthInfo?.advanceAuthStatus;
    if (userAuthStatus == MSXUserAuthStatus.approved) {
      return MSXAuthLevel.advanceAuth;
    }
    return MSXAuthLevel.notVerify;
  }

  @override
  void initState() {
    super.initState();
    _authType = widget.authType ?? MSXIdentityVerificationAuthType.personal;
    _userCountry = widget.country;
    MSXEventsTrackUtil.track(MSXKYCEvent.kycPageView.name);
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        if (_authType == MSXIdentityVerificationAuthType.personal &&
            _userCountry == null) {
          /// 没有选择国家判断为直接进入界面，此时需要判断用户认证方式，并提示用户选择一个国家
          _checkUserAuth();
        } else {
          _getData();
        }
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
    // return MSXIdentityVerificationAddressPage();
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context
            .l10n()
            .identity_verification_authentication,
        actions: [
          Visibility(
            visible: _userAuthInfo?.advanceAuthStatus ==
                MSXUserAuthStatus.approved,
            child: InkWell(
              onTap: () {
                if (_userAuthInfo != null) {
                  context.push(MSXIdentityVerificationRouters
                      .identityVerificationPersonInfo, extra: _userAuthInfo);
                }
              },
              child: SvgPicture.asset(
                context.asset(
                    MsximageAsset.assetSvgMsxIdentityAuthenticationPerson,
                    noDark: true),
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(
                    context
                        .cvColors()
                        .textFirst, BlendMode.srcATop),
              ),
            ),
          ),
        ],
      ),
      body: _bodyWidget(),
    );
  }

  Widget _bodyWidget() {
    switch (_userAuthInfo?.advanceAuthStatus) {
      case MSXUserAuthStatus.notSubmit :
        return MSXNotSubmitWidget(() => _onVerification());
      case MSXUserAuthStatus.inReview :
        return const MSXInReviewWidget();
      case MSXUserAuthStatus.approved :
        return MSXApprovedWidget(stockAuthModel: _stockAuthModel,);
      case MSXUserAuthStatus.unapprovedAndRetry :
        return MSXUnApprovedWidget(_userAuthInfo?.advanceAuthStatus,
            _userAuthInfo?.failReason ?? '', () => _onVerification());
      case MSXUserAuthStatus.unapprovedAndEnd :
        return MSXUnApprovedWidget(
            _userAuthInfo?.advanceAuthStatus, _userAuthInfo?.failReason ?? '',
            null);
      default:
        return const SizedBox();
    }
  }

  /// 判断用户认证方式
  void _checkUserAuth() {
    MSXLoading.show();
    _repository.enterpriseAuthInfo().then((value) {
      MSXLoading.dismiss();
      if (value?.isEnterpriseAuth == true) {
        // 企业认证
        _authType = MSXIdentityVerificationAuthType.enterprise;
      } else {
        _authType = MSXIdentityVerificationAuthType.personal;
      }
      setState(() {});
      _getData();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// 加载数据
  void _getData() {
    EasyLoading.show();
    // 个人认证信息
    _repository.getRealAuthInfo().then((value) {
      EasyLoading.dismiss();
      final userAuthInfoVo = value?.userAuthInfoVo;
      switch (userAuthInfoVo?.advanceAuthStatus) {
        case MSXUserAuthStatus.inReview:
        case MSXUserAuthStatus.approved:
        // `审核中`与`审核通过`展示认证的国家
          _userCountry = value?.country;
          break;
        case MSXUserAuthStatus.unapprovedAndRetry:
        case MSXUserAuthStatus.unapprovedAndEnd:
          _userCountry ??= value?.country;
          break;
        case MSXUserAuthStatus.notSubmit:
        case null:
          if (_userCountry == null) {
            MSXCountryCacheManager()
                .getCountryInfo(behavior: MSXUserBehavior.kycAuth)
                .then((value) {
              setState(() {
                _userCountry = value?.ipCountry;
              });
            }).onError((error, stackTrace) {
              logger.e(error.toString());
            });
          }
          break;
      }
      setState(() {
        _userAuthInfo = userAuthInfoVo;
      });
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
      logger.e(error.toString());
    });

    // 股票前置交易
    _getStockAddressAuth();
  }

  // 股票
  void _getStockAddressAuth() {
    // 股票前置交易
    MSXStockCheckKYCController().getAuthModel().then((value) {
      setState(() {
        _stockAuthModel = MSXStockCheckKYCController().authModel;
        _addressAuth = _stockAuthModel?.addressAuth ?? 0;
      });
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
      logger.e(error.toString());
    });
  }

  // 去认证
  void _onVerification() {
    EasyLoading.show();
    pushToCountryCodePage(context,
        behavior: MSXUserBehavior.kycAuth, isOnlyLocation: true)
        .then((value) {
      if (value == null) return;
      _userCountry = value;
      _onUserVerification();
      EasyLoading.dismiss();
    }).catchError((err) {
      EasyLoading.dismiss();
    });
  }

  Future<void> _onLoadH5Verification(MSXKycAccessInfoVO? value) async {
    // sumsub认证
    sumsubVerify(String? token, String? countryNameAlph3) {
      if (token == null || countryNameAlph3 == null) return;
      _launchSDK(token, countryNameAlph3);
      MSXEventsTrackUtil.track(MSXKYCEvent.kycStartClick.name, properties: {
        'kyc_type': _authType.toString(),
        'kyc_level': _authLevel.toString(),
        'page_name': 'account_info',
      });
    }

    // 检查是否为重签包
    if (Platform.isIOS &&
        MSXAppInfoManager().appInfo?.appChannel == "apple-enterprise") {
      // 重签包，直接打开H5
      final uri = Uri.parse(value?.verifyUrl ?? '');
      if (await canLaunchUrl(uri)) {
        pushToWebView(url: value?.verifyUrl ?? '');
      }
    } else {
      sumsubVerify(value?.token, value?.countryNameAlph3);
    }
  }

  // 去个人认证
  void _onUserVerification() async {
    final countryId = _userCountry?.id;
    if (countryId == null) return;

    // 人工认证：选择国家后先进行 2FA 安全验证，成功获取凭据后再进入信息填写与拍照页面
    manualVerify(int? verifyCode) {
      if (verifyCode == null) return;
      MSXLoading.show();
      getFaCheckItem(
              faBizType: MSXFaBizType.advanceAuth.value,
              faCheckId: null,
              userName: null)
          .then((checkItem) {
        MSXLoading.dismiss();
        if (!mounted) return;
        MSXSecurityAuthenticationRouters()
            .flutterPushToAuth(context,
                faBizType: MSXFaBizType.advanceAuth,
                model: checkItem,
                puzzleValidateString: "")
            .then((faResultId) {
          if (!mounted) return;
          if (faResultId != null && faResultId.isNotNullOrBlank) {
            MSXIdentityVerificationRouters.goDefaultVerificationMessagePage(
                context,
                verifyCode: verifyCode,
                country: _userCountry,
                kycLevel: _authLevel.toString(),
                kycType: _authType.toString(),
                faResultId: faResultId);
            MSXEventsTrackUtil.track(MSXKYCEvent.kycStartClick.name, properties: {
              'kyc_type': _authType.toString(),
              'kyc_level': _authLevel.toString(),
              'page_name': 'account_info',
            });
          }
        });
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    }

    MSXLoading.show();
    // 获取认证方式
    _repository.authType(countryId: countryId).then((value) {
      final type = value?.type ?? MSXKycType.manual;
      // 获取认证所需数据
      _repository
          .authAccess(countryId: countryId, type: type.value)
          .then((value) {
        MSXLoading.dismiss();
        switch (type) {
          case MSXKycType.manual:
            manualVerify(value?.verifyCode);
            break;
          case MSXKycType.sumsub:
            _onLoadH5Verification(value);
            break;
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  /// sumsub认证
  void _launchSDK(String token, String countryNameAlph3) async {
    // From your backend get an access token for the applicant to be verified.
    // The token must be generated with `levelName` and `userId`,
    // where `levelName` is the name of a level configured in your dashboard.
    //
    // The sdk will work in the production or in the sandbox environment
    // depend on which one the `accessToken` has been generated on.
    //
    final String accessToken = token;

    // The access token has a limited lifespan and when it's expired, you must provide another one.
    // So be prepared to get a new token from your backend.
    onTokenExpiration() async {
      // call your backend to fetch a new access token
      final countryId = _userCountry?.id;
      if (countryId == null) return null;
      try {
        final result = await _repository.authAccess(
            countryId: countryId, type: MSXKycType.sumsub.value);
        return result?.token;
      } catch (e) {
        return null;
      }
    }

    onStatusChanged(SNSMobileSDKStatus newStatus,
        SNSMobileSDKStatus prevStatus) {
      logger.d("The SDK status was changed: $prevStatus -> $newStatus");
    }

    final locale =
    Locale(mapToSumsubLang(MSXAppInfoManager().appInfo?.lang ?? 'en'));

    final snsMobileSDK = SNSMobileSDK.init(accessToken, onTokenExpiration)
        .withHandlers(
      // optional handlers
        onStatusChanged: onStatusChanged)
        .withApplicantConf({'country': countryNameAlph3})
        .withDebug((kDebugMode || kProfileMode)) // set debug mode if required
        .withLocale(
        locale) // optional, for cases when you need to override the system locale
        .withTheme(_sumsubTheme())
        .build();

    final SNSMobileSDKResult result = await snsMobileSDK.launch();
    logger.d("Completed with result: $result");
  }

  Map<String, dynamic> _sumsubTheme() {
    return {
      'universal': {
        'colors': {
          'primaryButtonBackground': '#BCFF2F',
          'primaryButtonBackgroundDisabled': '#BCFF2F66',
          'primaryButtonBackgroundHighlighted': '#BCFF2F',
          'secondaryButtonContent': '#BCFF2F',
          'secondaryButtonContentDisabled': '#BCFF2F66',
          'secondaryButtonContentHighlighted': '#BCFF2F',
        },
      },
    };
  }
}

/// 未提交
class MSXNotSubmitWidget extends StatelessWidget {
  final VoidCallback onTap;

  MSXNotSubmitWidget(this.onTap);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        border: Border.all(
                            color: context
                                .cvColors()
                                .borderSubtle, width: 1),
                        borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context
                            .l10n()
                            .identity_verification_provide_tip,
                            style: context
                                .cvColors()
                                .textFirst
                                .s18W600),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            SvgPicture.asset(
                                context.asset(MsximageAsset.assetSvgMsxIdentityAuthDocument),
                                width: 20,
                                height: 20),
                            const SizedBox(width: 8),
                            Text(
                                context
                                    .l10n()
                                    .identity_verification_provide_tip_documents,
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s14W400),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            SvgPicture.asset(
                                context.asset(MsximageAsset.assetSvgMsxIdentityAuthFace),
                                width: 20,
                                height: 20),
                            const SizedBox(width: 8),
                            Text(
                                context
                                    .l10n()
                                    .identity_verification_provide_tip_face,
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s14W400),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, top: 16, bottom: 8),
                    decoration: BoxDecoration(
                        border: Border.all(
                            color: context
                                .cvColors()
                                .borderSubtle, width: 1),
                        borderRadius: BorderRadius.circular(12)),
                    child: Table(
                      columnWidths: const {
                        0: FlexColumnWidth(2), // 第0列占2份宽度
                        1: FlexColumnWidth(1), // 第1列占1份宽度
                        2: FlexColumnWidth(1), // 第2列占1份宽度
                      },
                      defaultVerticalAlignment: TableCellVerticalAlignment
                          .middle,
                      children: [
                        // 表头行
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .identity_verification_tip1,
                                // "Benefits and limits"
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s16W600,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                  bottom: 8, left: 8, right: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .identity_verification_tip2,
                                // "Not verified"
                                textAlign: TextAlign.center,
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s16W600,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .identity_verification_tip3, // "Verified"
                                textAlign: TextAlign.center,
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s16W600,
                              ),
                            ),
                          ],
                        ),
                        // 数据行1
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .identity_verification_tip7,
                                // "Crypto & fiat deposit"
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s12W400,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 16),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // 数据行2
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .identity_verification_tip8,
                                // "Crypto & fiat deposit"
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s12W400,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 16),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationErrorIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // 数据行3
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .identity_verification_tip5, // "Trading"
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s12W400,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 16),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // 数据行4
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .identity_verification_tip6, // "C2C"
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s12W400,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationErrorIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // 数据行5
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .user_center_coin_withdraw, // '提币'
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s12W400,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationSuccessIcon),
                                  width: 16,
                                  height: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ).wrapScrollView(),
            ),
            const SizedBox(height: 16),
            MSXCommonButton(
              onTap: onTap,
              height: 40,
              context
                  .l10n()
                  .identity_verification_go_authentication,
              borderRadius: 8,
              enableBackgroundColor: context
                  .cvColors()
                  .bgInversePrimary,
              textSize: 16,
              enableTextColor: context
                  .cvColors()
                  .textInverseMain,
            )
          ],
        ),
      ),
    );
  }
}

/// 审核中控件
class MSXInReviewWidget extends StatelessWidget {
  const MSXInReviewWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsetsGeometry.only(top: 254),
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
              context.asset(
                  MsximageAsset.assetSvgMsxIdentityAuthenticationInReview),
              width: 64,
              height: 64),
          const SizedBox(height: 10),
          Text(context
              .l10n()
              .identity_verification_under_reivew,
              style: context
                  .cvColors()
                  .textFirst
                  .s20W600),
          const SizedBox(height: 4),
          Text(context
              .l10n()
              .identity_verification_under_reivew_tip,
              style: context
                  .cvColors()
                  .textFirst
                  .s12W400),
        ],
      ),
    );
  }
}

/// 审核失败控件
class MSXUnApprovedWidget extends StatelessWidget {
  final MSXUserAuthStatus? userAuthStatus;
  final String errReason;
  final VoidCallback? onTap;

  MSXUnApprovedWidget(this.userAuthStatus, this.errReason, this.onTap);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Container(
            alignment: Alignment.topCenter,
            margin: const EdgeInsetsGeometry.only(top: 254),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIdentityAuthenticationUnapproved),
                    width: 64,
                    height: 64),
                const SizedBox(height: 10),
                Text(context
                    .l10n()
                    .identity_verification_error_reivew,
                    style: context
                        .cvColors()
                        .textFirst
                        .s20W600),
                const SizedBox(height: 4),
                Text(errReason, style: context
                    .cvColors()
                    .textFirst
                    .s12W400),
              ],
            ),
          ),
          const Spacer(),
          Visibility(
            visible: userAuthStatus == MSXUserAuthStatus.unapprovedAndRetry,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: MSXCommonButton(
                onTap: onTap,
                height: 40,
                context
                    .l10n()
                    .identity_verification_recertification,
                borderRadius: 999,
                enableBackgroundColor: context
                    .cvColors()
                    .bgInversePrimary,
                textSize: 16,
                enableTextColor: context
                    .cvColors()
                    .textInverseMain,
              ),
            ),
          )
        ],
      ),
    );
  }
}

/// 审核成功
class MSXApprovedWidget extends StatelessWidget {
  const MSXApprovedWidget({
    super.key,
    this.stockAuthModel});

  final MSXStockAuthModel? stockAuthModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              border: Border.all(color: context
                  .cvColors()
                  .borderSubtle, width: 1),
              borderRadius: BorderRadius.circular(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context
                  .l10n()
                  .identity_verification_your_current_permission,
                  style: context
                      .cvColors()
                      .textFirst
                      .s18W600),
              const SizedBox(height: 16),
              Row( // 充值或法币入金
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context
                      .l10n()
                      .identity_verification_tip4,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                  Text(context
                      .l10n()
                      .unlimit,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                ],
              ),
              const SizedBox(height: 16),
              Row( // 交易
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context
                      .l10n()
                      .identity_verification_tip7,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                  Text(context
                      .l10n()
                      .unlimit,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                ],
              ),
              const SizedBox(height: 16),
              Row( // 提现
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context
                      .l10n()
                      .identity_verification_tip8,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                  Text(context
                      .l10n()
                      .unlimit,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                ],
              ),
              const SizedBox(height: 16),
              Row( // c2c
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(context
                      .l10n()
                      .c2c_trade,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                  Text(context
                      .l10n()
                      .unlimit,
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400),
                ],
              ),
              // MSXStockWidget(stockAuthModel: stockAuthModel)
            ],
          ),
        ),
      ],
    );
  }
}

/// 股票
class MSXStockWidget extends StatelessWidget {
  const MSXStockWidget({
    super.key,
    this.stockAuthModel});

  final MSXStockAuthModel? stockAuthModel;


  @override
  Widget build(BuildContext context) {

    /// 是否地址认证（0:未认证 1:审核中 2:审核通过 3:审核不通过）
    int addressAuth = stockAuthModel?.addressAuth ?? 0;
    if (addressAuth == 2) {
      return _openedAccountWidget(context);
    }

    String stateText = context
        .l10n()
        .unlimit;
    Color stateTextColor = context
        .cvColors()
        .textFirst;
    String reasonText = "";
    String nextText = "";

    if (addressAuth == 0) { // 未开通
      stateText = context
          .l10n()
          .wallet_no_activated;
      stateTextColor = context
          .cvColors()
          .textWarning;
      reasonText = context
          .l10n()
          .auth_address_finish_tip_content;
      nextText = context
          .l10n()
          .wallet_fiat_deposit_verify;

    } else if (addressAuth == 1) { // 审核中
      stateText = context
          .l10n()
          .wallet_withdraw_status_review;
      stateTextColor = context
          .cvColors()
          .textWarning;
      reasonText = context
          .l10n()
          .submitted_addr_await_result;

    } else if (addressAuth == 3) { // 审核不通过
      stateText = context
          .l10n()
          .wallet_fiat_order_failed;
      stateTextColor = context
          .cvColors()
          .textError;

      String addressFailReason = stockAuthModel?.addressFailReason ?? "KYC_USER_ADDRESS_FAIL_01";
      if (addressFailReason == "KYC_USER_ADDRESS_FAIL_01") {
        reasonText = context
            .l10n()
            .KYC_USER_ADDRESS_FAIL_01;
      } else if (addressFailReason == "KYC_USER_ADDRESS_FAIL_02") {
        reasonText = context
            .l10n()
            .KYC_USER_ADDRESS_FAIL_02;
      } else if (addressFailReason == "KYC_USER_ADDRESS_FAIL_03") {
        reasonText = context
            .l10n()
            .KYC_USER_ADDRESS_FAIL_03;
      }

      nextText = context
          .l10n()
          .re_auth;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        Row( // 地址认证 - 股票交易
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context
                .l10n()
                .stock_trade_title,
                style: context
                    .cvColors()
                    .textFirst
                    .s12W400),
            Text(stateText,
                style: stateTextColor.s12W400),
          ],
        ),
        const SizedBox(height: 8),
        Container(
            // margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
                color: context.cvColors().bgOrange,
                borderRadius: BorderRadius.circular(6)),
            child:
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIdentityAddressCirclefilledInfo),
                  width: 16,
                  height: 16,
                ),
                Expanded(child:
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Text(reasonText,
                          style: stateTextColor.s12W400),
                      Visibility(
                        visible: nextText.isNotEmpty,
                        child: InkWell(
                          onTap: () {
                            if (nextText.isNotEmpty) {
                              if (addressAuth == 0 || addressAuth == 3) {
                                // 去认证/重新认证
                                pushToAddressVerification(context);
                              }
                            }
                          },
                          child:
                          Row(
                            spacing: 4,
                            children: [
                              Text(nextText,
                                  textAlign: TextAlign.start,
                                  style: context.cvColors().textFirst.s14W500),
                              SvgPicture.asset(
                                context.asset(
                                    MsximageAsset.assetSvgMsxStakingRightNext,
                                    noDark: true),
                                width: 14,
                                height: 14,
                                colorFilter: ColorFilter.mode(
                                    context
                                        .cvColors()
                                        .textFirst, BlendMode.srcATop),
                              )
                            ],
                          ),
                        ),
                      )
                    ],
                  )
                )
              ],
            )

        )
      ],
    );
  }

  Widget _openedAccountWidget(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        Row( // 地址认证 - 股票交易
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context
                .l10n()
                .stock_trade_title,
                style: context
                    .cvColors()
                    .textFirst
                    .s12W400),
            Text(context.l10n().unlimit,
                style: context
                    .cvColors()
                    .textFirst
                    .s12W400),
          ],
        )
      ],
    );
  }

}

