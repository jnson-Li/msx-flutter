import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_benefits_table.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_idensic_mobile_sdk_plugin/flutter_idensic_mobile_sdk_plugin.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_country_sheet.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_extension/msx_widget_ext.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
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

/// 证件号脱敏：长度 > 7 保留前 3 后 4，其余用 * 填充；空值返回 '-'
String maskKycCardId(String? raw) {
  final str = raw?.trim() ?? '';
  if (str.isEmpty) return '-';
  final length = str.length;
  if (length > 7) {
    return '${str.substring(0, 3)}${'*' * (length - 7)}${str.substring(length - 4)}';
  }
  if (length > 3) {
    return '${str.substring(0, 1)}${'*' * (length - 2)}${str.substring(length - 1)}';
  }
  return '*' * length;
}

/// 出生日期时间戳格式化为 YYYY-MM-DD（兼容秒/毫秒），空值或无效值返回 '-'
String formatKycBirthday(int? timestamp) {
  if (timestamp == null || timestamp <= 0) return '-';
  final ms = timestamp < 100000000000 ? timestamp * 1000 : timestamp;
  final date = DateTime.fromMillisecondsSinceEpoch(ms);
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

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
    final status = _userAuthInfo?.advanceAuthStatus;
    final isResultState = status == MSXUserAuthStatus.inReview ||
        status == MSXUserAuthStatus.approved ||
        status == MSXUserAuthStatus.unapprovedAndRetry ||
        status == MSXUserAuthStatus.unapprovedAndEnd;
    return Scaffold(
      appBar: MSXJCAppBar(
        title: isResultState
            ? ''
            : context.l10n().identity_verification_authentication,
      ),
      body: _bodyWidget(),
    );
  }

  Widget _bodyWidget() {
    switch (_userAuthInfo?.advanceAuthStatus) {
      case MSXUserAuthStatus.notSubmit:
        return MSXNotSubmitWidget(() => _onVerification());
      case MSXUserAuthStatus.inReview:
        return const MSXInReviewWidget();
      case MSXUserAuthStatus.approved:
        return MSXApprovedWidget(
          stockAuthModel: _stockAuthModel,
          userAuthInfo: _userAuthInfo,
        );
      case MSXUserAuthStatus.unapprovedAndRetry:
        return MSXUnApprovedWidget(
            _userAuthInfo?.advanceAuthStatus,
            _userAuthInfo?.failReason ?? '',
            () => _onVerification());
      case MSXUserAuthStatus.unapprovedAndEnd:
        return MSXUnApprovedWidget(
            _userAuthInfo?.advanceAuthStatus,
            _userAuthInfo?.failReason ?? '',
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

  // 去认证：弹出国家/地区选择弹窗，选定后发起对应国家认证流程
  Future<void> _onVerification() async {
    EasyLoading.show();
    MSXCountryInfoModel? countryInfo;
    try {
      countryInfo = await MSXCountryCacheManager()
          .getCountryInfo(behavior: MSXUserBehavior.kycAuth);
    } catch (err) {
      logger.e(err.toString());
    } finally {
      EasyLoading.dismiss();
    }
    if (!mounted) return;
    final countries = countryInfo?.countryList ?? [];
    if (countries.isEmpty) {
      XCMToast.warning(context.l10n().http_server_error_toast);
      return;
    }
    final selected = await showKycCountryPickerSheet(
      context,
      countries: countries,
      recommended: countryInfo?.ipCountry ?? countryInfo?.defaultCountry,
      selected: _userCountry,
    );
    if (selected == null || !mounted) return;
    _userCountry = selected;
    _onUserVerification();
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

  // Sumsub SDK 按钮主题色配置：遵循明暗反色规范（浅色模式黑底白字，深色模式白底黑字）
  Map<String, dynamic> _sumsubTheme() {
    return {
      'universal': {
        'colors': {
          'primaryButtonBackground': {
            'light': '#111214',
            'dark': '#FFFFFF',
          },
          'primaryButtonBackgroundDisabled': {
            'light': '#F2F4F6',
            'dark': '#6E7583',
          },
          'primaryButtonBackgroundHighlighted': {
            'light': '#111214',
            'dark': '#F7F8FA',
          },
          'primaryButtonContent': {
            'light': '#F2F4F6',
            'dark': '#0D0E0F',
          },
          'primaryButtonContentDisabled': {
            'light': '#BAC0CA',
            'dark': '#535963',
          },
          'primaryButtonContentHighlighted': {
            'light': '#F2F4F6',
            'dark': '#0D0E0F',
          },
          'secondaryButtonContent': {
            'light': '#0D0E0F',
            'dark': '#F2F4F6',
          },
          'secondaryButtonContentDisabled': {
            'light': '#BAC0CA',
            'dark': '#535963',
          },
          'secondaryButtonContentHighlighted': {
            'light': '#0D0E0F',
            'dark': '#F2F4F6',
          },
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
                        Text(
                            context
                                .l10n()
                                .identity_verification_provide_tip,
                            style: context
                                .cvColors()
                                .textFirst
                                .s18W600),
                        const SizedBox(height: 12),
                        // 标题下划线：1px 分割线（light #EBEDF1 / dark #2B2E33）
                        Container(
                          height: 1,
                          color: context.cvColors().borderSubtle,
                        ),
                        const SizedBox(height: 16),
                        // 所需资料条目：以绿色圆点替代旧图标
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: context.cvColors().textSuccess,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                  context
                                      .l10n()
                                      .identity_verification_provide_tip_documents,
                                  style: context
                                      .cvColors()
                                      .textFirst
                                      .s14W400),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: context.cvColors().textSuccess,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                  context
                                      .l10n()
                                      .identity_verification_provide_tip_face,
                                  style: context
                                      .cvColors()
                                      .textFirst
                                      .s14W400),
                            ),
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
                    child: const MSXKycBenefitsTable(),
                  ),
                ],
              ).wrapScrollView(),
            ),
            const SizedBox(height: 16),
            // 去认证主按钮：采用全圆角胶囊样式与明暗反色配色（浅色黑底白字、深色白底黑字）
            MSXCommonButton(
              onTap: onTap,
              height: 40,
              context
                  .l10n()
                  .identity_verification_go_authentication,
              borderRadius: 999,
              enableBackgroundColor: context
                  .cvColors()
                  .bgInversePrimary,
              textSize: 16,
              enableTextColor: context
                  .cvColors()
                  .textInverseMain,
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n().kyc_review_time_within_two_days,
              textAlign: TextAlign.center,
              style: context.cvColors().textFirst.s14W400,
            ),
          ],
        ),
      ),
    );
  }
}

/// 审核中/认证失败状态环形矢量图标（自适应明暗色外光环）
class _KycStatusBadgeIcon extends StatelessWidget {
  const _KycStatusBadgeIcon.inReview() : _isFailed = false;

  const _KycStatusBadgeIcon.failed() : _isFailed = true;

  final bool _isFailed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark ||
        context.cvColors().bgFirst == MSXJCBaseColor.gray16;
    final outerColor = _isFailed
        ? (isDark ? MSXJCBaseColor.red7 : MSXJCBaseColor.red2)
        : (isDark
            ? MSXJCBaseColor.primary7
            : MSXJCBaseColor.primary6.withValues(alpha: 0.18));
    final innerColor =
        _isFailed ? MSXJCBaseColor.red4 : MSXJCBaseColor.primary6;

    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: outerColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: innerColor,
          shape: BoxShape.circle,
        ),
        child: CustomPaint(
          painter: _isFailed
              ? const _KycCrossPainter()
              : const _KycClockHandsPainter(),
        ),
      ),
    );
  }
}

class _KycClockHandsPainter extends CustomPainter {
  const _KycClockHandsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final path = Path()
      ..moveTo(cx, cy - 11)
      ..lineTo(cx, cy)
      ..lineTo(cx + 8, cy + 5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _KycCrossPainter extends CustomPainter {
  const _KycCrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final cy = size.height / 2;
    const offset = 8.5;
    canvas.drawLine(
        Offset(cx - offset, cy - offset), Offset(cx + offset, cy + offset), paint);
    canvas.drawLine(
        Offset(cx + offset, cy - offset), Offset(cx - offset, cy + offset), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 审核中控件
class MSXInReviewWidget extends StatelessWidget {
  const MSXInReviewWidget({super.key});

  @override
  Widget build(BuildContext context) {
    const daysText = '1-2';
    final descTemplate = context.l10n().kyc_status_in_review_desc(daysText);
    final colors = context.cvColors();
    final parts = descTemplate.split(daysText);
    final spans = <TextSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.add(TextSpan(text: parts[i], style: colors.textSecond.s14W400));
      }
      if (i < parts.length - 1) {
        spans.add(TextSpan(text: daysText, style: colors.textFirst.s14W500));
      }
    }

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 120, left: 24, right: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _KycStatusBadgeIcon.inReview(),
            const SizedBox(height: 16),
            Text(
              context.l10n().kyc_status_in_review,
              style: colors.textFirst.s20W600,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(children: spans),
            ),
          ],
        ),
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
    final colors = context.cvColors();
    final trimmedReason = errReason.trim();
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 120, left: 24, right: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _KycStatusBadgeIcon.failed(),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n().kyc_status_failed,
                    style: colors.textFirst.s20W600,
                    textAlign: TextAlign.center,
                  ),
                  if (trimmedReason.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      context.l10n().kyc_status_failed_reason(trimmedReason),
                      style: colors.textSecond.s14W400,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Spacer(),
          Visibility(
            visible: userAuthStatus == MSXUserAuthStatus.unapprovedAndRetry,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MSXCommonButton(
                    onTap: onTap,
                    height: 44,
                    context.l10n().identity_verification_recertification,
                    borderRadius: 999,
                    enableBackgroundColor: colors.bgInversePrimary,
                    textSize: 16,
                    enableTextColor: colors.textInverseMain,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.l10n().kyc_review_time_within_two_days,
                    textAlign: TextAlign.center,
                    style: colors.textFirst.s14W400,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 审核成功
class MSXApprovedWidget extends StatefulWidget {
  const MSXApprovedWidget({
    super.key,
    this.stockAuthModel,
    this.userAuthInfo,
    this.userInfo,
  });

  final MSXStockAuthModel? stockAuthModel;
  final MSXUserAuthInfoVo? userAuthInfo;
  final MSXUserInfoModel? userInfo;

  @override
  State<MSXApprovedWidget> createState() => _MSXApprovedWidgetState();
}

class _MSXApprovedWidgetState extends State<MSXApprovedWidget> {
  bool _showFullCardId = false;

  String _resolveDisplayName(MSXUserInfoModel? info) {
    final nick = info?.nickName?.trim() ?? '';
    if (nick.isNotEmpty) return nick;
    return info?.email?.trim() ?? '';
  }

  String _resolveUid(MSXUserInfoModel? info) {
    final uid = info?.getUID();
    if (uid != null && uid.isNotEmpty && uid != 'null') return uid;
    final str = info?.userIdStr?.trim() ?? '';
    return str;
  }

  Widget _buildAvatar(BuildContext context, MSXUserInfoModel? info) {
    final headImgUrl = info?.headImgUrl;
    if (headImgUrl != null && headImgUrl.isNotEmpty) {
      return MSXUserHeadWidget(imageUrl: headImgUrl, size: 56);
    }
    return SizedBox(
      width: 56,
      height: 56,
      child: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxUserHeadDefault),
      ),
    );
  }

  Widget _buildUserHeader(BuildContext context) {
    final colors = context.cvColors();
    final info = widget.userInfo ?? MSXUserInfoManager().getUserInfo();
    final displayName = _resolveDisplayName(info);
    final uid = _resolveUid(info);
    final greeting = displayName.isNotEmpty
        ? '${context.l10n().user_center_hi}, $displayName'
        : context.l10n().user_center_hi;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildAvatar(context, info),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: colors.textFirst.s18W600,
              ),
              const SizedBox(height: 4),
              InkWell(
                key: const Key('kyc_approved_copy_uid'),
                onTap: uid.isEmpty
                    ? null
                    : () {
                        Clipboard.setData(ClipboardData(text: uid));
                        XCMToast.success(context.l10n().copy_success);
                      },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'UID: ${uid.isEmpty ? '-' : uid}',
                      style: colors.textSecond.s14W400,
                    ),
                    if (uid.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      SvgPicture.asset(
                        context.assetNoDark(
                            MsximageAsset.assetSvgMsxUserCopyIcon),
                        width: 14,
                        height: 14,
                        colorFilter: ColorFilter.mode(
                          colors.textSecond,
                          BlendMode.srcATop,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              IntrinsicWidth(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.greenA10,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        context.assetNoDark(MsximageAsset
                            .assetSvgMsxIdentityAuthenticationBadgeVerified),
                        width: 14,
                        height: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.l10n().center_certified,
                        style: colors.textSuccess.s12W500,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context,
      {required String title, required List<Widget> children}) {
    final colors = context.cvColors();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: colors.borderSubtle, width: 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: colors.textFirst.s18W600),
          const SizedBox(height: 12),
          Container(height: 1, color: colors.borderSubtle),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required String label,
    required String value,
    Widget? trailing,
  }) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            flex: 2,
            child: Text(label, style: colors.textFirst.s14W400),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: colors.textFirst.s14W400,
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final authInfo = widget.userAuthInfo;
    final realName = (authInfo?.realName?.trim().isNotEmpty ?? false)
        ? authInfo!.realName!.trim()
        : '-';
    final countryName = (authInfo?.countryName?.trim().isNotEmpty ?? false)
        ? authInfo!.countryName!.trim()
        : '-';
    final rawCardId = authInfo?.cardId?.trim() ?? '';
    final displayCardId = rawCardId.isEmpty
        ? '-'
        : (_showFullCardId ? rawCardId : maskKycCardId(rawCardId));
    final birthdayText = formatKycBirthday(authInfo?.birthday);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildUserHeader(context),
            const SizedBox(height: 20),
            _buildCard(
              context,
              title: l10n.kyc_benefits_after_auth,
              children: [
                // 保持当前 6 项权益类别，右侧展示绿色打勾状态图标
                for (final label in msxKycBenefitLabels(context))
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(label, style: colors.textFirst.s14W400),
                        ),
                        const SizedBox(width: 16),
                        SvgPicture.asset(
                          'assets/images/icon/kyc_benefit_allowed.svg',
                          width: 18,
                          height: 18,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _buildCard(
              context,
              title: l10n.identity_verification_person_info,
              children: [
                _buildInfoRow(
                  context,
                  label: l10n.identity_verification_name,
                  value: realName,
                ),
                _buildInfoRow(
                  context,
                  label: l10n.kyc_country_label,
                  value: countryName,
                ),
                _buildInfoRow(
                  context,
                  label: l10n.primary_card_number,
                  value: displayCardId,
                  trailing: rawCardId.isEmpty
                      ? null
                      : GestureDetector(
                          key: const Key('kyc_card_id_eye_toggle'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setState(() {
                              _showFullCardId = !_showFullCardId;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: SvgPicture.asset(
                              context.asset(
                                _showFullCardId
                                    ? MsximageAsset.assetSvgMsxSecurityEyeOpen
                                    : MsximageAsset.assetSvgMsxSecurityEyeClose,
                                noDark: true,
                              ),
                              width: 18,
                              height: 18,
                              colorFilter: ColorFilter.mode(
                                colors.textFirst,
                                BlendMode.srcATop,
                              ),
                            ),
                          ),
                        ),
                ),
                _buildInfoRow(
                  context,
                  label: l10n.msx_card_apply_birthday,
                  value: birthdayText,
                ),
              ],
            ),
          ],
        ),
      ),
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

