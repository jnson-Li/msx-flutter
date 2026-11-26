import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkey_operation.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_text_link.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_help_sheet.dart';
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
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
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
  final MSXAuthSecurityService? securityService;
  final MSXLoginChallengeService? challengeService;
  final Future<bool> Function()? passkeySupported;
  /// 由验证入口省略单项列表时，完成后需返回最终凭证，而非子项完成标记。
  final bool completeSingleFactor;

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
      this.loginType, this.securityService, this.challengeService, this.passkeySupported,
      this.completeSingleFactor = false});

  @override
  State<MSXSecurityAuthenticationCodeMainPage> createState() =>
      MSX_SecurityAuthenticationCodeMainPage();
}

class MSX_SecurityAuthenticationCodeMainPage
    extends State<MSXSecurityAuthenticationCodeMainPage> {
  late MSXFaAuthItemsModel data;
  late final _service = widget.securityService ?? MSXAuthSecurityService();
  late final _challenge = widget.challengeService ?? MSXLoginChallengeService();
  bool _invalidParameters = false;
  bool _verifying = false;
  bool _sendingCode = false;
  bool get _authFlow => widget.faBizType == MSXFaBizType.login ||
      widget.faBizType == MSXFaBizType.forgetPassword || widget.faBizType == MSXFaBizType.oldUserChangePassword;
  bool get _isGoogleAuthenticatorBinding =>
      widget.faBizType == MSXFaBizType.bindGa ||
      widget.faBizType == MSXFaBizType.bindSubAccountGa;
  bool get _isAntiPhishingFlow => widget.faBizType.isAntiPhishingFlow;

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

  /// 是否是登录验证
  bool ifLoginVerify = false;

  /// 登录通行密钥提示
  final _passkeyOperation = MSXPasskeyOperation();
  String passkeyLoginText = "";

  String passkeyVerifyText = "";

  final _hostRepository = MSXHostAppRepository();

  /// 验证码输入框相关数据
  String? _code;
  final _myVerificationCode = GlobalKey<MSXPinputExampleState>();

  @override
  void dispose() {
    if (_passkeyOperation.busy) MSXLoading.dismiss();
    _passkeyOperation.dispose();
    _cancelTimer();
    _challenge.dispose();
    if (!_authFlow) MSXGt4Utils().close();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.securityResp.isNullOrBlank || widget.securityResp == "null") {
      ifLoginVerify = true;
      _invalidParameters = widget.type != MSXValidateItemType.passKey || widget.faCheckId?.isNotEmpty != true || widget.faCheckId == 'null';
    } else {
      ifLoginVerify = false;

      /// 解析2fa验证项
      Map<String, dynamic> jsonMap = {};
      try {
        jsonMap = json.decode(widget.securityResp);
      } catch (_) {
        logger.w('Invalid security verification parameters');
        _invalidParameters = true;
      }
      data = MSXFaAuthItemsModel.fromMap(jsonMap);
      _invalidParameters = _invalidParameters || data.faCheckId?.isNotEmpty != true || data.faItems?.isNotEmpty != true;
    }
    if (!_invalidParameters) getPasskeysEnable();
  }

  void getPasskeysEnable() async {
    /// 安全密钥是否可用
    (widget.passkeySupported ?? passkeysEnable)().then((value) {
      if (!mounted) return;
      if (ifLoginVerify == false) {
        passKeyCanUse = (data.passkeyEnable == true && value);
        initView();
      } else {
        if (value) {
          useFidoPasskey();
        } else {
          setState(() {
            passkeyVerifyText = context.l10n().passkey_use_failed_reason;
            passkeyLoginText = context.l10n().passkey_use_failed_reason;
          });
        }
      }
    });
  }

  void initView() {
    if (!mounted || _invalidParameters) return;
    if (widget.item == null) {
      if (data.passkeyEnable == true && passKeyCanUse) {
        /// 当前验证项设置通行密钥
        /// 登录判断是否是密码进行登录
        if (widget.faBizType == MSXFaBizType.login &&
            widget.type != MSXValidateItemType.passKey) {
          /// 当前验证项设置为列表第一个
          setState(() {
            currentVerify = widget.faBizType == MSXFaBizType.forgetPassword && data.faType == 1
                ? data.faItems!.firstWhereOrNull((item) => item.validateItemType == MSXValidateItemType.email) ?? data.faItems!.first
                : data.faItems!.first;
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
          currentVerify = widget.faBizType == MSXFaBizType.forgetPassword && data.faType == 1
                ? data.faItems!.firstWhereOrNull((item) => item.validateItemType == MSXValidateItemType.email) ?? data.faItems!.first
                : data.faItems!.first;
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
    if (_verifying || _sendingCode) return;
    ///通行密钥是否可用
    (widget.passkeySupported ?? passkeysEnable)().then((value) {
      if (!mounted) return;
      setState(() {
        _isEnablePasskeys = (data.passkeyEnable == true && value);
        setOtherSecurity();
      });
    }).onError((error, stackTrace) {
      logger.w('Verification methods unavailable');
      if (!mounted) return;
      setOtherSecurity();
    });
  }

  void setOtherSecurity() {
    if (!mounted) return;
    ///设置其他验证项
    List<MSXFaItemModel> list = [if (_authFlow && currentVerify != null) currentVerify!];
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
            listData: list, onChoose: chooseOther, confirmSelection: _authFlow);
      },
      backgroundColor: Colors.transparent,
    );
  }

  ///选择了其他验证方式
  Future<void> chooseOther(MSXFaItemModel item) async {
    if (!mounted || _verifying || _sendingCode || identical(item, currentVerify)) return;
    // 连续跳转场景避免“连滑两次”：前序登录/找回步骤已持有有效 faCheckId 或未过期的可用人机凭证时，切换到邮箱直接复用发码；
    // 仅在无有效 faCheckId 且无可用凭证时先拉起阿里云人机验证，并将本次预验结果透传给发码流程避免二次弹窗。
    MSXLoginChallenge? preVerifiedChallenge;
    final canSkipSlideOnSwitch =
        MSXAuthSecurityService.hasValidCheckId(data.faCheckId) ||
            MSXCaptchaCertificateTracker.instance
                .canReuse(widget.puzzleValidateString);
    if (_authFlow &&
        item.validateItemType == MSXValidateItemType.email &&
        !canSkipSlideOnSwitch) {
      setState(() => _sendingCode = true);
      try {
        final result = await _challenge.verify();
        if (!mounted || result == null) return;
        preVerifiedChallenge = result;
      } catch (_) {
        logger.w('Switch to email verification failed');
        if (mounted) setState(() { errorShow = true; errorContent = context.l10n().auth_request_failed; });
        return;
      } finally {
        if (mounted) setState(() => _sendingCode = false);
      }
    }
    setState(() {
      currentVerify = item;
      currentVerifyType = item.validateItemType ?? MSXValidateItemType.email;
      _code = null;
      if (item.validateItemType == MSXValidateItemType.passKey) {
        passkeyVerifyText = context.l10n().use__other_method_verify;
      } else if (currentVerify?.validateItemType == MSXValidateItemType.email) {
        receiveAddress = data.email ?? "";
      } else if (currentVerify?.validateItemType ==
          MSXValidateItemType.mobile) {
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
    } else if (_authFlow && (item.validateItemType == MSXValidateItemType.email || item.validateItemType == MSXValidateItemType.mobile)) {
      msgType = item.validateItemType == MSXValidateItemType.email ? MSXSecurityMsgType.emil.value : MSXSecurityMsgType.sms.value;
      await _sendAuthCode(preVerifiedChallenge: preVerifiedChallenge);
    }
  }

  /// 粘贴
  void _onPaste() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (mounted && text != null && MSXJCRegexp.code.regexp.hasMatch(text)) {
      ///设置验证码数据
      setState(() {
        _myVerificationCode.currentState?.pasteFromButton(text);
      });
    }
  }

  /// 发送验证码
  void _onSendCode({bool ifNeedCaptcha = false}) async {
    if (_authFlow) {
      await _sendAuthCode(forceCaptcha: ifNeedCaptcha);
      return;
    }
    /// 未登录的验证业务需要人机验证，其他的不需要
    if (ifNeedCaptcha == true &&
        (MSXUserInfoManager().getUserInfo()?.token == null ||
            MSXUserInfoManager().getUserInfo()!.token.isNullOrBlank)) {
      ifNeedCaptcha = true;
    } else {
      ifNeedCaptcha = false;
    }
    if (ifNeedCaptcha) {
      final challenge = await _challenge.verify();
      if (!mounted || challenge == null) return;
      doSendCode(challenge.certificate);
    } else {
      doSendCode(widget.puzzleValidateString);
    }
  }

  // 首发复用有效 faCheckId 或前序剩余凭证避免连滑两次；手动点击“重新发送”（forceCaptcha=true）时强制拉起滑块，取消或失败均不启动倒计时。
  Future<void> _sendAuthCode({
    MSXLoginChallenge? preVerifiedChallenge,
    bool forceCaptcha = false,
  }) async {
    if (_sendingCode || _verifying || _status == MSXSendCodeStatus.countdown) return;
    setState(() => _sendingCode = true);
    try {
      final sent = await _service.sendAuthenticationCode(
        data: MSXSendCodeDTO(
          codeType: widget.faBizType == MSXFaBizType.oldUserChangePassword ? '102' : currentVerify?.codeType ?? '',
          msgType: msgType, faCheckId: data.faCheckId,
          puzzleValidateString: widget.puzzleValidateString,
          receiveAddress: widget.userName, countryCode: data.countryCode),
        challenge: _challenge,
        preVerifiedChallenge: preVerifiedChallenge,
        forceCaptcha: forceCaptcha,
        isActive: () => mounted);
      if (!mounted || !sent) return;
      setState(() { _status = MSXSendCodeStatus.countdown; errorShow = false; });
      _startTimer();
    } catch (_) {
      logger.w('Authentication code resend failed');
      if (mounted) setState(() { errorContent = context.l10n().auth_request_failed; errorShow = true; });
    } finally { if (mounted) setState(() => _sendingCode = false); }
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
        } catch (_) {
          logger.w('Invalid withdrawal verification parameters');
          MSXLoading.dismiss();
          return;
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
  Future<void> checkSendCode(String codeStr) async {
    if (_verifying || !RegExp(r'^\d{6}$').hasMatch(codeStr)) return;
    setState(() => _verifying = true);
    try {
      final passed = await _service.checkCode(checkId: data.faCheckId ?? '',
        codeType: widget.faBizType == MSXFaBizType.oldUserChangePassword ? '102' : currentVerify?.codeType ?? '0',
        code: codeStr, itemType: currentVerify?.validateItemType?.value ?? 1);
      if (!mounted) return;
      if (passed != true) {
        setState(() { errorContent = context.l10n().auth_code_invalid; errorShow = true; });
        return;
      }
      // 单项直达仍须获取服务端最终凭证；多项验证的子页只返回完成状态，不能提前结束。
      final completesOnlyFactor = widget.completeSingleFactor &&
          data.faType == 2 && data.faItems?.length == 1 &&
          data.faItems!.single.validateItemType == currentVerify?.validateItemType;
      if (data.faType == 1 || completesOnlyFactor) {
        final result = await _service.getResultV2(business: widget.faBizType.value, checkId: data.faCheckId ?? '');
        if (!mounted) return;
        if (result?.isNotEmpty != true) {
          setState(() { errorContent = context.l10n().auth_request_failed; errorShow = true; });
          return;
        }
        if (widget.ifCloseLastPage == true) {
          doFaResultFinish(result, widget.faBizType, context);
        } else { context.popHybrid(result); }
      } else { context.pop(true); }
    } catch (error) {
      logger.w('Security code verification failed');
      if (mounted) { setState(() {
        errorContent = error is MSXJCBizError
          ? MSXLocalizationUtils.getString(context, error.message) : context.l10n().auth_request_failed;
        errorShow = true;
      }); }
    } finally {
      MSXLoading.dismiss();
      if (mounted) setState(() => _verifying = false);
    }
  }

  /// 通行密钥验证
  // 统一持有一次性 requestId；原生取消、过期或错误时保留可重试入口。
  Future<void> useFidoPasskey() async {
    if (_passkeyOperation.busy || !mounted) return;
    final checkId = ifLoginVerify ? widget.faCheckId : data.faCheckId;
    if (checkId?.trim().isNotEmpty != true) return;
    setState(() {
      passkeyVerifyText = context.l10n().use_passkey_verify_now;
      passkeyLoginText = context.l10n().use_passkey_verify_now;
    });
    try {
      final result = await _passkeyOperation.run<String>(
        registration: false,
        onLoading: (show) { if (show) { MSXLoading.show(); } else { MSXLoading.dismiss(); } },
        begin: () async {
          final value = await MSXSecurityCenterRepository().passkeysAuthenticateBegin(
            data: MSXPasskeysAuthorizeBeginDTO(faBizType: widget.faBizType.value, faCheckId: checkId!));
          return MSXPasskeyChallenge(value?.requestId, value?.authOptions);
        },
        native: _hostRepository.hostAppInfoApi.passkeysVerify,
        finish: (requestId, credential) async {
          final value = await MSXSecurityCenterRepository().passkeysAuthenticateFinish(
            data: MSXPasskeysAuthorizeFinishDTO(faBizType: widget.faBizType.value,
              faCheckId: checkId!, requestId: requestId, credential: credential));
          return value?.faResultId;
        },
      );
      if (!mounted || result == null) return;
      if ((ifLoginVerify || data.faType == 1) && widget.ifCloseLastPage == true) {
        doFaResultFinish(result, widget.faBizType, context, isPasskeyLogin: true);
      } else { context.popHybrid(result); }
    } catch (error) {
      logger.w('Passkey verification failed: ${error.runtimeType}');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().passkey_useing_error);
      }
    } finally {
      if (mounted) { setState(() {
        passkeyVerifyText = context.l10n().click_to_use_passkey_verify;
        passkeyLoginText = context.l10n().click_to_use_passkey_verify;
      }); }
    }
  }

  void inputCompleted(value) {
    setState(() {
      MSXLoading.show(showBackground: true);
      _code = value;
      checkSendCode(_code ?? "");
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_invalidParameters) {
      return Scaffold(
        appBar: const MSXJCAppBar(title: ' '),
        body: Center(child: Text(context.l10n().auth_request_failed)),
      );
    }
    _updateCodeTitle();
    if ((_authFlow || _isAntiPhishingFlow) &&
        !ifLoginVerify &&
        currentVerify != null &&
        currentVerify?.validateItemType != MSXValidateItemType.passKey) {
      return _authCodePage();
    }
    if (_isGoogleAuthenticatorBinding &&
        !ifLoginVerify &&
        currentVerify?.validateItemType != MSXValidateItemType.passKey) {
      return _buildGoogleAuthenticatorSecurityView();
    }
    return Scaffold(
      appBar: const MSXJCAppBar(title: " "),
      body: Padding(
        padding: const EdgeInsets.only(left: 20, right: 20),
        child: ifLoginVerify == true
            ? _buildLoginVerifyView()
            : currentVerify?.validateItemType == MSXValidateItemType.passKey
                ? _buildPasskeyVerifyView()
                : _buildCodeVerifyView(),
      ),
    );
  }

  /// 绑定谷歌验证器的安全验证页面：邮箱说明、验证码操作和不可用入口。
  Widget _buildGoogleAuthenticatorSecurityView() {
    final isEmail = currentVerify?.validateItemType == MSXValidateItemType.email;
    final isMobile = currentVerify?.validateItemType == MSXValidateItemType.mobile;
    final active = !_verifying && !_sendingCode;
    final resendText = _status == MSXSendCodeStatus.countdown
        ? context.l10n().auth_code_remaining.format(['$_countdown'])
        : context.l10n().resend;

    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n().security_auth,
                style: context.cvColors().textFirst.s28W600,
              ),
              const SizedBox(height: 12),
              _buildVerificationHint(style: context.cvColors().textThird.s14W400),
              const SizedBox(height: 40),
              MSXAuthCodeForm(
                key: ValueKey(currentVerify?.validateItemType),
                enabled: active,
                showHelp: false,
                errorText: errorShow ? errorContent : null,
                onSubmit: checkSendCode,
                onChanged: (_) {
                  if (errorShow) {
                    setState(() => errorShow = false);
                  }
                },
                resendText: isEmail || isMobile ? resendText : null,
                onResend: (isEmail || isMobile) &&
                        _status != MSXSendCodeStatus.countdown
                    ? _onResendTap
                    : null,
                submitLabel: context.l10n().next_step,
              ),
              const SizedBox(height: 12),
              _buildSecurityUnavailableLink(),
            ],
          ),
        ),
      ),
    );
  }

  /// 更新验证码按钮文案
  void _updateCodeTitle() {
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
  }

  /// 登录验证场景：通行密钥登录视图，展示欢迎信息、通行密钥按钮及底部切换至其他验证方式入口
  Widget _buildLoginVerifyView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 主体区域：欢迎文案与通行密钥图形入口
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n().welcom_back, style: context.font28()),
              Text(widget.userName?.faSecuredAccount ?? '',
                  style: context.font28()),
              const SizedBox(height: 120),
              // 通行密钥验证按钮与文案
              InkWell(
                onTap: useFidoPasskey,
                child: Column(
                  children: [
                    Center(
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsx2faImgFidoAuth),
                        width: 63,
                        height: 63,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcIn),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        passkeyLoginText.isNullOrBlank
                            ? context.l10n().click_to_use_passkey_verify
                            : passkeyLoginText,
                        style: context.h2(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // 底部区域：切换至其他验证方式
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 32),
            child: InkWell(
              onTap: () => context.popHybrid(loginDoPwd),
              child: Text(
                context.l10n().use__other_method_verify,
                style: context.cvColors().textFirst.s14W400,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 通行密钥验证场景
  Widget _buildPasskeyVerifyView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 28),
              Text(context.l10n().security_auth, style: context.font28()),
              const SizedBox(height: 120),
              // 通行密钥验证按钮与文案
              InkWell(
                onTap: useFidoPasskey,
                child: Column(
                  children: [
                    Center(
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsx2faImgFidoAuth),
                        width: 63,
                        height: 63,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcIn),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        passkeyVerifyText.isNullOrBlank
                            ? context.l10n().click_to_use_passkey_verify
                            : passkeyVerifyText,
                        style: context.h2(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // 底部：使用其他方式验证
        if (data.faType != 2)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: InkWell(
                onTap: showOtherSecurity,
                child: Text(
                  context.l10n().use__other_method_verify,
                  style: context.cvColors().textFirst.s14W400,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 验证码输入场景：邮箱/手机/谷歌验证码
  Widget _buildCodeVerifyView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        // 标题：安全验证
        Text(context.l10n().security_auth,
            style: context.cvColors().textFirst.s28W600),
        const SizedBox(height: 10),
        // 提示文案：邮箱统一展示发送说明，手机和谷歌验证保留各自提示。
        _buildVerificationHint(style: context.cvColors().textSecond.s13W400),
        const SizedBox(height: 38),
        // 6位验证码输入框
        _buildCodeTextField(context),
        // 错误提示
        if (errorShow)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              errorContent,
              style: context
                  .font13()
                  .copyWith(color: context.cvColors().textError),
            ),
          ),
        const SizedBox(height: 16),
        // 重新发送 / 粘贴
        _buildResendAndPasteRow(),
        const SizedBox(height: 38),
        // 下一步按钮
        MSXCommonButton(
          context.l10n().next_step,
          height: 48,
          enable: _code?.length == 6,
          enableTextColor: context.cvColors().textInverseMain,
          disableTextColor: context.cvColors().textDisable,
          enableBackgroundColor: context.cvColors().bgInversePrimary,
          disableBackgroundColor: context.cvColors().bgDisable,
          borderRadius: 24,
          onTap: _onNextStepTap,
        ),
        const SizedBox(height: 16),
        // 安全验证不可用链接
        _buildSecurityUnavailableLink(),
      ],
    );
  }

  /// 根据验证方式统一渲染验证码提示，邮箱场景复用登录域的发送说明组件。
  Widget _buildVerificationHint({required TextStyle style}) {
    if (currentVerify?.validateItemType == MSXValidateItemType.email) {
      return MSXAuthEmailNotice(account: receiveAddress.faSecuredAccount);
    }
    return Text(_getVerifyHintText(), style: style);
  }

  /// 获取手机和谷歌验证码提示文案。
  String _getVerifyHintText() {
    if (currentVerify?.validateItemType == MSXValidateItemType.mobile) {
      return context
          .l10n()
          .tfa_input_phone_code_received
          .format([receiveAddress]);
    }
    return '${context.l10n().tfa_ga_code_label}'
        '${MSXUserInfoManager().isSubAccount() ? '(${context.l10n().account_main_account})' : ''}';
  }

  /// 重新发送和粘贴按钮行
  Widget _buildResendAndPasteRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 重新发送按钮
        if (currentVerify?.validateItemType == MSXValidateItemType.mobile ||
            currentVerify?.validateItemType == MSXValidateItemType.email)
          InkWell(
            onTap: _onResendTap,
            child: Row(
              children: [
                if (_status == MSXSendCodeStatus.countdown)
                  Text(
                    "${context.l10n().resend} ",
                    style: context.cvColors().textDisable.s14W400,
                  ),
                Text(
                  codetitle,
                  style: _status == MSXSendCodeStatus.countdown
                      ? context.cvColors().textDisable.s14W400
                      : context.cvColors().yellow.s14W400,
                ),
              ],
            ),
          ),
        const Spacer(),
        // 粘贴按钮
        InkWell(
          onTap: _onPaste,
          child: Text(
            context.l10n().paste,
            style: context.cvColors().yellow.s14W400,
          ),
        ),
      ],
    );
  }

  /// 安全验证不可用链接
  Widget _buildSecurityUnavailableLink() {
    return Center(
      child: Visibility(
        visible: !(MSXUserInfoManager().isSubAccount() ||
            widget.loginType == MSXLoginType.subAccount),
        child: InkWell(
          onTap: () {
            MSXSecurityCenterRouters.goResetFaItemMainPage(
              context,
              faCheckId: data.faCheckId,
            );
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 32),
            child: Text(
              context.l10n().tfa_security_unavailable,
              style: context
                  .cvColors()
                  .textFirst
                  .s14W400
                  .copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ),
      ),
    );
  }

  // 谷歌验证码不发码；邮箱首发/重发、帮助和更换邮箱分别对应设计中的入口。
  Widget _authCodePage() {
    final email = currentVerify?.validateItemType == MSXValidateItemType.email;
    final mobile = currentVerify?.validateItemType == MSXValidateItemType.mobile;
    final recovering = widget.faBizType == MSXFaBizType.forgetPassword;
    final active = !_verifying && !_sendingCode;
    final allowReset = !(MSXUserInfoManager().isSubAccount() ||
        widget.loginType == MSXLoginType.subAccount);
    final account = receiveAddress.faSecuredAccount;
    void help() => showMSXAuthHelp(
          context,
          authenticator: false,
          account: account,
          onReset: _isAntiPhishingFlow
              ? () => MSXSecurityCenterRouters.goResetFaItemMainPage(
                    context,
                    faCheckId: data.faCheckId,
                  )
              : () => MSXLoginRouters.startForgetPwdPage(context),
        );
    return Scaffold(backgroundColor: context.cvColors().bgFirst, appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(email ? context.l10n().auth_email_code_title : context.l10n().security_auth,
            style: context.cvColors().textFirst.s28W600),
          const SizedBox(height: 10),
          _buildVerificationHint(style: context.cvColors().textThird.s14W400),
          const SizedBox(height: 40),
          MSXAuthCodeForm(key: ValueKey(currentVerify?.validateItemType),
            submitKey: const ValueKey('auth-code-submit'), enabled: active, showHelp: false,
            errorText: errorShow ? errorContent : null, onSubmit: checkSendCode,
            onChanged: (_) { if (errorShow) setState(() => errorShow = false); },
            resendText: email || mobile ? (_status == MSXSendCodeStatus.countdown
              ? context.l10n().auth_code_remaining.format(['$_countdown']) : context.l10n().resend) : null,
            onResend: (email || mobile) && _status != MSXSendCodeStatus.countdown
                ? (_isAntiPhishingFlow
                    ? _onResendTap
                    : () => _onSendCode(ifNeedCaptcha: true))
                : null),
          const SizedBox(height: 12),
          // 帮助和更换邮箱操作区域：按上下文左侧对齐
          if (email && !recovering)
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                alignment: WrapAlignment.start,
                spacing: 10,
                children: [
                  MSXAuthTextLink(
                    context.l10n().auth_code_not_received,
                    key: const ValueKey('auth-email-help'),
                    underlined: false,
                    color: context.cvColors().textThird,
                    onTap: active ? help : null,
                  ),
                  if (!_isAntiPhishingFlow)
                    MSXAuthTextLink(
                      context.l10n().auth_change_email,
                      key: const ValueKey('auth-change-email'),
                      onTap: active
                          ? () => MSXLoginRouters.restartEmailLogin(context)
                          : null,
                    ),
                ],
              ),
            ),
          if (recovering)
            Align(
              alignment: Alignment.centerLeft,
              child: MSXAuthTextLink(
                context.l10n().auth_return_login,
                underlined: false,
                onTap: active
                    ? () => MSXLoginRouters.restartEmailLogin(context)
                    : null,
              ),
            ),
          // 安全验证页面展示“安全验证不可用？”重置入口（跳转重置安全项主页）；子账户或找回密码流程中不展示。
          if (!recovering && allowReset)
            Align(
              alignment: Alignment.centerLeft,
              child: MSXAuthTextLink(
                context.l10n().tfa_security_unavailable,
                key: const ValueKey('auth-security-unavailable'),
                onTap: active
                    ? () => MSXSecurityCenterRouters.goResetFaItemMainPage(
                        context,
                        faCheckId: data.faCheckId,
                      )
                    : null,
              ),
            ),
          if (data.faItems != null && data.faItems!.length > 1 && data.faType == 1)
            Align(alignment: Alignment.centerLeft, child: MSXAuthTextLink(context.l10n().auth_switch_method,
              key: const ValueKey('auth-switch-method'), onTap: active ? showOtherSecurity : null)),
        ]))));
  }

  /// 验证码输入框（传统安全验证流程）
  Widget _buildCodeTextField(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 1,
      child: MSXPinputExample(
        key: _myVerificationCode,
        errorColor: errorShow ? context.cvColors().textError : null,
        onCompleted: (value) {
          setState(() {
            _code = value;
          });
        },
        onChanage: (value) {
          setState(() {
            _code = value;
          });
        },
      ),
    );
  }

  /// 重新发送按钮点击
  void _onResendTap() {
    if (currentVerify?.validateItemType == MSXValidateItemType.email) {
      msgType = MSXSecurityMsgType.emil.value;
    } else if (currentVerify?.validateItemType == MSXValidateItemType.mobile) {
      msgType = MSXSecurityMsgType.sms.value;
    }
    if (_status != MSXSendCodeStatus.countdown) {
      _onSendCode(ifNeedCaptcha: true);
    } else {
      XCMToast.warning(context.l10n().tfa_min_no_send_code);
    }
  }

  /// 下一步按钮点击
  void _onNextStepTap() {
    if (_code != null && _code!.length == 6) {
      MSXLoading.show(showBackground: true);
      checkSendCode(_code!);
    }
  }
}
