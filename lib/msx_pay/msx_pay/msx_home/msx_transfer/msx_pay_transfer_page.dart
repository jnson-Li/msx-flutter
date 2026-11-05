import 'dart:async';
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_enter_amount_page_args.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_cexpay_transfer_user_widget.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_cexpay_transfer_by_model.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_transfer/msx_pay_transfer_controller.dart';

class MSXPayTransferPage extends StatefulWidget {
  final String type;
  final MSXPayTransferByModel msxPayTransferByModel;

  const MSXPayTransferPage(this.msxPayTransferByModel, this.type, {Key? key})
      : super(key: key);

  @override
  State<MSXPayTransferPage> createState() => MSX_JuPayTransferPageState();
}

class MSX_JuPayTransferPageState extends State<MSXPayTransferPage>
    with TickerProviderStateMixin {
  late final MSXPayTransferController controller;
  late TabController _tabController;

  final List<String> _tabs = [];

  int _tabIndex = 0;

  late MSXpayTransferUserController _securityCenterInputUserController;
  late MSXpayTransferUserController _securityCenterInputPwdController;
  FocusNode _userFocusNode = FocusNode();

  MSXCountry? _country;

  int _step = 1; //1显示下一步，2显示登录

  String? _userText; //输入的用户名

  bool _touchMain = true;

  bool _loginUserCorrect = false; //输入的邮箱或手机是否正确

  Completer<AnimationStatus>? tabAnimateToCompleter;

  final FocusNode _pwdFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    controller = Get.put(MSXPayTransferController());
    _securityCenterInputUserController = MSXpayTransferUserController();
    _securityCenterInputPwdController = MSXpayTransferUserController();
    _tabController = TabController(length: 3, vsync: this);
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
  }

  String getInputHint(int index) {
    switch (index) {
      case 0:
        return context.l10n().msx_pay_enter_email;
      case 1:
        return context.l10n().msx_pay_enter_phone;
      case 2:
        return context.l10n().msx_pay_enter_userid;
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    _tabs.clear();
    _tabs.add(context.l10n().wallet_withdraw_email);
    _tabs.add(context.l10n().wallet_withdraw_phone_number);
    _tabs.add('UID');

    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().msx_pay_receiver_info,
        ),
        body: MSXPayCommonSafeAreaPadding(
          isSupportIOSBottomPadding: true,
          notLeftAndRightPadding: true,
          top: 0,
          child: GestureDetector(
              behavior: HitTestBehavior.translucent,
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() {
                _touchMain = true;
              });
            },
            child: Padding(
              padding: EdgeInsets.only(
                left: MSXUIConstants.commonPageMarginPro,
                right: MSXUIConstants.commonPageMarginPro,
                top: MSXUIConstants.px_40,
                bottom: kJCScreenUtil.sheetBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      final bool selected = _tabController.index == index;
                      return GestureDetector(
                        onTap: () => _tabController.animateTo(index),
                        child: AnimatedContainer(
                          height: MSXUIConstants.px_32,
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? context.cvColors().main
                                : context.cvColors().bgSecond,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _tabs[index],
                            style: selected
                                ? context.cvColors().white.s14W500
                                : context.cvColors().textFirst.s14W500,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(
                    height: 49,
                  ),
                  Stack(
                    children: [
                      MSXpayTransferUserWidget(
                        controller: _securityCenterInputUserController,
                        inputType: _getInputType(),
                        // title: _getTabIndexInputTitle(context),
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
                            _userText = value;
                            _touchMain = _userText?.isEmpty == true;
                          });
                        },
                        hintText: _getInputHint(context),
                      ),
                      Visibility(
                          visible: _userText?.isNotEmpty == true &&
                              _tabIndex == 0 &&
                              !_touchMain,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 130.0),
                            child: _stackList(),
                          ))
                    ],
                  ),
                  const Spacer(),
                  _bottomWidget(),
                ],
              ),
            ),
          ),
        ));
  }

  Widget _bottomWidget() {
    bool inputBool =
        (_userText.isNotNullOrEmpty == true && _loginUserCorrect && _step == 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Visibility(
            visible: _step == 2,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: MSXpayTransferUserWidget(
                controller: _securityCenterInputPwdController,
                inputType: MSXSecurityCenterInputType.password,
                hintText: context.l10n().please_enter_login_password,
                isNeedCheckPassword: false,
                focusNode: _pwdFocusNode,
                onChanged: (value) {
                  setState(() {});
                },
              ),
            )),
        Visibility(
            visible: _tabIndex != 2 && _step == 2,
            child: InkWell(
              onTap: () {
                // MSXLoginRouters.startForgetPwdPage(context);
                // FirebaseAnalyticsUtil.logEvent(
                //     FireBaseEnum.APP_Login_Forget_click);
              },
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(context.l10n().login_not_password2,
                    style: context
                        .h4()
                        .copyWith(color: context.cvColors().textSecond)),
              ),
            )),
        MSXCommonButton(
          context.l10n().copytrade_next_step,
          enableTextColor: context.cvColors().white,
          enable: inputBool,
          enableBackgroundColor: context.cvColors().main,
          height: 52,
          onTap: () {
            _PatmentNextStop();
          },
        )
      ],
    );
  }

  void _PatmentNextStop() async {
    bool inputBool = (_userText?.isNotNullOrEmpty == true && _loginUserCorrect);
    if (!inputBool) {
      return;
    }
    var countryCode = _country?.code;
    if (_getInputType() == MSXSecurityCenterInputType.uid) {
      countryCode = null;
    }

    final userInfo =
        await controller.checkUserInfo(countryCode, _userText ?? '', null);
    if (userInfo?.nickName != null) {
      final tmp = (_tabIndex + 1).clamp(1, 3);
      MSXPayEnterAmountPageArgs? arg;

      if (widget.type == MSX_PAY_TRANSFER_TYPE_HOME) {
        widget.msxPayTransferByModel.setRecipientType(tmp);
        arg = MSXPayEnterAmountPageArgs(
            transferBy: widget.msxPayTransferByModel,
            fromType: MSXPayEnterAmountFromType.home,
            userInfo: userInfo);
      } else {
        arg = MSXPayEnterAmountPageArgs(
            transferBy: widget.msxPayTransferByModel,
            fromType: MSXPayEnterAmountFromType.transfer,
            userInfo: userInfo);
      }
      context.push(MSXPayRouterManifest.MSXPayConfirmPayment, extra: arg);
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
          var title = _getTipList(index, _userText);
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

  String _getInputHint(BuildContext context) {
    switch (_tabIndex) {
      case 0:
        return context.l10n().email_address;
      case 1:
        return context.l10n().wallet_withdraw_phone_number;
      case 2:
        return 'UID';
      default:
        return context.l10n().input_user_name;
    }
  }

  MSXSecurityCenterInputType _getInputType() {
    switch (_tabIndex) {
      case 0:
        return MSXSecurityCenterInputType.email;
      case 1:
        return MSXSecurityCenterInputType.mobile;
      case 2:
        // return MSXSecurityCenterInputType.normal;
        return MSXSecurityCenterInputType.uid;
      default:
        return MSXSecurityCenterInputType.normal;
    }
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
}
