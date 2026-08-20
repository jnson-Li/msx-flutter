import 'dart:async';
import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_other_popup_page.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_regexp.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_enum/msx_security_authentication_enum.dart';

class MSXSecurityAuthenticationCodeMainPage extends StatefulWidget {
  /// 2fa检查项JSON字符串
  final String securityResp;

  ///当前验证项
  final MSXFaItemModel? item;

  /// 验证类型
  final MSXValidateItemType? type;

  /// 业务类型
  final MSXFaBizType faBizType;

  /// 极验
  final String? puzzleValidateString;

  /// 通行密钥登录
  final String? faCheckId;
  final String? userName;

  /// 是否关闭上一个页面
  final bool? ifCloseLastPage;

  ///提现数据
  final String? withdrawData;

  /// 登录类型
  final MSXLoginType? loginType;

  const MSXSecurityAuthenticationCodeMainPage(
      {super.key,
      required this.securityResp,
      this.item,
      required this.type,
      required this.faBizType,
      this.puzzleValidateString,
      this.faCheckId,
      this.userName,
      this.ifCloseLastPage,
      this.withdrawData,
      this.loginType});

  @override
  State<MSXSecurityAuthenticationCodeMainPage> createState() =>
      MSX_SecurityAuthenticationCodeMainPage();
}

class MSX_SecurityAuthenticationCodeMainPage
    extends State<MSXSecurityAuthenticationCodeMainPage> {
  late MSXFaAuthItemsModel data;

  MSXSendCodeStatus _status = MSXSendCodeStatus.ready;

  Timer? _timer;
  int _countdown = 60;

  int msgType = MSXSecurityMsgType.sms.value;

  ///是否显示未收到邮件
  bool showNotReception = false;

  ///错误提示
  bool errorShow = false;
  String errorContent = "";

  /// 通行密钥是否可用
  bool _isEnablePasskeys = false;

  /// 通行密钥提示语
  String passkeyRemind = "";

  ///当前验证项
  MSXFaItemModel? currentVerify;

  /// 当前验证项类型
  late MSXValidateItemType currentVerifyType;

  /// 接受验证码的地址
  String receiveAddress = "";

  /// 通行密钥是否可用
  bool passKeyCanUse = false;

  /// 短信验证码提示
  String codetitle = "";

  ///通行密钥验证RequestId
  String passkeysVerifyRequestId = "";

  /// 是否是登录验证
  bool ifLoginVerify = false;

  /// 登录通行密钥提示
  String passkeyLoginText = "";

  String passkeyVerifyText = "";

  final _hostRepository = MSXHostAppRepository();

  /// 验证码输入框相关数据
  String? _code;
  final _myVerificationCode = GlobalKey<MSXPinputExampleState>();

  @override
  void dispose() {
    _cancelTimer();
    MSXGt4Utils().close();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.securityResp.isNullOrBlank || widget.securityResp == "null") {
      ifLoginVerify = true;
    } else {
      ifLoginVerify = false;

      /// 解析2fa验证项
      Map<String, dynamic> jsonMap = {};
      try {
        jsonMap = json.decode(widget.securityResp);
      } catch (e) {
      }
      data = MSXFaAuthItemsModel.fromMap(jsonMap);
    }
    getPasskeysEnable();
  }

  void getPasskeysEnable() async {
    /// 安全密钥是否可用
    passkeysEnable().then((value) {
      if (ifLoginVerify == false) {
        passKeyCanUse = (data.passkeyEnable == true && value);
        initView();
      } else {
        ///自动开始通行密钥验证
        useFidoPasskey();
      }
    });
  }

  void initView() {
    if (widget.item == null) {
      if (data.passkeyEnable == true && passKeyCanUse) {
        /// 当前验证项设置通行密钥
        /// 登录判断是否是密码进行登录
        if (widget.faBizType == MSXFaBizType.login &&
            widget.type != MSXValidateItemType.passKey) {
          /// 当前验证项设置为列表第一个
          setState(() {
            currentVerify = data.faItems![0];
            currentVerifyType = MSXValidateItemType.fromInt(
                    data.faItems?.elementAt(0).validateItemType) ??
                MSXValidateItemType.email;
          });
        } else {
          setState(() {
            currentVerify = MSXFaItemModel(
                priority: 100,
                validateItemType: MSXValidateItemType.passKey,
                codeType: data.faItems?[0].codeType,
                status: false);
            currentVerifyType = MSXValidateItemType.passKey;
          });
        }
      } else {
        /// 当前验证项设置为列表第一个
        setState(() {
          currentVerify = data.faItems![0];
          currentVerifyType = MSXValidateItemType.fromInt(
                  data.faItems?.elementAt(0).validateItemType) ??
              MSXValidateItemType.email;
        });
      }
    } else {
      setState(() {
        currentVerify = widget.item!;
        currentVerifyType =
            MSXValidateItemType.fromInt(currentVerify?.validateItemType) ??
                MSXValidateItemType.email;
      });
    }

    /// 获取用户信息
    if (currentVerify?.validateItemType == MSXValidateItemType.email) {
      receiveAddress = data.email ?? "";
    } else if (currentVerify?.validateItemType == MSXValidateItemType.mobile) {
      receiveAddress = data.mobile ?? "";
    }
    if (currentVerify?.validateItemType == MSXValidateItemType.email) {
      msgType = MSXSecurityMsgType.emil.value;
      if (_status != MSXSendCodeStatus.countdown) {
        _onSendCode();
      }
    } else if (currentVerify?.validateItemType == MSXValidateItemType.mobile) {
      msgType = MSXSecurityMsgType.sms.value;
      if (_status != MSXSendCodeStatus.countdown) {
        _onSendCode();
      }
    } else if (currentVerify?.validateItemType == MSXValidateItemType.passKey) {
      ///自动开始通行密钥验证
      useFidoPasskey();
    }
  }

  ///其他验证方式弹框
  void showOtherSecurity() {
    ///通行密钥是否可用
    passkeysEnable().then((value) {
      setState(() {
        _isEnablePasskeys = (data.passkeyEnable == true && value);
        setOtherSecurity();
      });
    }).onError((error, stackTrace) {
      setOtherSecurity();
    });
  }

  void setOtherSecurity() {
    ///设置其他验证项
    List<MSXFaItemModel> list = [];
    final addList = data.faItems?.where(
        (itt) => itt.validateItemType != currentVerify?.validateItemType);
    if (data.passkeyEnable == true &&
        _isEnablePasskeys &&
        currentVerify?.validateItemType != MSXValidateItemType.passKey) {
      list.add(MSXFaItemModel(
          priority: 100,
          validateItemType: MSXValidateItemType.passKey,
          codeType: data.faItems?[0].codeType,
          status: false));
    }
    addList?.forEach((element) {
      list.add(element);
    });
    showModalBottomSheet(
      barrierColor: context.cvColors().toastBackground,
      context: context,
      builder: (BuildContext context) {
        return MSXSecurityAuthenticationOtherPage(
            listData: list, onChoose: chooseOther);
      },
      backgroundColor: Colors.transparent,
    );
  }

  ///选择了其他验证方式
  void chooseOther(MSXFaItemModel item) {
    setState(() {
      currentVerify = item;
      if (item.validateItemType == MSXValidateItemType.passKey) {
        passkeyVerifyText = context.l10n().use__other_method_verify;
      } else if (currentVerify?.validateItemType == MSXValidateItemType.email) {
        receiveAddress = data.email ?? "";
      } else if (currentVerify?.validateItemType == MSXValidateItemType.mobile) {
        receiveAddress = data.mobile ?? "";
      }
      errorContent = "";
      errorShow = false;

      ///清空验证码
      _myVerificationCode.currentState?.cleanAllCode();
      _status = MSXSendCodeStatus.ready;
      _cancelTimer();
    });

    if (item.validateItemType == MSXValidateItemType.passKey) {
      ///自动开始通行密钥验证
      useFidoPasskey();
    }
  }

  /// 粘贴
  void _onPaste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (text != null && MSXJCRegexp.code.regexp.hasMatch(text)) {
      ///设置验证码数据
      setState(() {
        _myVerificationCode.currentState?.pasteFromButton(text);
      });
    }
  }

  /// 发送验证码
  void _onSendCode({bool ifNeedCaptcha = false}) async {
    /// 未登录的验证业务需要极验验证，其他的不需要
    if (ifNeedCaptcha == true &&
        (MSXUserInfoManager().getUserInfo()?.token == null ||
            MSXUserInfoManager().getUserInfo()!.token.isNullOrBlank)) {
      ifNeedCaptcha = true;
    } else {
      ifNeedCaptcha = false;
    }
    if (ifNeedCaptcha) {
      MSXGt4Utils().verify((value) {
        doSendCode(value);
      });
    } else {
      doSendCode(widget.puzzleValidateString);
    }
  }

  void doSendCode(String? puzzleString) {
    if (puzzleString.isNullOrBlank || puzzleString == "null") {
      puzzleString = null;
    }
    switch (_status) {
      case MSXSendCodeStatus.ready:
      case MSXSendCodeStatus.retry:
        sendCode(MSXSendCodeDTO(
            codeType: widget.faBizType == MSXFaBizType.oldUserChangePassword
                ? '102'
                : currentVerify?.codeType ?? "",
            // receiveAddress: widget.faBizType == MSXFaBizType.forgetPassword
            //     ? null
            //     : receiveAddress,
            msgType: msgType,
            puzzleValidateString: puzzleString,
            faCheckId: data.faCheckId));
        break;
      case MSXSendCodeStatus.countdown:
        XCMToast.warning(context.l10n().tfa_min_no_send_code);
        // do nothing
        break;
    }
  }

  /// 发送验证码请求
  void sendCode(MSXSendCodeDTO data) {
    setState(() {
      errorContent = "";
      errorShow = false;
    });
    MSXLoading.show();
    setState(() {
      _status = MSXSendCodeStatus.countdown;
    });

    /// 判断是否是提现和添加白名单
    if (widget.faBizType == MSXFaBizType.withdraw ||
        widget.faBizType == MSXFaBizType.innerSaveWhiteListAddress) {
      if (widget.withdrawData != null) {
        Map<String, dynamic> jsonMap = {};
        try {
          jsonMap = json.decode(widget.withdrawData!);
        } catch (e) {
        }
        data.withdrawDto = MSXWithdrawDto.fromMap(jsonMap);
      }
    }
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
      _startTimer();
    }).onError((error, stackTrace) {
      _startTimer();
    });
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      setState(() {
        _countdown--;
      });
      if (_countdown <= 0) {
        _status = MSXSendCodeStatus.retry;
        _cancelTimer();
      }
    });
  }

  /// 结束倒计时
  void _cancelTimer() {
    _countdown = 60;
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// 验证验证码是否输入正确
  void checkSendCode(String codeStr) {
    MSXSecurityCenterRepository()
        .checkSendCode(
      faCheckId: data.faCheckId ?? "",
      codeType: widget.faBizType == MSXFaBizType.oldUserChangePassword
          ? '102'
          : currentVerify?.codeType ?? "0",
      code: codeStr,
      validateItemType: currentVerify?.validateItemType?.value ?? 1,
    )
        .then((value) {
      MSXLoading.dismiss();
      if (data.faType == 1) {
        getFaResultV2Utils(widget.faBizType, data.faCheckId ?? "", context,
            widget.ifCloseLastPage);
      } else {
        context.pop(true);
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      if (error is MSXJCBizError) {
        var value = MSXLocalizationUtils.getString(context, error.message);
        setState(() {
          errorContent = value;
          errorShow = true;
        });
      }
    });
  }

  /// 通行密钥验证
  void useFidoPasskey() {
    /// 先请求passkeysAuthenticateBegin接口，返回后使用桥接方法验证
    passkeyVerifyText = context.l10n().use_passkey_verify_now;
    passkeyLoginText = context.l10n().use_passkey_login_now;
    MSXSecurityCenterRepository()
        .passkeysAuthenticateBegin(
            data: MSXPasskeysAuthorizeBeginDTO(
                faBizType: widget.faBizType.value,
                faCheckId: (widget.securityResp.isNullOrBlank ||
                        widget.securityResp == "null")
                    ? widget.faCheckId ?? ""
                    : data.faCheckId ?? ""))
        .then((valueBegin) {
      passkeysVerifyRequestId = valueBegin?.requestId ?? "";

      ///使用桥接方法验证
      _hostRepository.hostAppInfoApi
          .passkeysVerify(valueBegin?.authOptions ?? "")
          .then((value) {
        passkeysVerifyReturned(value);
      });
    }).onError((error, stackTrace) {
      passkeyVerifyText = context.l10n().click_to_use_passkey_verify;
      passkeyLoginText = context.l10n().click_to_use_passkey_login;
    });
  }

  void inputCompleted(value) {
    setState(() {
      MSXLoading.show();
      _code = value;
      checkSendCode(_code ?? "");
    });
  }

  /// 通行密钥验证回调
  void passkeysVerifyReturned(String certificate) {
    MSXSecurityCenterRepository()
        .passkeysAuthenticateFinish(
            data: MSXPasskeysAuthorizeFinishDTO(
                faBizType: widget.faBizType.value,
                faCheckId: (widget.securityResp.isNullOrBlank ||
                        widget.securityResp == "null")
                    ? widget.faCheckId ?? ""
                    : data.faCheckId ?? "",
                requestId: passkeysVerifyRequestId,
                credential: certificate))
        .then((value) {
      passkeyVerifyText = context.l10n().click_to_use_passkey_verify;
      passkeyLoginText = context.l10n().click_to_use_passkey_login;

      if (ifLoginVerify) {
        if (widget.ifCloseLastPage == true) {
          doFaResultFinish(value?.faResultId, widget.faBizType, context);
        } else {
          context.popHybrid(value?.faResultId);
        }
      } else {
        //需要返回上一页不发通知
        if (data.faType == 1) {
          if (widget.ifCloseLastPage == true) {
            doFaResultFinish(value?.faResultId, widget.faBizType, context);
          } else {
            context.popHybrid(value?.faResultId);
          }
        } else {
          context.pop(value?.faResultId);
        }
      }
    }).onError((error, stackTrace) {
      passkeyVerifyText = context.l10n().click_to_use_passkey_verify;
      passkeyLoginText = context.l10n().click_to_use_passkey_login;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_status) {
      case MSXSendCodeStatus.ready:
        setState(() {
          codetitle = context.l10n().send_code;
        });
        break;
      case MSXSendCodeStatus.countdown:
        setState(() {
          codetitle = '${_countdown}s';
        });
        break;
      case MSXSendCodeStatus.retry:
        setState(() {
          codetitle = context.l10n().send_again;
        });
        break;
    }
    return Scaffold(
      appBar: const MSXJCAppBar(title: " "),
      body: Padding(
        padding: const EdgeInsets.only(left: 20),
        child: ifLoginVerify == true
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n().welcom_back, style: context.font28()),
                      Text(widget.userName?.faSecuredAccount ?? '',
                          style: context.font28()),
                      const SizedBox(height: 120),
                      InkWell(
                        onTap: () {
                          useFidoPasskey();
                        },
                        child: Column(
                          children: [
                            Center(
                                child: SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsx2faImgFidoAuth),
                              width: 125,
                              height: 125,
                            )),
                            const SizedBox(height: 28),
                            Center(
                              child: Text(
                                  passkeyLoginText.isNullOrBlank
                                      ? context
                                          .l10n()
                                          .click_to_use_passkey_login
                                      : passkeyLoginText,
                                  style: context.h2()),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: InkWell(
                        onTap: () {
                          context.popHybrid(loginDoPwd);
                        },
                        child: Text(context.l10n().click_to_use_password_login,
                            style: context
                                .h3()
                                .copyWith(color: context.cvColors().main)),
                      ),
                    ),
                  ),
                ],
              )
            : currentVerify?.validateItemType == MSXValidateItemType.passKey
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 28),
                          Text(context.l10n().security_auth,
                              style: context.font28()),
                          const SizedBox(height: 120),
                          InkWell(
                            onTap: () {
                              useFidoPasskey();
                            },
                            child: Column(
                              children: [
                                Center(
                                    child: SvgPicture.asset(
                                  context.asset(MsximageAsset.assetSvgMsx2faImgFidoAuth),
                                  width: 125,
                                  height: 125,
                                )),
                                const SizedBox(height: 28),
                                Center(
                                  child: Text(
                                      passkeyVerifyText.isNullOrBlank
                                          ? context
                                              .l10n()
                                              .click_to_use_passkey_verify
                                          : passkeyVerifyText,
                                      style: context.h2()),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )),
                      if (data.faType != 2)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 32),
                            child: InkWell(
                              onTap: () {
                                showOtherSecurity();
                              },
                              child: Text(
                                  context.l10n().use__other_method_verify,
                                  style:
                                      context.cvColors().textSecond.s14W400),
                            ),
                          ),
                        ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 28),
                      Text(context.l10n().security_auth,
                          style: context.cvColors().textFirst.s26W600),
                      const SizedBox(height: 10),
                      Text(
                          currentVerify?.validateItemType ==
                                  MSXValidateItemType.email
                              ? context
                                  .l10n()
                                  .tfa_input_email_code_received
                                  .format([receiveAddress])
                              : currentVerify?.validateItemType ==
                                      MSXValidateItemType.mobile
                                  ? context
                                      .l10n()
                                      .tfa_input_phone_code_received
                                      .format([receiveAddress])
                                  : '${context.l10n().tfa_input_six_v_code}${MSXUserInfoManager().isSubAccount() ? '(${context.l10n().account_main_account})' : ''}',
                          style: context.cvColors().textThird.s12W400),
                      const SizedBox(height: 24),
                      _buildCodeTextField(context),
                      if (errorShow)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(errorContent,
                              style: context
                                  .font13()
                                  .copyWith(color: context.cvColors().red)),
                        ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (currentVerify?.validateItemType ==
                                      MSXValidateItemType.mobile ||
                                  currentVerify?.validateItemType ==
                                      MSXValidateItemType.email)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: InkWell(
                                    onTap: () {
                                      if (currentVerify?.validateItemType ==
                                          MSXValidateItemType.email) {
                                        msgType = MSXSecurityMsgType.emil.value;
                                      } else if (currentVerify
                                              ?.validateItemType ==
                                          MSXValidateItemType.mobile) {
                                        msgType = MSXSecurityMsgType.sms.value;
                                      }
                                      //倒计时期间不能点击
                                      if (_status != MSXSendCodeStatus.countdown) {
                                        _onSendCode(ifNeedCaptcha: true);
                                      } else {
                                        XCMToast.warning(context
                                            .l10n()
                                            .tfa_min_no_send_code);
                                      }
                                    },
                                    child: Row(
                                      children: [
                                        if (_status == MSXSendCodeStatus.countdown)
                                          Text("${context.l10n().resend} ",
                                              style: context
                                                  .cvColors()
                                                  .textDisable
                                                  .s14W500),
                                        Text(codetitle,
                                            style:_status == MSXSendCodeStatus.countdown ? context
                                                .cvColors()
                                                .textDisable
                                                .s14W500:
                                                context.cvColors().main.s14W500)
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          InkWell(
                            onTap: _onPaste,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: Text(context.l10n().paste,
                                  style: context.cvColors().main.s14W500),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Center(
                        child: Visibility(
                          visible: !(MSXUserInfoManager().isSubAccount() ||
                              widget.loginType == MSXLoginType.subAccount),
                          child: InkWell(
                            onTap: () {
                              MSXSecurityCenterRouters.goResetFaItemMainPage(
                                  context,
                                  faCheckId: data.faCheckId);
                            },
                            child: Text(context.l10n().tfa_security_unavailable,
                                style: context
                                    .cvColors()
                                    .textFirst
                                    .s14W500
                                    .copyWith(
                                        decoration: TextDecoration.underline)),
                          ),
                        ),
                      ),
                      if (data.faItems != null &&
                          data.faItems!.length > 1 &&
                          data.faType == 1)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: InkWell(
                              onTap: () {
                                showOtherSecurity();
                              },
                              child: Text(
                                  // overflow: TextOverflow.ellipsis,
                                  maxLines: 2,
                                  context.l10n().use__other_method_verify,
                                  style: context
                                      .cvColors()
                                      .textFirst
                                      .s14W500
                                      .copyWith(
                                          decoration:
                                              TextDecoration.underline)),
                            ),
                          ),
                        ),
                      const SizedBox(
                        height: 44,
                      )
                    ],
                  ),
      ),
    );
  }

  Widget _buildCodeTextField(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 1,
      child:
          MSXPinputExample(key: _myVerificationCode, onCompleted: inputCompleted),
    );
  }
}
