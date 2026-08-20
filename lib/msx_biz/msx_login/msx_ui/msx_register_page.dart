import 'dart:async';
import 'dart:io';

import 'package:adjust_sdk/adjust.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_dialog/msx_register_back_dialog.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_common/msx_cache/msx_local_data_store_strategy.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_enum/msx_security_authentication_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_third_party_login_buttons.dart';

///注册页面
class MSXRegisterPage extends StatefulWidget {
  const MSXRegisterPage({super.key});

  @override
  State<MSXRegisterPage> createState() => MSX_RegisterPageState();
}

class MSX_RegisterPageState extends State<MSXRegisterPage>
    with SingleTickerProviderStateMixin {
  MSXCountry? _country;

  bool _touchMain = true;
  bool _allowPop = false;
  bool _edgeGestureActive = false;
  bool _isPopping = false;

  late TabController _tabController;
  final List<String> _tabs = [];
  int _tabIndex = 0;

  String? _loginUserText; //输入的用户名
  String? _loginPwdText; //输入的密码
  String? _inviteText; //输入的邀请码

  bool _loginUserCorrect = false; //输入的邮箱或手机是否正确
  bool _errorUserShowing = false; // 用户名error是否正在显示中

  late MSXSecurityCenterInputController _securityCenterInputUserController;
  late MSXSecurityCenterInputController _securityCenterInputPwdController;
  late MSXSecurityCenterInputController _securityCenterInputInviteController;

  bool _inviteShow = false; //邀请码布局是否显示

  final _loginRepository = MSXLoginRepository();

  List<String>? _regDisallowedList;

  final FocusNode _userFocusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    _tabs.clear();
    _tabs.add(context.l10n().login_tab_phone);
    _tabs.add(context.l10n().wallet_withdraw_email);

    final page = Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: '  ',
        onWillPop: () {
          _confirmAndPop();
          return false;
        },
      ),
      body: Container(color: context.cvColors().bgFirst, child: _getBody()),
    );

    return PopScope(
      canPop: _allowPop,
      onPopInvoked: (didPop) {
        if (didPop) {
          return;
        }
        if (_isPopping) {
          return;
        }
        _confirmAndPop();
      },
      child: Platform.isIOS
          ? Stack(
              children: [
                page,
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 50,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanStart: (_) {
                      _edgeGestureActive = true;
                    },
                    onPanUpdate: (details) {
                      if (_edgeGestureActive && details.delta.dx > 6) {
                        _edgeGestureActive = false;
                        _confirmAndPop();
                      }
                    },
                    onPanEnd: (_) {
                      _edgeGestureActive = false;
                    },
                    onPanCancel: () {
                      _edgeGestureActive = false;
                    },
                  ),
                ),
              ],
            )
          : page,
    );
  }

  @override
  void dispose() {
    _securityCenterInputUserController.dispose();
    _securityCenterInputPwdController.dispose();
    _securityCenterInputInviteController.dispose();
    _tabController.dispose();
    MSXGt4Utils().close();
    super.dispose();
  }

  void doBeforeRegister() {
    MSXEventsTrackUtil.track(MSXLoginRegisterEvent.registerSubmit.name, properties: {
      'register_type': _tabIndex == 0 ? 'mobile' : 'email',
      'invite_code': _inviteText,
    });
    MSXLoading.show();
    _loginRepository
        .checkCountryIpIsIntercept(userName: _loginUserText)
        .then((value) {
      if (value?.isIntercept == true) {
        showBasicDialog(
            context: context,
            customContent: Align(
              alignment: Alignment.center,
              child: Column(
                children: [
                  Image.asset(
                    MsximageAsset.assetWebpMsxLoginLocationIcon,
                    width: 56,
                    height: 112,
                  ),
                  Text(context.l10n().tfa_no_support_address,
                      style: context.font14())
                ],
              ),
            ),
            positiveText: context.l10n().tfa_have_know);
      } else {
        if (_inviteText.isNotNullOrEmpty) {
          //邀请码不为空，验证邀请码
          _checkRecommendCode(code: _inviteText!);
        } else {
          _registerNext();
          //adjust 点击注册
          MSXAdjustManager().setAdjustEvent(
              MSXAdjustCode().registrationInitiated, MSXAdEventType.Other);
        }
      }
      MSXLoading.dismiss();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  void getCountryInfo() {
    MSXCountryCacheManager()
        .getCountryInfo(behavior: MSXUserBehavior.reg)
        .then((value) {
      if (mounted) {
        setState(() {
          _country = value?.ipCountry ?? value?.defaultCountry;
        });
      }
    });
  }

  Decoration getDecoration() {
    return BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          BoxShadow(
            color: context.cvColors().blackWhiteA8,
            blurRadius: 2, //阴影模糊程度
            spreadRadius: 2, //阴影扩散程度
          )
        ]);
  }

  void _confirmAndPop() {
    showRegisterBackDialog(
      context: context,
      onTapChanged: (value) {
        if (!mounted) return;
        setState(() {
          _allowPop = true;
          _isPopping = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Navigator.maybePop(context);
        });
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _securityCenterInputUserController = MSXSecurityCenterInputController();
    _securityCenterInputPwdController = MSXSecurityCenterInputController();
    _securityCenterInputInviteController = MSXSecurityCenterInputController();
    try {
      Adjust.getAttribution().then((attribution) {
        if (attribution.network != null) {
          _loginRepository
              .getInviteCodeByAdjust(networkName: attribution.network ?? '')
              .then((value) {
            if (kDebugMode) {
            }
            if (value?.isNotEmpty ?? false) {
              _inviteText = value;
              _inviteShow = true;
              setState(() {});
            }
          });
        }
      });
    } catch (e) {}
    Future.delayed(const Duration(milliseconds: 100), () {
      FocusScope.of(context).requestFocus(_userFocusNode);
    });
    getCountryInfo();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) {
        setState(() {
          _tabIndex = _tabController.index;
        });
      }
      _securityCenterInputUserController.updateInputType(_getInputType());
      _securityCenterInputUserController.clear();
      _securityCenterInputPwdController.clear();
      if (_userFocusNode.hasFocus) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
    _regDisallowed();
    // 是否有邀请码
    MSXLocalDataStoreStrategy.getString(
            MSXNativeEventNames.EVENT_APPLINKS_INVITE_CODE)
        .then((value) {
      MSXEventsTrackUtil.track(MSXLoginRegisterEvent.registerPageView.name,
          properties: {
            'invite_code': value,
          });
      if (value.isNullOrEmpty) {
        return;
      }
      _inviteText = value;
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        _securityCenterInputInviteController.setInputValue(value);
      });
      if (mounted) {
        setState(() {
          _inviteShow = true;
        });
      }
    });
  }

  /// 发送验证码请求
  void sendCode(MSXSendCodeDTO data) {
    MSXLoading.show();
    MSXSecurityCenterRepository().doSendCode(data: data).then((value) {
      MSXLoading.dismiss();
      switch (data.msgType) {
        case 0:
          XCMToast.success(context.l10n().tfa_sms_code_send);
          break;
        case 1:
          XCMToast.success(context.l10n().tfa_voice_code_send);
          break;
        case 2:
          XCMToast.success(context.l10n().tfa_email_code_send);
          break;
        default:
          break;
      }
      MSXLoginRouters.startRegisterInputVCodePage(context,
          countryCode: _tabIndex == 0 ? _country?.code : null,
          registerType: _tabIndex == 0 ? MSXLoginType.mobile : MSXLoginType.email,
          registerName: _loginUserText,
          puzzleValidateString: value,
          loginPwd: _loginPwdText,
          recommendCode: _inviteText,
          countryId: _tabIndex == 0 ? _country?.id?.toString() : null);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  Widget _bottomWidget() {
    bool inputBool =
        _loginUserText.isNotNullOrEmpty == true && !_errorUserShowing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 16,
        ),
        InkWell(
          onTap: () {
            setState(() {
              _securityCenterInputInviteController.clear();
              _inviteShow = !_inviteShow;
            });
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n().Invitation_code_optional,
                style: context.cvColors().textFirst.s14W400,
              ),
              const SizedBox(
                width: 4,
              ),
              SvgPicture.asset(
                context.asset(
                    _inviteShow
                        ? MsximageAsset.assetSvgMsxIconsCommonArrowUp
                        : MsximageAsset.assetSvgMsxIconsCommonArrowDown,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ],
          ),
        ),
        const SizedBox(
          height: 10,
        ),
        Visibility(
          visible: _inviteShow,
          child: MSXSecurityCenterInputWidget(
            text: _inviteText ?? '',
            controller: _securityCenterInputInviteController,
            hintText: context.l10n().tfa_input_referral,
            onChanged: (value) {
              _inviteText = value;
            },
          ),
        ),
        const SizedBox(
          height: 32,
        ),
        MSXCommonButton(
          context.l10n().copytrade_next_step,
          enable: inputBool,
          onTap: () {
            FocusScope.of(context).unfocus();
            if (_loginUserText.isNullOrEmpty ||
                _errorUserShowing ||
                !_loginUserCorrect) {
              return;
            }
            doBeforeRegister();
          },
        ),
        const SizedBox(
          height: 16,
        ),
        Align(
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n().already_have_account,
                style: context.cvColors().textThird.s14W500,
              ),
              const SizedBox(
                width: 4,
              ),
              InkWell(
                onTap: () {
                  MSXLoginRouters.startReplaceLoginPage(context);
                },
                child: Text(
                  context.l10n().login,
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.w500,
                      color: context.cvColors().textFirst,
                      decoration: TextDecoration.underline),
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  //校验邀请码
  void _checkRecommendCode({required String code}) {
    _loginRepository.checkRecommendCode(code: code).then((value) {
      if (value == true) {
        _registerNext();
      } else {
        XCMToast.error(context.l10n().tfa_referral_no_exist);
      }
    });
  }

  String _getInputHint(BuildContext context) {
    switch (_tabIndex) {
      case 0:
        return context.l10n().please_enter_phone_number;
      case 1:
        return context.l10n().please_enter_email_address;
      default:
        return context.l10n().input_user_name;
    }
  }

  MSXSecurityCenterInputType _getInputType() {
    switch (_tabIndex) {
      case 0:
        return MSXSecurityCenterInputType.mobile;
      case 1:
        return MSXSecurityCenterInputType.email;
      default:
        return MSXSecurityCenterInputType.normal;
    }
  }

  Widget _getBody() {
    return InkWell(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        if (mounted) {
          setState(() {
            _touchMain = true;
          });
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().register_account,
                    style: context.cvColors().textFirst.s28W600,
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_16,
                  ),
                  Row(
                    children: [
                      SvgPicture.asset(
                        context.assetNoDark(MsximageAsset.assetSvgMsxLoginRegisterGift),
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(
                        width: 4,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: EasyRichText(
                          context
                              .l10n()
                              .register_claim_gifts_title,
                          patternList: [
                            EasyRichTextPattern(
                                targetString: '',
                                style: context
                                    .cvColors()
                                    .main
                                    .s14W500
                                    .copyWith()),
                          ],
                          defaultStyle: context.cvColors().textFirst.s14W500,
                          strutStyle: const StrutStyle(
                            forceStrutHeight: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_24,
                  ),
                  TabBar(
                    tabAlignment: TabAlignment.start,
                    controller: _tabController,
                    isScrollable: true,
                    indicator: const MSXJCCustomIndicator(),
                    labelPadding: const EdgeInsets.fromLTRB(0, 0, 20, 6),
                    labelColor: context.cvColors().textFirst,
                    unselectedLabelColor: context.cvColors().textThird,
                    labelStyle: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.w500,
                        ),
                    unselectedLabelStyle: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.w500,
                        ),
                    tabs: _tabs
                        .map((item) => Tab(
                              text: item,
                              height: 25,
                            ))
                        .toList(),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  MSXSecurityCenterInputWidget(
                    controller: _securityCenterInputUserController,
                    inputType: _getInputType(),
                    focusNode: _userFocusNode,
                    countryCodeBehavior: MSXUserBehavior.reg,
                    country: _country,
                    onFocus: (value) {
                      if (!value) {
                        setState(() {
                          _touchMain = true;
                        });
                      }
                    },
                    errorTextShowing: (value) {
                      _errorUserShowing = value;
                    },
                    onCountryChanged: (value) {
                      _country = value;
                    },
                    onEnable: (value) {
                      _loginUserCorrect = value;
                    },
                    onChanged: (value) {
                      setState(() {
                        _loginUserText = value;
                        _touchMain = _loginUserText?.isEmpty == true;
                      });
                    },
                    hintText: _getInputHint(context),
                  ),
                  Stack(
                    children: [
                      _bottomWidget(),
                      Visibility(
                          visible: _loginUserText?.isNotEmpty == true &&
                              _tabIndex == 1 &&
                              !_touchMain,
                          child: _stackList()),
                    ],
                  ),
                ],
              ),
            ),
            // 三方登录按钮
            // MSXThirdPartyLoginButtons(
            //   title: context.l10n().third_login_countinue_with,
            //   onLoginSuccess: () {
            //     // 注册成功后的处理
            //     Navigator.of(context).pop();
            //   },
            //   onLoginError: (message) {
            //     // 注册失败后的处理
            //   },
            // ),

            EasyRichText(context.l10n().tfa_agree_jc_info,
                patternList: [
                  EasyRichTextPattern(
                      targetString: context.l10n().tfa_user_agreement,
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          final url = MSXZendeskHelper.getZendeskPathUrlWith(
                              MSXZendeskHelper.userProtocol);
                          pushToWebView(url: url);
                        },
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400
                          .copyWith(decoration: TextDecoration.underline)),
                  EasyRichTextPattern(
                      targetString: context.l10n().tfa_privacy_policy,
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          final url = MSXZendeskHelper.getZendeskPathUrlWith(
                              MSXZendeskHelper.userPrivateProtocol);
                          pushToWebView(url: url);
                        },
                      style: context
                          .cvColors()
                          .textFirst
                          .s12W400
                          .copyWith(decoration: TextDecoration.underline))
                ],
                defaultStyle: context
                    .cvColors()
                    .textThird
                    .s12W400
                    .copyWith(height: 1.5)),
            const SizedBox(
              height: 20,
            ),
          ],
        ),
      ),
    );
  }

  String _getTipList(int index, String? inputValue) {
    var input = '';
    if (inputValue.isNotNullOrEmpty && inputValue?.contains('@') == true) {
      input = inputValue!.split('@')[0];
    } else {
      inputValue?.let((self) {
        input = self;
      });
    }
    return '$input${_regDisallowedList?[index]}';
  }

  void _onSendCode({String? puzzleValidateString}) {
    sendCode(MSXSendCodeDTO(
        codeType: MSXSecurityCodeType.register.value,
        countryCode: _tabIndex == 0 ? _country?.code : null,
        receiveAddress: _loginUserText,
        puzzleValidateString: puzzleValidateString,
        msgType: _tabIndex == 0
            ? MSXSecurityMsgType.sms.value
            : MSXSecurityMsgType.emil.value));
  }

  void _regDisallowed() {
    _loginRepository.regDisallowed().then((value) {
      if (mounted) {
        setState(() {
          _regDisallowedList = value;
        });
      }
    });
  }

  void _registerNext() {
    MSXGt4Utils().verify((value) {
      _onSendCode(puzzleValidateString: value);
    });
  }

  Widget _stackList() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      margin: const EdgeInsets.only(top: 4),
      height: 150,
      decoration: getDecoration(),
      child: ListView.builder(
        itemBuilder: (context, index) {
          var title = _getTipList(index, _loginUserText);
          return InkWell(
            onTap: () {
              _securityCenterInputUserController.setInputValue(title);
              _touchMain = true;
            },
            child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(title)),
          );
        },
        itemCount: _regDisallowedList?.length ?? 0,
        shrinkWrap: true,
      ),
    );
  }
}
