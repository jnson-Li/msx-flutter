import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';

class MSXForgetPwdPage extends StatefulWidget {
  const MSXForgetPwdPage({super.key});

  @override
  State<MSXForgetPwdPage> createState() => MSX_ForgetPwdPageState();
}

class MSX_ForgetPwdPageState extends State<MSXForgetPwdPage>
    with SingleTickerProviderStateMixin {
  String? _userText; //输入的用户名

  bool _touchMain = true;

  late TabController _tabController;
  final List<String> _tabs = [];

  late MSXSecurityCenterInputController _securityCenterInputUserController;
  int _tabIndex = 0;
  MSXCountry? _country;

  bool _loginUserCorrect = false; //输入的邮箱或手机是否正确

  final FocusNode _userFocusNode = FocusNode();
  @override
  Widget build(BuildContext context) {
    _tabs.clear();
    _tabs.add(context.l10n().wallet_withdraw_phone_number);
    _tabs.add(context.l10n().wallet_withdraw_email);
    return Scaffold(
      appBar: MSXJCAppBar(),
      body: _getBody(),
    );
  }

  @override
  void dispose() {
    MSXGt4Utils().close();
    super.dispose();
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

  @override
  void initState() {
    super.initState();
    _securityCenterInputUserController = MSXSecurityCenterInputController();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _tabIndex = _tabController.index;
      });
      _loginUserCorrect = false;
      _securityCenterInputUserController.updateInputType(_getInputType());
      _securityCenterInputUserController.clear();
      if (_userFocusNode.hasFocus) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
  }

  Widget _bottomWidget() {
    bool inputBool = _userText.isNotNullOrEmpty == true && _loginUserCorrect;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 24,
        ),
        MSXCommonButton(
          context.l10n().copytrade_next_step,
          onTap: _btnOnTap,
          enable: inputBool,
        ),
      ],
    );
  }
  void _btnOnTap(){
    if (_userText?.isNotEmpty == true && _loginUserCorrect) {
      MSXGt4Utils().verify((puzzleValidateString) {
        _forNext(puzzleValidateString).then((value) {
          if (value == null) {
            return;
          }
          MSXSecurityAuthenticationRouters()
              .flutterPushToAuth(context,
              faBizType: MSXFaBizType.forgetPassword,
              model: value.second,
              puzzleValidateString: value.first)
              .then((value) {
            if (value == null) {
              return;
            }
            context.popHybrid();
            MSXLoginRouters.startSetPwdPage(context, faResultId: value);
          });
        });
      });
    }
  }
  Future<Pair<String?, MSXFaAuthItemsModel?>?> _forNext(
      String? puzzleValidateString) async {
    MSXLoading.show();
    var model = await getFaCheckItem(
            faBizType: MSXFaBizType.forgetPassword.value,
            userName: _userText,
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

  Widget _getBody() {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() {
          _touchMain = true;
        });
      },
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              height: 8,
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              margin: EdgeInsets.only(left: 16, right: 16, top: 0, bottom: 24),
              decoration: BoxDecoration(
                color: context.cvColors().bgOrange,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SvgPicture.asset(
                    context.assetNoDark(MsximageAsset.assetSvgMsxSecurityResetpwdTip),
                  ),
                  SizedBox(
                    width: 8,
                  ),
                  Expanded(
                    child: Text(context.l10n().tfa_change_safe_tip,
                        style: context
                            .cvColors()
                            .textFirst
                            .s14W400
                            .copyWith(height: 1.5),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        )),
                  )
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                context.l10n().login_register_reset_pwd,
                style: context.cvColors().textFirst.s28W600,
              ),
            ),
            SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: MediaQuery.of(context).size.width,
                    height: 36,
                    child: TabBar(
                      tabAlignment: TabAlignment.start,
                      controller: _tabController,
                      isScrollable: true,
                      indicator: MSXJCCustomIndicator(),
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
                    focusNode: _userFocusNode,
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
                  Stack(
                    children: [
                      _bottomWidget(),
                      Visibility(
                          visible: _userText?.isNotEmpty == true &&
                              _tabIndex == 1 &&
                              !_touchMain,
                          child: _stackList()),
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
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
}
