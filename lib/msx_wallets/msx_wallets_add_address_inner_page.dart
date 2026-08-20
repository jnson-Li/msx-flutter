import 'package:dartx/dartx_io.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_recharge_title.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_shared/msx_components/msx_tab_bar/msx_custom_tab_bar.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsAddAddressInnerPage extends ConsumerStatefulWidget {
  const MSXWalletsAddAddressInnerPage(
      this.accountType, this.userAreaCode, this.address,
      {super.key});

  final String? accountType;
  final String? userAreaCode;
  final String? address;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WalletsAddAddressInnerPage();
  }
}

class MSX_WalletsAddAddressInnerPage
    extends ConsumerState<MSXWalletsAddAddressInnerPage> {

  final List<MSXWalletsWithdrawAccountType> accountTypeList = MSXWalletsWithdrawAccountType.values;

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
          onTap: () {
            if (addWhiteList) {
              getFaCheckItem(
                      faBizType: MSXFaBizType.innerSaveWhiteListAddress.value,
                      faCheckId: null,
                      userName: null)
                  .then((value) {
                String? area =
                    selectAccountType == MSXWalletsWithdrawAccountType.phone
                        ? userAreaCode
                        : null;
                MSXWithdrawDto dto = MSXWithdrawDto();
                dto.address = inputAccountC.text;
                if (area.isNotNullOrBlank) {
                  dto.countryCode = area;
                }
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
    if (inputAccountC.text.isEmpty || accountErrorText != null) {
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
      inputType: selectAccountType == MSXWalletsWithdrawAccountType.phone
          ? TextInputType.number
          : null,
      error: accountErrorText,
      leftActionWidget: selectAccountType == MSXWalletsWithdrawAccountType.phone
          ? InkWell(
              onTap: () async {
                String? code =
                    await context.push(MSXWalletsRouters.withdrawArea());
                setState(() {
                  userAreaCode = code;
                  if (inputAccountC.text.isNotEmpty) {
                    checkUserInfo(inputAccountC.text);
                  }
                });
              },
              child: Row(
                children: [
                  Text('+$userAreaCode'),
                  const SizedBox(
                    width: 5,
                  ),
                  SvgPicture.asset(
                    context.asset(
                        MsximageAsset.assetSvgMsxIconsSpotFundsHistoryArrow),
                    width: 8,
                    height: 6,
                  ),
                  const SizedBox(
                    width: 5,
                  ),
                  Container(
                    width: 1,
                    height: 13,
                    color: context.cvColors().blackWhiteA20,
                  ),
                  const SizedBox(
                    width: 8,
                  )
                ],
              ),
            )
          : null,
      onSubmitted: (value) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onChanged: (value) {
        // FocusManager.instance.primaryFocus?.unfocus();
        EasyDebounce.debounce(
            "innerTextOnChange", const Duration(milliseconds: 500), () {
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
      String? countryCode =
          selectAccountType == MSXWalletsWithdrawAccountType.phone
              ? userAreaCode
              : null;

      MSXUserInfoModel? userInfoModel =
          await MSXWithdrawRepository().checkUserInfo(countryCode, name, (e) {
        handleAccountError(e);
        return true;
      });

      userID = userInfoModel?.userId.toString();
      setState(() {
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
              setState(() {
                selectAccountType =  accountTypeList[index];;
                inputAccountC.text = '';
                accountErrorText = null;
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
    String? area = selectAccountType == MSXWalletsWithdrawAccountType.phone
        ? userAreaCode
        : null;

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
