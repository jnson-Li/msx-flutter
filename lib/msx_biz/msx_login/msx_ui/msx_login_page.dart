import 'dart:async';

import 'package:dartx/dartx_io.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';

import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_third_party_login_buttons.dart';

/// 登录页面
class MSXLoginPage extends StatefulWidget {
  const MSXLoginPage({super.key});

  @override
  MSXLoginPageState createState() => MSXLoginPageState();
}

class MSXLoginPageState extends State<MSXLoginPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _tabs = [];

  int _tabIndex = 0;

  late MSXSecurityCenterInputController _securityCenterInputUserController;
  late MSXSecurityCenterInputController _securityCenterInputPwdController;
  final FocusNode _userFocusNode = FocusNode();

  MSXCountry? _country;

  int _step = 1; //1显示下一步，2显示登录

  String? _loginUserText; //输入的用户名
  String? _loginPwdText; //输入的密码

  bool _touchMain = true;

  bool _loginUserCorrect = false; //输入的邮箱或手机是否正确

  final _securityCenterRepository = MSXSecurityCenterRepository();
  final _loginRepository = MSXLoginRepository();

  Completer<AnimationStatus>? tabAnimateToCompleter;

  final FocusNode _pwdFocusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    _tabs.clear();
    _tabs.add(context.l10n().login_tab_phone);
    _tabs.add(context.l10n().wallet_withdraw_email);
    return Scaffold(
      appBar: const MSXJCAppBar(
        title: '  ',
      ),
      body: _getBody(context),
    );
  }

  @override
  void dispose() {
    MSXDioWrapper.hasInLoginPage = false;
    MSXLoginRouters.hasInLoginPage = false;
    MSXGt4Utils().close();
    super.dispose();
  }

  void doLoginRequest({String? puzzleValidateString, bool needPwd = true}) {
    MSXLoading.show();
    _loginRepository
        .loginByFaBeforeCheck(
            isSubAccountLogin: _tabIndex == 2,
            countryCode: _country?.code,
            userName: _loginUserText,
            loginPwd: needPwd ? _loginPwdText : null,
            puzzleValidateString: puzzleValidateString)
        .then((value) {
      if (value == null) return;

      var ss = _country;
      var ss1 = _getLoginType();
      var ss2 = _loginUserText;
      MSXLoginFaModel()
          .setLoginFaModel(mCountry: ss, mLoginType: ss1, mLoginUser: ss2);

      if (value.faAuthItems().isEmpty) {
        getFaResult(faCheckId: value.faCheckId ?? '');
      } else {
        MSXLoading.dismiss();

        ///老用户登录时强制更换密码，否则不许登录
        if (value.needForceUpdatePwd == 1) {
          showBasicDialog(
            context: context,
            title: context.l10n().jc_reminder,
            content: context.l10n().old_user_change_pwd_hint,
            negativeText: context.l10n().cancel,
            positiveText: context.l10n().jc_sure,
            positiveOnPressed: () {
              context.popHybrid();
              value.faType = 2;
              MSXSecurityAuthenticationRouters()
                  .flutterPushToAuth(context,
                      faBizType: MSXFaBizType.oldUserChangePassword, model: value)
                  .then((value) {
                if (value == null) {
                  return;
                }
                context.popHybrid();
                MSXLoginRouters.startSetPwdPage(context, faResultId: value);
              });
            },
          );
        } else {
          //跳转到2fa验证页面
          MSXSecurityAuthenticationRouters()
              .flutterPushToAuth(context,
                  faBizType: MSXFaBizType.login,
                  model: value,
                  puzzleValidateString: puzzleValidateString,
                  ifCloseLastPage: true,
                  loginType: _getLoginType())
              .then((value) {});
        }
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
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

  void getFaResult({required String faCheckId}) {
    _securityCenterRepository
        .getFaResult(faBizType: MSXFaBizType.login.value, faCheckId: faCheckId)
        .then((value) {
      if (value != null) {
        login(context, faResultId: value);
      } else {
        MSXLoading.dismiss();
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  void getLoginUserCache() {

    final value = _loginRepository.getLoginUserCache();
    if (value?.loginType != null) {
      int index = _loginTypeToIndex(value?.loginType);
      if (index == 0) {
        if (value?.userName != null) {
          _securityCenterInputUserController.setInputValue(value?.userName);
          setState(() {
            _touchMain = true;
          });
        }
      } else {
        _tabController.animateTo(index);
      }
    }
    if (value?.userName != null) {
      _setUserInputValue(
          userName: value?.userName, loginType: value?.loginType);
    }
    if (value?.country != null) {
      _securityCenterInputUserController.setCountry(value?.country);
      setState(() {
        _touchMain = true;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _securityCenterInputUserController = MSXSecurityCenterInputController();
    _securityCenterInputPwdController = MSXSecurityCenterInputController();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _tabIndex = _tabController.index;
        _step = 1;
      });
      _securityCenterInputUserController.updateInputType(_getInputType());
      _securityCenterInputUserController.clear();
      if (_userFocusNode.hasFocus) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
    _tabController.animation?.addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          _tabController.indexIsChanging) {
        tabAnimateToCompleter?.complete(status);
      }
    });
    getLoginUserCache();
    MSXEventsTrackUtil.track(MSXLoginRegisterEvent.loginPageView.name);
  }

  void passkeysPreCheck() {
    _securityCenterRepository
        .passkeysPreCheck(
            data: MSXPasskeysPreCheckDTO(
                loginType: _getLoginType(),
                user: _loginUserText ?? '',
                countryCode: _getLoginType() == MSXLoginType.mobile
                    ? _country?.code
                    : null))
        .then((value) {
      MSXLoading.dismiss();
      if (value?.passkeyEnable == true) {
        var ss = _country;
        var ss1 = _getLoginType();
        var ss2 = _loginUserText;
        MSXLoginFaModel()
            .setLoginFaModel(mCountry: ss, mLoginType: ss1, mLoginUser: ss2);
        //跳转到通行密钥的验证页面
        MSXSecurityAuthenticationRouters.loginPasskeyPushToAuth(context,
                type: MSXValidateItemType.passKey,
                faCheckId: value?.faCheckId,
                userName: _loginUserText,
                faBizType: MSXFaBizType.login,
                ifCloseLastPage: true)
            .then((value) {
          if (value != null) {
            if (value == loginDoPwd) {
              //用户点击了使用密码登录
              setState(() {
                _step = 2;
              });
              _pwdFocusNode.requestFocus();
            }
          }
        });
      } else {
        setState(() {
          _step = 2;
        });
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  Widget _bottomWidget() {
    bool inputBool = (_loginUserText.isNotNullOrEmpty == true &&
            _loginUserCorrect &&
            _step == 1) ||
        (_loginPwdText.isNotNullOrEmpty == true && _step == 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Visibility(
            visible: _step == 2,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: MSXSecurityCenterInputWidget(
                controller: _securityCenterInputPwdController,
                inputType: MSXSecurityCenterInputType.password,
                hintText: context.l10n().please_enter_login_password,
                isNeedCheckPassword: false,
                focusNode: _pwdFocusNode,
                onChanged: (value) {
                  setState(() {
                    _loginPwdText = value;
                  });
                },
              ),
            )),
        Visibility(
            visible: _tabIndex != 2 && _step == 2,
            child: InkWell(
              onTap: () {
                MSXLoginRouters.startForgetPwdPage(context);
              },
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(context.l10n().login_not_password2,
                    style: context
                        .cvColors()
                        .textFirst
                        .s14W500
                        .copyWith(decoration: TextDecoration.underline)),
              ),
            )),
        const SizedBox(
          height: 32,
        ),
        MSXCommonButton(
          _step == 1 ? context.l10n().copytrade_next_step : context.l10n().login,
          enable: inputBool,
          onTap: () {
            _btnClicked();
          },
        ),
        const SizedBox(
          height: 16,
        ),
        Align(
          alignment: Alignment.center,
          child: EasyRichText(context.l10n().tfa_no_account_to_register,
              patternList: [
                EasyRichTextPattern(
                    targetString: context.l10n().tfa_limit_reg,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        MSXLoginRouters.startReplaceRegisterPage(context);
                      },
                    style: context.cvColors().textFirst.s14W500.copyWith(
                        decoration: TextDecoration.underline,
                        decorationStyle: TextDecorationStyle.solid,
                        decorationThickness: 1))
              ],
              defaultStyle: context.cvColors().textThird.s14W500),
        )
      ],
    );
  }
  ///  needPwd 是否需要登录密码
  void _forLogin({bool needPwd = true}) {
    MSXGt4Utils().verify((value) {
      doLoginRequest(puzzleValidateString: value, needPwd: needPwd);
    });
  }

  Future<Pair<String?, MSXFaAuthItemsModel?>?> _forNext(
      String? puzzleValidateString, String userName) async {
    MSXLoading.show();
    var model = await getFaCheckItem(
            faBizType: MSXFaBizType.oldUserChangePassword.value,
            userName: userName,
            countryCode: _tabIndex == 0 ? null : _country?.code,
            puzzleValidateString: puzzleValidateString)
        .onError((error, stackTrace) {
      MSXLoading.dismiss();
      return null;
    });
    MSXLoading.dismiss();

    if (model != null) {
      return Pair(puzzleValidateString, model);
    } else {
      return null;
    }
  }

  Widget _getBody(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _touchMain = true;
        });
      },
      child: Column(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              height: double.infinity,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _step == 1
                          ? context.l10n().login
                          : context.l10n().login_input_password,
                      style: context.cvColors().textFirst.s28W600,
                    ),
                    const SizedBox(
                      height: 24,
                    ),
                    SizedBox(
                      width: MediaQuery.of(context).size.width,
                      height: 36,
                      child: TabBar(
                        tabAlignment: TabAlignment.start,
                        controller: _tabController,
                        isScrollable: true,
                        indicator: const MSXJCCustomIndicator(),
                        labelColor: context.cvColors().textFirst,
                        unselectedLabelColor: context.cvColors().textThird,
                        labelPadding: const EdgeInsets.fromLTRB(0, 0, 20, 6),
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
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    MSXSecurityCenterInputWidget(
                      controller: _securityCenterInputUserController,
                      inputType: _getInputType(),
                      countryCodeBehavior: MSXUserBehavior.all,
                      onFocus: (value) {
                        if (!value) {
                          setState(() {
                            _touchMain = true;
                          });
                        }
                      },
                      focusNode: _userFocusNode,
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
            ),
          ),
          // _thirdLoginWidget()
        ],
      ),
    );
  }

  Widget _thirdLoginWidget() {
    final mediaQuery = MediaQuery.of(context);
    final isKeyboardVisible = mediaQuery.viewInsets.bottom > 0;
    return AnimatedSize(
      duration: const Duration(milliseconds: 50),
      curve: Curves.easeInOut,
      child: isKeyboardVisible
          ? SizedBox(height: mediaQuery.padding.bottom)
          : Padding(
        padding: EdgeInsets.only(bottom: mediaQuery.padding.bottom),
        child: MSXThirdPartyLoginButtons(
          title: context.l10n().third_login_countinue_with,
          onLoginSuccess: () {
            Navigator.of(context).pop();
          },
          onLoginError: (message) {
          },
        ),
      ),
    );
  }

  String _getInputHint(BuildContext context) {
    switch (_tabIndex) {
      case 0:
        return context.l10n().wallet_withdraw_phone_number;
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

  MSXLoginType _getLoginType() {
    switch (_tabIndex) {
      case 0:
        return MSXLoginType.mobile;
      case 1:
        return MSXLoginType.email;
      default:
        return MSXLoginType.subAccount;
    }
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
    switch (index) {
      case 0:
        return '$input@gmail.com';
      case 1:
        return '$input@163.com';
      case 2:
        return '$input@hotmail.com';
      case 3:
        return '$input@outlook.com';
      case 4:
        return '$input@qq.com';
      default:
        return '$input@yahoo.com';
    }
  }

  int _loginTypeToIndex(MSXLoginType? loginType) {
    switch (loginType) {
      case MSXLoginType.subAccount:
        return 2;
      case MSXLoginType.mobile:
        return 0;
      default:
        return 1;
    }
  }

  void _setUserInputValue({String? userName, MSXLoginType? loginType}) async {
    await (tabAnimateToCompleter ??= Completer()).future;
    tabAnimateToCompleter = null;
    if (_loginTypeToIndex(loginType) == _tabController.index) {
      _securityCenterInputUserController.setInputValue(userName);
      setState(() {
        _touchMain = true;
      });
    }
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
        itemCount: 6,
        shrinkWrap: true,
      ),
    );
  }
  ///登陆页面 按钮点击
  void _btnClicked(){
    bool inputBool = (_loginUserText.isNotNullOrEmpty == true &&
        _loginUserCorrect &&
        _step == 1) ||
        (_loginPwdText.isNotNullOrEmpty == true && _step == 2);
    if (!inputBool) {
      return;
    }
    if (_step == 1) {
      MSXLoading.show();
      _securityCenterRepository
          .getCheckPwd(
          countryCode: _country?.code,
          userName: _loginUserText ?? '')
          .then((value) {
        if (value) {
          /// 设置过密码
          //下一步的点击事件
          passkeysEnable().then((value) {
            if (value) {
              passkeysPreCheck();
            } else {
              MSXLoading.dismiss();
              setState(() {
                _step = 2;
              });
            }
          });
        } else {
          /// 直接登录
          _forLogin(needPwd: false);
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    } else if (_step == 2) {
      MSXLoading.show();
      _securityCenterRepository
          .getCheckPwd(
          countryCode: _country?.code,
          userName: _loginUserText ?? '')
          .then((value) {
        MSXLoading.dismiss();
        if (value) {
          _forLogin(needPwd: true);
        } else {
          /// 直接登录
          _forLogin(needPwd: false);
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }
}
