import 'package:dartx/dartx_io.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_shared/msx_components/msx_tab_bar/msx_custom_tab_bar.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

class MSXWalletsAddAddressInnerPage extends ConsumerStatefulWidget {
  const MSXWalletsAddAddressInnerPage(
      this.accountType, this.userAreaCode, this.address,
      {super.key, this.accountChecker});

  final String? accountType;
  final String? userAreaCode;
  final String? address;

  /// 收款账号校验接口，默认走 [MSXWithdrawRepository.checkUserInfo]
  final Future<MSXUserInfoModel?> Function(
      String? countryCode, String name, ApiErrorHandler handle)? accountChecker;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WalletsAddAddressInnerPage();
  }
}

class MSX_WalletsAddAddressInnerPage
    extends ConsumerState<MSXWalletsAddAddressInnerPage> {
  static const String _accountDebounceTag = 'innerTextOnChange';

  // 临时隐藏手机号提现入口，恢复时改回 MSXWalletsWithdrawAccountType.values
  final List<MSXWalletsWithdrawAccountType> accountTypeList = [
    // MSXWalletsWithdrawAccountType.phone,
    MSXWalletsWithdrawAccountType.email,
    MSXWalletsWithdrawAccountType.userID,
  ];

  ///账户输入框
  TextEditingController inputAccountC = TextEditingController();

  ///选择账号类型
  MSXWalletsWithdrawAccountType selectAccountType =
      MSXWalletsWithdrawAccountType.email;

  ///账号错误提示
  String? accountErrorText;

  ///用户国家
  String? userAreaCode;

  String? userID;

  ///已通过后端校验的账号，与输入框内容一致时才允许提交
  String? verifiedAccount;

  bool addWhiteList = false;

  String? remarkErrorText;

  ///备注输入框
  TextEditingController remarkAddressC = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().wallet_add_withdraw_coin_title,
        ),
        body: SafeArea(
          bottom: true,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(left: 16, right: 16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: getInnerWithdraw(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 16),
                child: _addButton(),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    if (widget.userAreaCode == null) {
      getUserInfo();
    } else {
      userAreaCode = widget.userAreaCode;
    }
    if (widget.accountType != null) {
      selectAccountType = MSXWalletsWithdrawAccountTypeExtension.getType(
          widget.accountType!.toInt());
    }
    if (widget.address != null) {
      inputAccountC.text = widget.address!;
      checkUserInfo(inputAccountC.text);
    }
  }

  void getUserInfo() {
    MSXUserInfoManager().getUserInfoFromApi().then((value) {
      setState(() {
        int? cid = value?.regCountryId;
        if (value?.kycAuthCountryId != null) {
          cid = value?.kycAuthCountryId;
        }
        MSXCountryCacheManager()
            .getCountryInfo(behavior: MSXUserBehavior.all)
            .then((countrys) {
          if (countrys != null) {
            userAreaCode = countrys.countryList
                    ?.firstOrNullWhere((element) => element.id == cid)
                    ?.code ??
                '';
          }
        });
      });
    });
  }

  @override
  void dispose() {
    EasyDebounce.cancel(_accountDebounceTag);
    super.dispose();
  }

  Widget _addButton() {
    return Column(
      children: [
        Row(children: [
          MSXCheckboxView(
            paddingTop: 0,
            size: 14,
            value: addWhiteList,
            title: "",
            textStyle: context.h5().copyWith(
                color: context.cvColors().textDisable,
                fontWeight: FontWeight.w500),
            onChanged: (value) {
              setState(() {
                addWhiteList = value ?? false;
              });
            },
          ),
          InkWell(
            onTap: () {
              setState(() {
                addWhiteList = !addWhiteList;
              });
            },
            child: _getCheckBoxText(
                context.l10n().wallet_withdraw_whitelist_address_remind),
          ),
        ]),
        const SizedBox(
          height: 10,
        ),
        MSXCommonButton(
          context.l10n().wallet_add_adress,
          enableBackgroundColor: context.cvColors().btnPrimary,
          enableTextColor: context.cvColors().btnTextPrimary,
          borderRadius: 9999,
          enable: checkValueEnable(),
          onTap: () {
            if (!checkValueEnable()) return;
            if (addWhiteList) {
              getFaCheckItem(
                      faBizType: MSXFaBizType.innerSaveWhiteListAddress.value,
                      faCheckId: null,
                      userName: null)
                  .then((value) {
                // String? area =
                //     selectAccountType == MSXWalletsWithdrawAccountType.phone
                //         ? userAreaCode
                //         : null;
                MSXWithdrawDto dto = MSXWithdrawDto();
                dto.address = inputAccountC.text;
                // if (area.isNotNullOrBlank) {
                //   dto.countryCode = area;
                // }
                MSXSecurityAuthenticationRouters()
                    .flutterPushToAuth(context,
                        faBizType: MSXFaBizType.innerSaveWhiteListAddress,
                        model: value,
                        puzzleValidateString: "",
                        withdrawData: dto)
                    .then((faResultId) {
                  if (faResultId != null && faResultId.isNotNullOrBlank) {
                    twoFAResultReturned(null,
                        MSXWalletsConst.innerSaveWhiteListAddress, faResultId);
                  }
                });
              });
            } else {
              twoFAResultReturned(
                  null, MSXWalletsConst.innerSaveWhiteListAddress, "");
            }
          }
        ),
      ],
    );
  }

  bool checkValueEnable() {
    bool can = true;
    if (inputAccountC.text.isEmpty ||
        accountErrorText != null ||
        verifiedAccount != inputAccountC.text) {
      can = false;
    }

    return can;
  }

  Widget _getCheckBoxText(String text) {
    return SizedBox(
      width: MediaQuery.of(context).size.width - 52, // 调整宽度
      child: Text(
        text,
        style: context.h5().copyWith(
              color: context.cvColors().textDisable,
              fontWeight: FontWeight.w500,
            ),
        softWrap: true,
        overflow: TextOverflow.visible,
      ),
    );
  }

  Widget getInnerWithdraw() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 20,
        ),
        _buildNewAccountTypeSelect(),
        const SizedBox(
          height: 20,
        ),
        _getAccountInput(),
        const SizedBox(
          height: 20,
        ),
        _getAddressRemark(),
      ],
    );
  }

  Widget _getAddressRemark() {
    return MSXWalletsWithdrawInput(
      title: context.l10n().wallet_add_address_memo_title,
      content: null,
      placeHold: context.l10n().wallet_withdraw_remark,
      error: remarkErrorText,
      textController: remarkAddressC,
      onChanged: (value) {
        // if (value.isEmpty) {
        //   remarkErrorText = '请填写备注';
        // } else {
        //   remarkErrorText = null;
        // }
        // setState(() {});
      },
      onSubmitted: (value) {},
    );
  }

  Widget _getAccountInput() {
    return MSXWalletsWithdrawInput(
      title: selectAccountType.name(context),
      content: null,
      placeHold: selectAccountType.placeHold(context),
      textController: inputAccountC,
      // inputType: selectAccountType == MSXWalletsWithdrawAccountType.phone
      //     ? TextInputType.number
      //     : null,
      error: accountErrorText,
      // leftActionWidget: selectAccountType == MSXWalletsWithdrawAccountType.phone
      //     ? InkWell(
      //         onTap: () async {
      //           String? code =
      //               await context.push(MSXWalletsRouters.withdrawArea());
      //           setState(() {
      //             userAreaCode = code;
      //             if (inputAccountC.text.isNotEmpty) {
      //               checkUserInfo(inputAccountC.text);
      //             }
      //           });
      //         },
      //         child: Row(
      //           children: [
      //             Text('+$userAreaCode'),
      //             const SizedBox(
      //               width: 5,
      //             ),
      //             SvgPicture.asset(
      //               context.asset(
      //                   MsximageAsset.assetSvgMsxIconsSpotFundsHistoryArrow),
      //               width: 8,
      //               height: 6,
      //             ),
      //             const SizedBox(
      //               width: 5,
      //             ),
      //             Container(
      //               width: 1,
      //               height: 13,
      //               color: context.cvColors().blackWhiteA20,
      //             ),
      //             const SizedBox(
      //               width: 8,
      //             )
      //           ],
      //         ),
      //       )
      //     : null,
      onSubmitted: (value) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onChanged: (value) {
        // FocusManager.instance.primaryFocus?.unfocus();
        // 输入变化后旧的校验结果立即失效，等待新一轮校验期间按钮不可点
        setState(() {
          verifiedAccount = null;
        });
        EasyDebounce.debounce(
            _accountDebounceTag, const Duration(milliseconds: 500), () {
          checkUserInfo(value);
        });
      },
    );
  }

  /// 检测用户ID
  checkUserInfo(String name) async {
    if (name.isEmpty) {
      setState(() {
        accountErrorText = selectAccountType.placeHold(context);
      });
      return;
    }
    if (!selectAccountType.regExp().hasMatch(name)) {
      setState(() {
        accountErrorText = selectAccountType.regularWarning(context);
      });
    } else {
      // 手机号类型已移除，内部转账不再传国家区号
      String? countryCode;

      final checker =
          widget.accountChecker ?? MSXWithdrawRepository().checkUserInfo;
      // 校验期间用户可能已修改输入，过期的结果不能覆盖当前输入的状态
      MSXUserInfoModel? userInfoModel = await checker(countryCode, name, (e) {
        if (mounted && name == inputAccountC.text) {
          handleAccountError(e);
        }
        return true;
      });
      if (!mounted || name != inputAccountC.text) return;

      userID = userInfoModel?.userId.toString();
      setState(() {
        verifiedAccount = name;
        accountErrorText = null;
      });
    }
  }

  void handleAccountError(MSXJCBizError e) async {
    List<String> ma = e.ma.map((e) => e.toString()).toList();
    var value = MSXLocalizationUtils.getString(context,e.mc);
    setState(() {
      accountErrorText = value;
    });
  }
  Widget _buildNewAccountTypeSelect() {
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context
                .l10n()
                .wallet_withdraw_account_type,
            style: context.font14().copyWith(color: context
                .cvColors()
                .textFirst),
          ),
          const SizedBox(height: 12),
          MSXCustomTabBar(
            defaultSelectedIndex: accountTypeList.indexOf(selectAccountType),
            titleList: accountTypeList.map((e) => e.name(context)).toList(),
            tabValueChanged: (index) {
              EasyDebounce.cancel(_accountDebounceTag);
              setState(() {
                selectAccountType =  accountTypeList[index];;
                inputAccountC.text = '';
                accountErrorText = null;
                verifiedAccount = null;
              });
            },
          ),
        ]
    );
  }

  void twoFAResultReturned(
      String? hostUUID, String twoFABizID, String faResultId) {
    String isWhiteList = addWhiteList ? '1' : '0';
    String name = remarkAddressC.text;
    // 手机号类型已移除，内部转账不再传国家区号
    String? area;

    MSXLoading.show();
    MSXWithdrawRepository()
        .addInnerAddress(selectAccountType.httpValue(), inputAccountC.text,
            area, faResultId, isWhiteList, name)
        .then((value) {
      if (widget.accountType != null) {
        MSXLoading.dismiss();
        context.pop("1");
        Future.delayed(
          const Duration(seconds: 1),
        ).then((value) {
          XCMToast.success(context.l10n().withdraw_add_success);
        });
      } else {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().withdraw_add_success);
        context.pop("1");
      }
    }, onError: (error) {});
  }
}
