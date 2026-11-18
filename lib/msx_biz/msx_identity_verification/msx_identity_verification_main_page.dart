import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_idensic_mobile_sdk_plugin/flutter_idensic_mobile_sdk_plugin.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_dash_line.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet2.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';

class MSXIdentityVerificationMainPage extends StatefulWidget {
  const MSXIdentityVerificationMainPage({super.key, this.country, this.authType});

  final MSXCountry? country;

  final MSXIdentityVerificationAuthType? authType;

  @override
  State<MSXIdentityVerificationMainPage> createState() => MSX_IdentityVerificationMainPageState();
}

class MSX_IdentityVerificationMainPageState extends State<MSXIdentityVerificationMainPage>
    with LifecycleAware, LifecycleMixin {
  final _repository = MSXIdentityVerificationRepository();

  /// 限额配置
  List<MSXKycWithdrawLimitConfigModel>? _limitConfigs;

  /// 认证方式
  MSXIdentityVerificationAuthType? _authType;

  /// 用户选择的国家
  MSXCountry? _userCountry;

  /// 个人认证信息
  MSXUserAuthInfoVo? _userAuthInfo;

  /// 企业认证信息
  MSXEnterpriseApplyResult? _enterpriseApplyResult;

  ///用户信息
  MSXUserInfoModel? _userInfoModel;

  /// 认证等级
  MSXAuthLevel get _authLevel {
    final enterPriseStatus = _enterpriseApplyResult?.status;
    if (enterPriseStatus == MSXEnterpriseApplyStatus.approved) {
      return MSXAuthLevel.enterpriseAuth;
    }
    final userAuthStatus = _userAuthInfo?.advanceAuthStatus;
    if (userAuthStatus == MSXUserAuthStatus.approved) {
      return MSXAuthLevel.advanceAuth;
    }
    return MSXAuthLevel.notVerify;
  }

  @override
  void initState() {
    super.initState();
    getUserInfo();
    _authType = widget.authType ?? MSXIdentityVerificationAuthType.personal;
    _userCountry = widget.country;
    MSXEventsTrackUtil.track(MSXKYCEvent.kycPageView.name);
  }

  //获取用户的头像，昵称，以及修改头像剩余次数
  void getUserInfo() {
    MSXUserInfoManager().getUserInfoFromApi().then((value) {
      setState(() {
        _userInfoModel = value;
      });
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _getLimitConfig();
        if (_authType == MSXIdentityVerificationAuthType.personal && _userCountry == null) {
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
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().identity),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _headerWidget(context),
            _countryWidget(context),
            _statusWidget(context),
            _enterpriseTipWidget(context),
          ],
        ),
      ),
    );
  }

  /// 头部 widget
  Widget _headerWidget(BuildContext context) {
    final status = _userAuthInfo?.advanceAuthStatus;
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10, right: 20, left: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _authType == MSXIdentityVerificationAuthType.enterprise
                    ? context.l10n().user_center_enterprise_verify
                    : _userInfoModel?.nickName ?? '',
                style: context.h10().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: MSXFontWeightXT.medium,
                    ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _onInformation,
                child: Container(
                  height: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: status == MSXUserAuthStatus.approved
                        ? context.cvColors().greenA10
                        : context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Builder(builder: (BuildContext context) {
                    switch (_authType) {
                      case MSXIdentityVerificationAuthType.personal:
                        return Row(
                          children: [
                            Text(
                              status == MSXUserAuthStatus.approved
                                  ? _userAuthInfo?.realName ?? '--'
                                  : context.l10n().user_center_no_verify,
                              style: context.h6().copyWith(
                                    color: status == MSXUserAuthStatus.approved
                                        ? context.cvColors().green
                                        : context.cvColors().textSecond,
                                    fontWeight: MSXFontWeightXT.medium,
                                  ),
                            ),
                          ],
                        );
                      case MSXIdentityVerificationAuthType.enterprise:
                        final status = _enterpriseApplyResult?.status;
                        return Text(
                          status == MSXEnterpriseApplyStatus.approved
                              ? _enterpriseApplyResult?.enterpriseName ?? '--'
                              : context.l10n().user_center_no_verify,
                          style: context.h3().copyWith(
                                color: status == MSXEnterpriseApplyStatus.approved
                                    ? context.cvColors().textFirst
                                    : context.cvColors().red,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        );
                      case null:
                        return Text(
                          context.l10n().user_center_no_verify,
                          style: context.h3().copyWith(
                                color: context.cvColors().red,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                        );
                    }
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: _onLimit,
                child: Text(
                  context.l10n().current_amount_limit,
                  style: context.h4().copyWith(color: context.cvColors().textSecond),
                ),
              ),
              const SizedBox(width: 8),
              SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                width: 8,
                height: 8,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textIconCommonQuaternary, BlendMode.srcATop),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 国家 widget
  Widget _countryWidget(BuildContext context) {
    if (_authType == MSXIdentityVerificationAuthType.enterprise) {
      return const SizedBox();
    }
    final status = _userAuthInfo?.advanceAuthStatus;
    return InkWell(
      onTap: _onCountry,
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(width: double.infinity, height: 0.5, color: context.cvColors().divideFirstLine),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    // 认证国家国旗：优先加载内置本地国旗，并提供降级占位支持
                    MSXCountryFlagWidget.fromCountry(
                      _userCountry,
                      width: 24,
                      height: 24,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _userCountry?.name ?? '',
                      style: context.h3(),
                    ),
                  ],
                ),
                Visibility(
                  visible: status != MSXUserAuthStatus.inReview && status != MSXUserAuthStatus.approved,
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                    width: 8,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textIconCommonQuaternary, BlendMode.srcATop),
                  ),
                ),
              ],
            ),
          ),
          Container(width: double.infinity, height: 0.5, color: context.cvColors().divideFirstLine),
        ],
      ),
    );
  }

  /// 状态 widget
  Widget _statusWidget(BuildContext context) {
    final targetLevel = _authType == MSXIdentityVerificationAuthType.enterprise
        ? MSXAuthLevel.enterpriseAuth
        : MSXAuthLevel.advanceAuth;
    final limit = _limitConfigs?.firstWhereOrNull(
        (element) => element.authLevel != null && element.authLevel == targetLevel);
    final currencyWithdrawLimit = limit?.currencyWithdrawalLimit;
    final fiatWithdrawLimit = limit?.fiatWithdrawalLimit;
    final authLevel = _authLevel;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _authType == MSXIdentityVerificationAuthType.enterprise
                            ? context.l10n().user_center_enterprise_verify
                            : context.l10n().copytrade_real_name,
                        style: context.h7(),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _authType == MSXIdentityVerificationAuthType.enterprise
                            ? context.l10n().increase_enterprise_authority
                            : '${context.l10n().add_fiat_trading}\n${context.l10n().add_merchant_permission}',
                        style: context.font14(),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: _onVerification,
                  child: Builder(
                    builder: (BuildContext context) {
                      // 认证操作按钮：默认去认证状态采用明暗反色样式（浅色黑底白字、深色白底黑字）
                      var title = context.l10n().copytrade_to_auth;
                      var textColor = context.cvColors().textInverseMain;
                      var backgroundColor = context.cvColors().bgInversePrimary;
                      switch (_authType) {
                        case MSXIdentityVerificationAuthType.personal:
                          switch (_userAuthInfo?.advanceAuthStatus) {
                            case MSXUserAuthStatus.notSubmit:
                              break;
                            case MSXUserAuthStatus.inReview:
                              title = context.l10n().copytrade_auditing;
                              textColor = context.cvColors().textFirst;
                              backgroundColor = context.cvColors().bgButtonGray;
                              break;
                            case MSXUserAuthStatus.approved:
                              title = context.l10n().center_certified;
                              textColor = context.cvColors().green;
                              backgroundColor = context.cvColors().greenA10;
                              break;
                            case MSXUserAuthStatus.unapprovedAndRetry:
                              title = context.l10n().partner_jc_apply_auding_failure;
                              textColor = context.cvColors().red;
                              backgroundColor = context.cvColors().redA10;
                              break;
                            case MSXUserAuthStatus.unapprovedAndEnd:
                              title = context.l10n().partner_jc_apply_auding_failure;
                              textColor = context.cvColors().textFirst;
                              backgroundColor = context.cvColors().bgButtonGray;
                              break;
                            case null:
                              break;
                          }
                          break;
                        case MSXIdentityVerificationAuthType.enterprise:
                          switch (_enterpriseApplyResult?.status) {
                            case MSXEnterpriseApplyStatus.notVerified:
                              break;
                            case MSXEnterpriseApplyStatus.pendingReview:
                              title = context.l10n().copytrade_auditing;
                              textColor = context.cvColors().textFirst;
                              backgroundColor = context.cvColors().bgButtonGray;
                              break;
                            case MSXEnterpriseApplyStatus.approved:
                              title = context.l10n().center_certified;
                              textColor = context.cvColors().green;
                              backgroundColor = context.cvColors().greenA10;
                              break;
                            case MSXEnterpriseApplyStatus.unapproved:
                              title = context.l10n().partner_jc_apply_auding_failure;
                              textColor = context.cvColors().red;
                              backgroundColor = context.cvColors().redA10;
                              break;
                            case null:
                              break;
                          }
                          break;
                        case null:
                          break;
                      }

                      return Container(
                        height: 30,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        decoration: BoxDecoration(
                          color: backgroundColor,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          title,
                          style: context
                              .font14()
                              .copyWith(color: textColor, fontWeight: MSXFontWeightXT.medium),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            _failureReasonWidget(context),
            const SizedBox(height: 15),
            MSXDashLine(
              dashLength: 9,
              dashSpacing: 7,
              color: context.cvColors().bgStrokePrimaryLine,
            ),
            const SizedBox(height: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Visibility(
                    //   visible: authLevel != MSXAuthLevel.notVerify,
                    //   child: Padding(
                    //     padding: const EdgeInsets.only(right: 8),
                    //     child: Image.asset(
                    //       context.asset(
                    //           MsximageAsset.assetPngMsxIdentitySuccessIco,
                    //           noDark: true),
                    //       width: 16,
                    //       height: 16,
                    //     ),
                    //   ),
                    // ),
                    Text(
                      context.l10n().fiat,
                      style: context.font16().copyWith(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _titleValueWidget(
                  context,
                  title: context.l10n().wallet_recharge,
                  value: context.l10n().unlimited,
                ),
                const SizedBox(height: 8),
                _titleValueWidget(
                  context,
                  title: context.l10n().wallet_withdrawal,
                  value: fiatWithdrawLimit != null
                      ? '${fiatWithdrawLimit.toPreciseAbbreviationString(context, scale: 2)} USD/${context.l10n().day}'
                      : context.l10n().unlimited,
                ),
              ],
            ),
            const SizedBox(height: 15),
            MSXDashLine(
              dashLength: 9,
              dashSpacing: 7,
              color: context.cvColors().bgStrokePrimaryLine,
            ),
            const SizedBox(height: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Visibility(
                    //   visible: authLevel != MSXAuthLevel.notVerify,
                    //   child: Padding(
                    //     padding: const EdgeInsets.only(right: 8),
                    //     child: Image.asset(
                    //       context.asset(
                    //           MsximageAsset.assetPngMsxIdentitySuccessIco,
                    //           noDark: true),
                    //       width: 16,
                    //       height: 16,
                    //     ),
                    //   ),
                    // ),
                    Text(
                      context.l10n().encryption_currency,
                      style: context.font15().copyWith(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _titleValueWidget(context,
                    title: context.l10n().wallet_recharge, value: context.l10n().unlimited),
                const SizedBox(height: 8),
                _titleValueWidget(context,
                    title: context.l10n().wallet_withdrawal,
                    value: currencyWithdrawLimit != null
                        ? '${currencyWithdrawLimit.toPreciseAbbreviationString(context, scale: 2)} USDT/${context.l10n().day}'
                        : context.l10n().unlimited),
              ],
            ),
            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }

  /// 拒绝原因 widget
  Widget _failureReasonWidget(BuildContext context) {
    bool needShow = false;
    String? failReason;
    bool canRetry = false;
    switch (_authType) {
      case MSXIdentityVerificationAuthType.personal:
        final status = _userAuthInfo?.advanceAuthStatus;
        if (status == MSXUserAuthStatus.unapprovedAndRetry ||
            status == MSXUserAuthStatus.unapprovedAndEnd) {
          needShow = true;
          failReason = _userAuthInfo?.failReason;
          canRetry = status == MSXUserAuthStatus.unapprovedAndRetry;
        }
        break;
      case MSXIdentityVerificationAuthType.enterprise:
        final status = _enterpriseApplyResult?.status;
        if (status == MSXEnterpriseApplyStatus.unapproved) {
          needShow = true;
          failReason = _enterpriseApplyResult?.reason;
        }
        break;
      case null:
        break;
    }

    if (needShow) {
      var textSpans = [
        TextSpan(
          text: _authType == MSXIdentityVerificationAuthType.enterprise
              ? '${context.l10n().failure_audit}: '
              : '${context.l10n().cause_failure}: ',
          style: context.h4().copyWith(color: context.cvColors().textFirst),
        ),
        TextSpan(
          text: failReason,
          style: context.h4().copyWith(color: context.cvColors().textFirst),
        )
      ];
      if (canRetry) {
        textSpans.add(TextSpan(
          text: ' ${context.l10n().re_auth}',
          style: context.h4().copyWith(
                color: context.cvColors().main,
                fontWeight: MSXFontWeightXT.medium,
              ),
          recognizer: TapGestureRecognizer()..onTap = _onVerification,
        ));
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.cvColors().inputBackground,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text.rich(TextSpan(
              children: textSpans,
            )),
          )
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  /// 企业认证 tip widget
  Widget _enterpriseTipWidget(BuildContext context) {
    switch (_authType) {
      case MSXIdentityVerificationAuthType.enterprise:
        switch (_enterpriseApplyResult?.status) {
          case MSXEnterpriseApplyStatus.pendingReview:
          case MSXEnterpriseApplyStatus.approved:
            return const SizedBox();
          case MSXEnterpriseApplyStatus.notVerified:
          case MSXEnterpriseApplyStatus.unapproved:
          case null:
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                context.l10n().go_web_re_approve,
                style: context.font13().copyWith(color: context.cvColors().textFirst),
              ),
            );
        }
      case MSXIdentityVerificationAuthType.personal:
      case null:
        return const SizedBox();
    }
  }

  Widget _titleValueWidget(BuildContext context,
      {required String title, required String value, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: context.font14().copyWith(color: context.cvColors().textSecond),
        ),
        Text(
          value,
          style: context.font14().copyWith(
              color: valueColor ?? context.cvColors().textSecond, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  /// 获取限额配置
  void _getLimitConfig() {
    _repository.kycLimit().then((value) {
      setState(() {
        _limitConfigs = value;
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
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
    switch (_authType) {
      case MSXIdentityVerificationAuthType.personal:
        // 个人认证信息
        _repository.getRealAuthInfo().then((value) {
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
                MSXCountryCacheManager().getCountryInfo(behavior: MSXUserBehavior.kycAuth).then((value) {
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
          logger.e(error.toString());
        });
        break;
      case MSXIdentityVerificationAuthType.enterprise:
        // 企业认证信息
        _repository.enterpriseApplyResult().then((value) {
          setState(() {
            _enterpriseApplyResult = value;
          });
        }).onError((error, stackTrace) {
          logger.e(error.toString());
        });
        break;
      case null:
        break;
    }
  }

  /// 用户认证信息
  void _onInformation() {
    if (_userAuthInfo?.advanceAuthStatus == MSXUserAuthStatus.approved) {
      //adjust 提交kyc通过
      MSXAdjustManager().setAdjustEvent(MSXAdjustCode().kycSubmission, MSXAdEventType.Other);
      showJCModalBottomSheet2(
        context,
        title: context.l10n().tfa_auth_info,
        contentWidget: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n().tfa_auth_yourinfo,
                style: context.h3().copyWith(color: context.cvColors().textDisable)),
            const SizedBox(height: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titleValueWidget(
                  context,
                  title: context.l10n().country_area,
                  value: _userCountry?.name ?? '--',
                ),
                const SizedBox(height: 8),
                _titleValueWidget(
                  context,
                  title: context.l10n().tfa_card,
                  value: _userAuthInfo?.cardType?.title(context) ?? '--',
                ),
                const SizedBox(height: 8),
                _titleValueWidget(
                  context,
                  title: context.l10n().tfa_card_no,
                  value: _userAuthInfo?.cardId ?? '--',
                ),
                const SizedBox(height: 8),
                _titleValueWidget(
                  context,
                  title: context.l10n().wallet_fiat_name,
                  value: _userAuthInfo?.realName ?? '--',
                ),
              ],
            ),
          ],
        ),
      );
    }
  }

  /// 查看限额
  void _onLimit() {
    final limitConfigs = _limitConfigs;
    if (limitConfigs == null) return;
    final limit = limitConfigs.firstWhereOrNull(
        (element) => element.authLevel != null && element.authLevel == _authLevel);
    if (limit == null) return;

    final currencyWithdrawLimit = limit.currencyWithdrawalLimit;
    final fiatWithdrawLimit = limit.fiatWithdrawalLimit;
    final authLevel = _authLevel;
    showJCModalBottomSheet2(
      context,
      title: context.l10n().tfa_limit,
      contentWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n().tfa_limit_tips,
              style: context.h3().copyWith(color: context.cvColors().textDisable)),
          const SizedBox(height: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n().fiat_trade,
                style: context.h3().copyWith(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              _titleValueWidget(
                context,
                title: context.l10n().wallet_recharge,
                value: authLevel == MSXAuthLevel.notVerify
                    ? context.l10n().ban_trading
                    : context.l10n().unlimited,
                valueColor: authLevel == MSXAuthLevel.notVerify ? context.cvColors().red : null,
              ),
              const SizedBox(height: 8),
              _titleValueWidget(
                context,
                title: context.l10n().wallet_withdrawal,
                value: authLevel == MSXAuthLevel.notVerify
                    ? context.l10n().ban_trading
                    : fiatWithdrawLimit != null
                        ? '${fiatWithdrawLimit.toPreciseAbbreviationString(context, scale: 2)} USD/${context.l10n().day}'
                        : context.l10n().unlimited,
                valueColor: authLevel == MSXAuthLevel.notVerify ? context.cvColors().red : null,
              ),
            ],
          ),
          const SizedBox(height: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n().tfa_encryp_trade,
                style: context.h3().copyWith(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              _titleValueWidget(context,
                  title: context.l10n().wallet_recharge, value: context.l10n().unlimited),
              const SizedBox(height: 8),
              _titleValueWidget(context,
                  title: context.l10n().wallet_withdrawal,
                  value: currencyWithdrawLimit != null
                      ? '${currencyWithdrawLimit.toPreciseAbbreviationString(context, scale: 2)} USDT/${context.l10n().day}'
                      : context.l10n().unlimited),
            ],
          ),
        ],
      ),
    );
  }

  /// 切换国家
  void _onCountry() {
    if (_authType != MSXIdentityVerificationAuthType.personal) return;
    switch (_userAuthInfo?.advanceAuthStatus) {
      case MSXUserAuthStatus.inReview:
      case MSXUserAuthStatus.approved:
        break;
      case MSXUserAuthStatus.notSubmit:
      case MSXUserAuthStatus.unapprovedAndRetry:
      case MSXUserAuthStatus.unapprovedAndEnd:
      case null:
        pushToCountryCodePage(context, behavior: MSXUserBehavior.kycAuth, isOnlyLocation: true)
            .then((value) {
          if (value == null) return;
          setState(() {
            _userCountry = value;
          });
          MSXEventsTrackUtil.track(MSXKYCEvent.kycNationality.name, properties: {
            'nationality': value.id,
          });
        });
        break;
    }
  }

  // 去认证
  void _onVerification() {
    switch (_authType) {
      case MSXIdentityVerificationAuthType.personal:
        switch (_userAuthInfo?.advanceAuthStatus) {
          case MSXUserAuthStatus.notSubmit:
          case MSXUserAuthStatus.unapprovedAndRetry:
          case null:
            _onUserVerification();
            break;
          case MSXUserAuthStatus.unapprovedAndEnd:
            // 不允许再认证
            break;
          case MSXUserAuthStatus.inReview:
            XCMToast.warning(context.l10n().under_review);
            break;
          case MSXUserAuthStatus.approved:
            break;
        }
        break;
      case MSXIdentityVerificationAuthType.enterprise:
        break;
      case null:
        break;
    }
    MSXEventsTrackUtil.track(MSXKYCEvent.kycStartClick.name, properties: {
      'kyc_type': _authType.toString(),
      'kyc_level': _authLevel.toString(),
      'page_name': 'account_info',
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
    if (Platform.isIOS && MSXAppInfoManager().appInfo?.appChannel == "apple-enterprise") {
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
      _repository.authAccess(countryId: countryId, type: type.value).then((value) {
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
        final result =
            await _repository.authAccess(countryId: countryId, type: MSXKycType.sumsub.value);
        return result?.token;
      } catch (e) {
        return null;
      }
    }

    onStatusChanged(SNSMobileSDKStatus newStatus, SNSMobileSDKStatus prevStatus) {
      logger.d("The SDK status was changed: $prevStatus -> $newStatus");
    }

    final locale = Locale(mapToSumsubLang(MSXAppInfoManager().appInfo?.lang ?? 'en'));

    final snsMobileSDK = SNSMobileSDK.init(accessToken, onTokenExpiration)
        .withHandlers(
            // optional handlers
            onStatusChanged: onStatusChanged)
        .withApplicantConf({'country': countryNameAlph3})
        .withDebug((kDebugMode || kProfileMode)) // set debug mode if required
        .withLocale(locale) // optional, for cases when you need to override the system locale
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
