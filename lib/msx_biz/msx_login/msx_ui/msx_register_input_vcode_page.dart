import 'dart:async';
import 'dart:io';

import 'package:adjust_sdk/adjust.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_dialog/msx_dont_receive_sms_dialog.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_dialog/msx_register_back_dialog.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_2fa/msx_security_authentication_repository.dart';
import 'package:msx/msx_apis/firebase/firebase_analytics.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_common/msx_events/msx_native_events.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_2fa/msx_enum/msx_security_authentication_enum.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_params.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';

class MSXRegisterInputVCodePage extends StatefulWidget {
  /// 注册类型
  final MSXLoginType? registerType;

  /// 注册账号
  final String? registerName;

  /// 注册国家
  final String? countryCode;

  ///极验信息
  final String? puzzleValidateString;

  ///推荐码
  final String? recommendCode;

  ///城市id
  final String? countryId;

  ///注册密码
  final String? loginPwd;

  const MSXRegisterInputVCodePage(
      {super.key,
      this.registerType,
      this.registerName,
      this.countryCode,
      this.puzzleValidateString,
      this.loginPwd,
      this.countryId,
      this.recommendCode});

  @override
  State<MSXRegisterInputVCodePage> createState() => MSX_RegisterInputVCodePage();
}

class MSX_RegisterInputVCodePage extends State<MSXRegisterInputVCodePage> {
  MSXSendCodeStatus _status = MSXSendCodeStatus.ready;

  Timer? _timer;
  int _countdown = 60;

  int msgType = MSXSecurityMsgType.sms.value;

  ///是否显示未收到邮件
  bool showNotReception = false;

  final _loginRepository = MSXLoginRepository();
  final _securityAuthenticationRepository = MSXSecurityAuthenticationRepository();
  final _hostRepository = MSXHostAppRepository();

  String? _puzzleValidateString;

  bool _allowPop = false;
  bool _edgeGestureActive = false;
  bool _isPopping = false;
  String adjustOrgin = ""; //adjust 的下载源


  @override
  Widget build(BuildContext context) {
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
                _getPage(),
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
          : _getPage(),
    );
  }

  Widget _getPage() {
    String codetitle;
    switch (_status) {
      case MSXSendCodeStatus.ready:
        codetitle = context.l10n().send_code;
        break;
      case MSXSendCodeStatus.countdown:
        codetitle = '${_countdown}s';
        break;
      case MSXSendCodeStatus.retry:
        codetitle = context.l10n().send_again;
        break;
    }
    return Scaffold(
      appBar: MSXJCAppBar(
          title: " ",
          onWillPop: () {
            _confirmAndPop();
            return false;
          }),
      body: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              height: 24,
            ),
            Text(
              context.l10n().login_input_code,
              style: context.cvColors().textFirst.s28W600,
            ),
            const SizedBox(
              height: 16,
            ),
            Row(
              children: [
                SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxLoginRegisterGift),
                  width: 24,
                  height: 24,
                  colorFilter: ColorFilter.mode(context.cvColors().main, BlendMode.srcATop),
                ),
                const SizedBox(
                  width: 4,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: EasyRichText(
                    context
                        .l10n()
                        .register_claim_gifts_title
                        .format([' 8800 USDT ']),
                    patternList: [
                      EasyRichTextPattern(
                          targetString: '8800 USDT',
                          style: context.cvColors().main.s14W500.copyWith()),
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
              height: 16,
            ),
            EasyRichText(
                context
                    .l10n()
                    .tfa_had_send_code_account
                    .format([widget.registerName?.faSecuredAccount ?? ""]),
                patternList: [
                  EasyRichTextPattern(
                      hasSpecialCharacters: true,
                      targetString: widget.registerName?.faSecuredAccount ?? "",
                      style: context.cvColors().textFirst.s14W400),
                ],
                defaultStyle: context
                    .cvColors()
                    .textThird
                    .s14W400
                    .copyWith(height: 1.3)),
            const SizedBox(height: 24),
            _buildCodeTextField(context),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (widget.registerType == MSXLoginType.email) {
                              showNotReception = true;
                              msgType = MSXSecurityMsgType.emil.value;
                            } else {
                              msgType = MSXSecurityMsgType.sms.value;
                            }
                          });
                          _onSendCode();
                        },
                        child: Row(
                          children: [
                            _status == MSXSendCodeStatus.countdown
                                ? Text("${context.l10n().resend} $codetitle",
                                    style:
                                        context.cvColors().textThird.s14W500)
                                : Text(codetitle,
                                    style: context
                                        .cvColors()
                                        .textFirst
                                        .s14W500
                                        .copyWith(
                                            decoration:
                                                TextDecoration.underline))
                          ],
                        ),
                      ),
                    ),
                    // if (widget.registerType == MSXLoginType.mobile)
                    //   Padding(
                    //     padding: const EdgeInsets.only(bottom: 12),
                    //     child: InkWell(
                    //       onTap: () {
                    //         setState(() {
                    //           msgType = MSXSecurityMsgType.voice.value;
                    //         });
                    //         _onSendCode();
                    //       },
                    //       child: Text(context.l10n().tfa_voice_verification,
                    //           style: context
                    //               .font13()
                    //               .copyWith(color: context.cvColors().main)),
                    //     ),
                    //   ),
                    if (showNotReception)
                      InkWell(
                        onTap: () {
                          showDontReciveSMSDialog(
                              context: context,
                              registerName: widget.registerName ?? '');
                        },
                        child: Text(context.l10n().tfa_no_receive_mail,
                            style: context
                                .cvColors()
                                .textFirst
                                .s14W500
                                .copyWith(
                                    decoration: TextDecoration.underline)),
                      )
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
  void dispose() {
    _cancelTimer();
    MSXGt4Utils().close();
    super.dispose();
  }

  void doRegSuccessNext({MSXLoginBy2FaModel? model, MSXUserInfoModel? value}) {

    XCMToast.success(context.l10n().user_register_toast_ok);

    //adjust 注册成功
    MSXAdjustManager()
        .setAdjustEvent(MSXAdjustCode().registrationCompleted, MSXAdEventType.Other);

    MSXWalletParams().showLeverDialog = true;
    //记住登录的用户账号，下次进登录页面自动填充
    MSXLoginRepository().setLoginUserCache(
        loginUserCache: MSXLoginUserCache(
            loginType: MSXLoginFaModel().loginType,
            userName: MSXLoginFaModel().loginUser,
            country:
                MSXLoginFaModel().isMobile() ? MSXLoginFaModel().country : null));
    MSXLoginFaModel().clear();
    MSXHostAppRepository()
        .hostAppInfoApi
        .sendNotification(MSXNativeEventNames.LOGIN, {
      'token': MSXUserInfoManager().getUserInfo()?.token ?? '',
    });
    MSXSecurityCenterRouters.pushToCreatePasswordPage(context,
        pushType: '1',
        accessToken: value?.token,
        clientIpCountryCode: model?.clientIpCountryCode,
        setPwdId: model?.setPwdId);
  }

  @override
  void initState() {
    super.initState();
    try {
      Adjust.getAttribution().then((attribution) {
        if (attribution.network != null) {
          adjustOrgin = attribution.network ?? '';
        }
      });
    } catch (_) {}
    _puzzleValidateString = widget.puzzleValidateString;
    if (widget.registerType == MSXLoginType.email) {
      msgType = MSXSecurityMsgType.emil.value;
    } else {
      msgType = MSXSecurityMsgType.sms.value;
    }
    setState(() {
      _status = MSXSendCodeStatus.countdown;
    });
    _startTimer();
  }

  void inputCompleted(value) {
    _reg(
        userName: widget.registerName,
        dynamicCode: value,
        countryCode: widget.countryCode,
        recommendCode: widget.recommendCode,
        loginPwd: widget.loginPwd,
        mPuzzleValidateString: _puzzleValidateString,
        countryId: widget.countryId);
  }

  /// 发送验证码请求
  void sendCode(MSXSendCodeDTO data, String? puzzleValidateString) {
    MSXLoading.show();
    data.puzzleValidateString = puzzleValidateString;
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
      setState(() {
        _status = MSXSendCodeStatus.countdown;
      });
      _startTimer();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(error.toString());
    });
  }

  void _beforeCaptcha(MSXSendCodeDTO data) {
    MSXGt4Utils().verify((value) {
      sendCode(data, value);
    });
  }

  Widget _buildCodeTextField(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 1,
      child: MSXPinputExample(onCompleted: inputCompleted),
    );
  }

  /// 结束倒计时
  void _cancelTimer() {
    _countdown = 60;
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _getUserInfoFromApi({MSXLoginBy2FaModel? model, String? userName}) {
    MSXRequest().userInfo = MSXUserInfoModel(token: model?.accessToken);
    MSXUserInfoManager()
        .getUserInfoFromApi(token: model?.accessToken)
        .then((value) {
      MSXLoading.dismiss();
      // 注册成功后，设置用户ID
      if (value?.userId != null) {
        FirebaseAnalyticsUtil.setUserId(value?.userId);
        FirebaseAnalyticsUtil.logEvent(FireBaseEnum.APP_Register_Success);
      }

      MSXCountryCacheManager()
          .getCountryInfo(behavior: MSXUserBehavior.all)
          .then((countryValue) {
        var ss = countryValue?.countryList?.firstWhereOrNull(
            (element) => element.jcId.toString() == widget.countryId);
        var ss1 = widget.registerType;
        var ss2 = userName;
        MSXLoginFaModel()
            .setLoginFaModel(mCountry: ss, mLoginType: ss1, mLoginUser: ss2);
        doRegSuccessNext(model: model, value: value);
      }).onError((error, stackTrace) {
        doRegSuccessNext(model: model, value: value);
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 发送验证码
  void _onSendCode() {
    switch (_status) {
      case MSXSendCodeStatus.ready:
      case MSXSendCodeStatus.retry:
        _beforeCaptcha(MSXSendCodeDTO(
            codeType: MSXSecurityCodeType.register.value,
            countryCode: widget.countryCode,
            receiveAddress: widget.registerName,
            puzzleValidateString: _puzzleValidateString,
            msgType: msgType));
        break;
      case MSXSendCodeStatus.countdown:
        XCMToast.warning(context.l10n().tfa_min_no_send_code);
        break;
    }
  }

  void _reg(
      {String? userName,
      String? dynamicCode,
      String? countryCode,
      String? recommendCode,
      String? loginPwd,
      String? mPuzzleValidateString,
      String? countryId}) {
    MSXLoading.show();
    _loginRepository
        .reg(
            userName: userName,
            dynamicCode: dynamicCode,
            countryCode: countryCode,
            recommendCode: recommendCode,
            loginPwd: loginPwd,
            mPuzzleValidateString: mPuzzleValidateString,
            countryId: countryId,
            channelTag: adjustOrgin,
    )
        .then((value) {
      _getUserInfoFromApi(model: value, userName: userName);
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      _countdown--;
      if (_countdown <= 0) {
        _status = MSXSendCodeStatus.retry;
        _cancelTimer();
      }
      setState(() {});
    });
  }
}
