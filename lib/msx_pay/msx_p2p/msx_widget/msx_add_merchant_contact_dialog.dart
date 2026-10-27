import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';

typedef AddMerchantContactCallback = void Function(String value, bool isTg);

void showAddMerchantContactSheet(BuildContext context, String? defaultUserEmail,
    AddMerchantContactCallback onCompleted) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (_) => MSXAddMerchantContactSheet(
      defaultUserEmail: defaultUserEmail,
      onCompleted: onCompleted,
    ),
  );
}

class MSXAddMerchantContactSheet extends StatefulWidget {
  final AddMerchantContactCallback? onCompleted;
  final String? defaultUserEmail;

  const MSXAddMerchantContactSheet(
      {Key? key, this.defaultUserEmail, this.onCompleted})
      : super(key: key);

  @override
  State<MSXAddMerchantContactSheet> createState() =>
      MSX_AddMerchantContactSheetState();
}

class MSX_AddMerchantContactSheetState extends State<MSXAddMerchantContactSheet>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = [];
  int _tabIndex = 0;
  late MSXSecurityCenterInputController _securityCenterInputUserController;
  FocusNode _userFocusNode = FocusNode();
  Completer<AnimationStatus>? tabAnimateToCompleter;
  bool _touchMain = true;
  String? _userText;

  @override
  void dispose() {
    _userFocusNode.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _securityCenterInputUserController = MSXSecurityCenterInputController();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _tabIndex = _tabController.index;
      });
      _securityCenterInputUserController.updateInputType(_getInputType());
      _securityCenterInputUserController.clear();
      //自动带入默认邮箱
      if (_userText.isEmptyOrNull &&
          _tabIndex == 1 &&
          widget.defaultUserEmail.isNotNullOrEmpty) {
        _securityCenterInputUserController
            .setInputValue(widget.defaultUserEmail);
        _userText = widget.defaultUserEmail;
      }

      if (!_userFocusNode.hasFocus) {
        FocusScope.of(context).requestFocus(_userFocusNode);
      }

      // if (_userFocusNode.hasFocus) {
      //   FocusManager.instance.primaryFocus?.unfocus();
      // }
      // if (_userText == null) {
      //   _securityCenterInputUserController
      // }
    });
    _tabController.animation?.addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          _tabController.indexIsChanging) {
        tabAnimateToCompleter?.complete(status);
      }
    });

    // 页面渲染完成后请求焦点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_userFocusNode);
    });
  }

  @override
  Widget build(BuildContext context) {
    _tabs.clear();
    _tabs.add(context.l10n().c2c_telegram);
    _tabs.add(context.l10n().wallet_withdraw_email);

    return DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: Scaffold(
                  resizeToAvoidBottomInset: true, // 实现自动避让键盘
                  body: Container(
                    decoration: BoxDecoration(
                      color: context.cvColors().bgFirst,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    padding: const EdgeInsets.only(
                        left: 16,
                        right: 16, // 键盘高度
                        bottom: 34),
                    child: Column(
                      // controller: scrollController,
                      children: [
                        const SizedBox(height: 6),
                        Center(
                          child: Container(
                            height: 3,
                            width: 31,
                            decoration: BoxDecoration(
                              color: context.cvColors().borderSubtle,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                              context.l10n().c2c_please_add_contact_information,
                              style: context.cvColors().textFirst.s18W600),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: MSXUIConstants.px_40,
                          width: double.infinity,
                          padding: const EdgeInsets.all(MSXUIConstants.px_3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: context.cvColors().bgSecond,
                          ),
                          child: TabBar(
                            tabAlignment: TabAlignment.fill,
                            padding: EdgeInsets.zero,
                            labelStyle: context.cvColors().textFirst.s14W500,
                            unselectedLabelStyle:
                                context.cvColors().textThird.s14W500,
                            indicatorWeight: 2,
                            isScrollable: false,
                            controller: _tabController,
                            indicator: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                color: context.cvColors().bgFirst),
                            labelPadding: EdgeInsets.zero,
                            tabs: _tabs.map((e) {
                              return Tab(
                                child: Container(
                                  height: 32,
                                  alignment: Alignment.center,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(e),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(
                          height: 12,
                        ),
                        MSXSecurityCenterInputWidget(
                          controller: _securityCenterInputUserController,
                          inputType: _getInputType(),
                          text: _tabIndex == 1 ? widget.defaultUserEmail : null,
                          countryCodeBehavior: MSXUserBehavior.all,
                          onFocus: (value) {
                            if (!value) {
                              setState(() {
                                _touchMain = true;
                              });
                            }
                          },
                          focusNode: _userFocusNode,
                          onEnable: (value) {},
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
                            Visibility(
                                visible: _userText?.isNotEmpty == true &&
                                    _tabIndex == 1 &&
                                    !_touchMain &&
                                    _userText != widget.defaultUserEmail,
                                child: _stackList()),
                          ],
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
                          child: InkWell(
                            onTap: () async {
                              bool inputBool =
                                  (_userText?.isNotNullOrEmpty == true);
                              if (!inputBool) {
                                return;
                              }
                              widget.onCompleted
                                  ?.call(_userText!, _tabIndex == 0);
                              context.pop();
                            },
                            child: Container(
                              alignment: Alignment.center,
                              height: 48,
                              decoration: BoxDecoration(
                                  color: _userText.isNotNullOrEmpty == true
                                      ? context.cvColors().bgInversePrimary
                                      : context.cvColors().bgDisable,
                                  borderRadius: BorderRadius.circular(24)),
                              child: Text(
                                context.l10n().confirm,
                                style: _userText.isNotNullOrEmpty == true
                                    ? context
                                        .cvColors()
                                        .textInverseMain
                                        .s16W500
                                    : context.cvColors().textDisable.s16W500,
                              ),
                            ),
                          ),
                        )
                      ],
                    ),
                  )));
        });
  }

  Widget _stackList() {
    final tips = _getEmailSuggestions(_userText);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      margin: const EdgeInsets.only(top: 4),
      height: 150,
      decoration: getDecoration(),
      child: ListView.builder(
        itemCount: tips.length,
        shrinkWrap: true,
        itemBuilder: (context, index) {
          final tip = tips[index];
          return InkWell(
            onTap: () {
              _securityCenterInputUserController.setInputValue(tip.full);
              _touchMain = true;
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Text(
                    '${tip.name}',
                    style: context.cvColors().textThird.s14W500,
                  ),
                  Text(
                    '@${tip.domain}',
                    style: context.cvColors().textFirst.s14W500,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<MSXEmailSuggestion> _getEmailSuggestions(String? inputValue) {
    final name = (inputValue ?? '').split('@').first;
    const domains = [
      'gmail.com',
      '163.com',
      'hotmail.com',
      'outlook.com',
      'qq.com',
      'yahoo.com',
    ];
    return domains.map((d) {
      return MSXEmailSuggestion(
        full: '$name@$d',
        name: name,
        domain: d,
      );
    }).toList();
  }

  String _getInputHint(BuildContext context) {
    switch (_tabIndex) {
      case 0:
        return context.l10n().c2c_please_telegram_account;
      case 1:
        return context.l10n().toast_input_email;
      default:
        return '';
    }
  }

  MSXSecurityCenterInputType _getInputType() {
    switch (_tabIndex) {
      case 0:
        return MSXSecurityCenterInputType.email;
      case 1:
        return MSXSecurityCenterInputType.email;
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
}

class MSXEmailSuggestion {
  final String full; // 完整的邮箱
  final String name; // @ 前面的部分
  final String domain; // @ 后面的部分

  MSXEmailSuggestion({
    required this.full,
    required this.name,
    required this.domain,
  });
}
