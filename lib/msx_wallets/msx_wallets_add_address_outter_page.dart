import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_currency_chain_list.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_recharge_title.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_comm_tip_text.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsAddOutterAddressPage extends StatefulWidget {
  final String coin;
  final String? chainId;
  final String? address;

  const MSXWalletsAddOutterAddressPage(
      {super.key, required this.coin, this.chainId, this.address});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsAddOutterAddressPage();
  }
}

class MSX_WalletsAddOutterAddressPage extends State<MSXWalletsAddOutterAddressPage> {
  ///当前选择的链
  MSXWalletsChainInfoModel? selectChain;

  ///当前选择币种
  MSXCurrencyConfig? selectCoin;

  /// 地址输入错误信息
  String? addressErrorText;

  String? remarkErrorText;

  ///地址输入框
  TextEditingController inputAddressC = TextEditingController();

  ///备注输入框
  TextEditingController remarkAddressC = TextEditingController();

  ///memo输入框
  TextEditingController inputMemoC = TextEditingController();

  ///当前币种链的集合
  List<MSXWalletsChainInfoModel> chainList = [];
  String _coin = '';

  bool addWhiteList = false;

  /// 选择通用地址
  bool chooseGenericAddress = false;

  ///当前选择币种

  @override
  void initState() {
    super.initState();

    _coin = widget.coin;
    if (widget.address != null) {
      inputAddressC.text = widget.address ?? '';
      _setInitData();
    } else {
      _getCoinListAndChain();
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().wallet_add_withdraw_coin_title,
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        child: SafeArea(
          bottom: true,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(left: 16, right: 16),
                  child: Column(
                    children: [getOutterAddress()],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 16),
                child: _addButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool checkValueEnable() {
    bool can = true;

    if (inputAddressC.text.isEmpty || addressErrorText != null) {
      can = false;
    }
    if (selectChain == null) {
      can = false;
    }

    return can;
  }

  Widget _addButton() {
    return Column(
      children: [
        Row(children: [
          MSXCheckboxView(
            size: 14,
            paddingTop: 0,
            value: addWhiteList,
            title: '',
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
          onTap: (){
            _addAddressBtnClick();
          },
          enable: checkValueEnable(),
        )
      ],
    );
  }
  void _addAddressBtnClick(){
    if (!checkValueEnable()) return;
    if (addWhiteList) {
      getFaCheckItem(
          faBizType: MSXFaBizType.innerSaveWhiteListAddress.value,
          faCheckId: null,
          userName: null)
          .then((value) {
        String? memo = inputMemoC.text.isEmpty ? null : inputMemoC.text;
        MSXWithdrawDto dto = MSXWithdrawDto();
        dto.address = inputAddressC.text;
        if (memo.isNotNullOrBlank) {
          dto.memo = memo;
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
  void _setInitData() async {
    try {
      final list = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];

      final tempSelectCoinList = list
          .filter((element) =>
              element.currency?.toLowerCase() == _coin.toLowerCase())
          .toList();

      MSXCurrencyConfig? tempSelectCoin = chooseGenericAddress == true
          ? null
          : tempSelectCoinList.isEmpty
              ? null
              : tempSelectCoinList.first;

      final id =
          chooseGenericAddress == true ? "" : tempSelectCoin?.id?.toString();

      final tempChainList = await MSXWithdrawRepository()
          .getWalletsWithdrawAddressChain(
              currencyId: id ?? '', address: inputAddressC.text);

      MSXWalletsChainInfoModel? tempSelectChain;
      if (widget.chainId.isNotNullOrBlank) {
        tempSelectChain = tempChainList.firstWhere(
            (element) => element.chainId?.toString() == widget.chainId);
      }

      setState(() {
        selectCoin = tempSelectCoin;

        chainList = tempChainList;

        if (tempSelectChain != null) {
          selectChain = tempSelectChain;
        }
        matchAddress(inputAddressC.text ?? '');
      });
    } catch (e) {
      logger.i(e.toString());
    }
  }

  void _getCoinListAndChain() async {
    try {
      final list = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];

      final tempSelectCoinList = list
          .filter((element) =>
              element.currency?.toLowerCase() == _coin.toLowerCase())
          .toList();

      MSXCurrencyConfig? tempSelectCoin = chooseGenericAddress == true
          ? null
          : tempSelectCoinList.isEmpty
              ? null
              : tempSelectCoinList.first;

      final id =
          chooseGenericAddress == true ? "" : tempSelectCoin?.id?.toString();

      final tempChainList = await MSXWithdrawRepository()
          .getWalletsWithdrawAddressChain(
              currencyId: id ?? '', address: inputAddressC.text);

      setState(() {
        selectCoin = tempSelectCoin;

        chainList = tempChainList;
      });
      //判断地址是否为空，不为空进行匹配
      if (inputAddressC.text.isNotEmpty) {
        matchAddress(inputAddressC.text ?? '');
      }
    } catch (e) {
      logger.i(e.toString());
    }
  }

  Widget getOutterAddress() {
    return Column(
      children: [
        const SizedBox(
          height: 16,
        ),
        _getCoinSelect(),
        const SizedBox(
          height: 4,
        ),
        _getGenericAddress(),
        const SizedBox(
          height: 16,
        ),
        _getAddressInput(),
        const SizedBox(
          height: 16,
        ),
        _buildCurrencyChain(),
        getMemo(),
        const SizedBox(height: 16),
        _getAddressRemark(),
      ],
    );
  }

  Widget _getAddressRemark() {
    //wallet_withdraw_remark
    return MSXWalletsWithdrawInput(
      title: context.l10n().wallet_add_address_memo_title,
      content: null,
      placeHold: context.l10n().wallet_withdraw_remark,
      error: remarkErrorText,
      textController: remarkAddressC,
      onSubmitted: (value) {},
    );
  }

  cleanData() {
    selectChain = null;
    addressErrorText = null;
    inputAddressC.text = '';
    inputMemoC.text = '';
    remarkAddressC.text = '';
  }

  Widget _getCoinSelect() {
    return MSXWalletsWithdrawTitle(
      title: context.l10n().wallets_coin,
      value: chooseGenericAddress == true
          ? context.l10n().wallets_coin
          : _coin.toUpperCase(),
      valueColor: chooseGenericAddress == true
          ? context.cvColors().textDisable
          : null,
      containerBgColor: chooseGenericAddress == true
          ? context.cvColors().divideSecondLine
          : null,
      valueAction: null,
      valueCallBack: () async {
        if (chooseGenericAddress == true) {
          return;
        }
        String router = MSXWalletsRouters.rechargeCoinList(
            pop: true, type: MSXWalletAddressFunc.addAddress);
        String? coin = await context.push(router);
        if (coin != null) {
          cleanData();
          setState(() {
            _coin = coin;
            _getCoinListAndChain();
          });
        }
      },
      placeHoldText: context.l10n().wallet_select_chain_placehold_please,
      placeHoldStyle: context.h3().copyWith(
          color: context.cvColors().textIconCommonQuaternary,
          fontWeight: FontWeight.w400),
      rightAction: chooseGenericAddress == true
          ? const SizedBox()
          : SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsWithddrawTriDown),
              colorFilter: ColorFilter.mode(
            context.cvColors().textFirst, BlendMode.srcIn),
              width: 12,
              height: 6,
            ),
      alert: null,
    );
  }

  Widget _getGenericAddress() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXCheckboxView(
          size: 14,
          value: chooseGenericAddress,
          title: "",
          textStyle: context.h5().copyWith(
              color: context.cvColors().textDisable,
              fontWeight: FontWeight.w500),
          onChanged: (value) {
            setState(() {
              chooseGenericAddress = value ?? false;
            });
            _getCoinListAndChain();
          },
        ),
        InkWell(
          onTap: () {
            setState(() {
              chooseGenericAddress = !chooseGenericAddress;
            });
            _getCoinListAndChain();
          },
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _getCheckBoxText(context.l10n().setting_generic_address),
          ),
        ),
      ],
    );
  }

  Widget _getCheckBoxText(String text) {
    return SizedBox(
      width: MediaQuery.of(context).size.width - 52, // 调整宽度
      child: Text(
        text,
        style: context.font14().copyWith(
              color: context.cvColors().textSecond,
            ),
        softWrap: true,
        overflow: TextOverflow.visible,
      ),
    );
  }

  Widget _getAddressInput() {
    Widget getDomainWidget() {
      return Text(
        "${context.l10n().wallet_address}/${context.l10n().withdraw_adress_domain}",
        style: context
            .font14()
            .copyWith(color: context.cvColors().textFirst),
      );
    }

    return MSXWalletsWithdrawInput(
      title: '',
      titleWidget: getDomainWidget(),
      content: null,
      placeHold: context.l10n().wallet_withdraw_longpress_title,
      error: addressErrorText,
      rightActionWidget: Row(
        children: [
          InkWell(
            onTap: () {
              //QrScan.scanBarcode()
              context.push(MSXRouterManifest.scanQrPage).then((value) {
                if (value != null) {
                  inputAddressC.text = value.toString();
                  _setInitData();
                }
              }).onError((error, stackTrace) {
                // do somthing
              });
            },
            child: SvgPicture.asset(
                height: 16,
                width: 16,
                context.asset(MsximageAsset.assetSvgMsxWalletsScan),
                colorFilter: ColorFilter.mode(
            context.cvColors().textFirst, BlendMode.srcIn),
                ),
          ),
        ],
      ),
      textController: inputAddressC,
      onChanged: (value) {
        EasyDebounce.debounce("textOnChange", const Duration(milliseconds: 500),
            () {
          _setInitData();
        });
      },
      onSubmitted: (value) {
        EasyDebounce.debounce("textOnChange", const Duration(milliseconds: 500),
            () {
          _setInitData();
        });
      },
    );
  }

  Widget _buildCurrencyChain() {
    return MSXWalletsWithdrawTitle(
      customTitleWidget: MSXCommTipText(
        text: context.l10n().withdraw_transfer_network_title,
        onTap: (){
          showBasicDialog(
              context: context,
              title: context.l10n().withdraw_transfer_network_title,
              content: context.l10n().withdraw_transfer_network_desc,
              positiveText: context.l10n().i_know);
        },
      ),
      title: "",
      value: selectChain?.chain,
      valueAction: null,
      valueCallBack: () {
        if (chainList.isEmpty) {
          return;
        }
        showCurrencyChainList(
            context,
            chainList,
            MSXShowChainType.withdrawAddress,
            selectChain,
            (model, fee) => {
                  setState(() {
                    setCurrentChain(model);
                  })
                });
      },
      placeHoldText: context.l10n().wallet_select_chain_placehold_please,
      placeHoldStyle: context.h3().copyWith(
          color: context.cvColors().textIconCommonQuaternary,
          fontWeight: FontWeight.w400),
      rightAction: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxWalletsWithddrawTriDown,),
        colorFilter: ColorFilter.mode(
            context.cvColors().textFirst, BlendMode.srcIn),
        width: 12,
        height: 6,
      ),
      alert: null,
    );
  }

  Widget getMemo() {
    if (selectChain?.needMemo == true) {
      return Column(
        children: [
          const SizedBox(
            height: 20,
          ),
          _buildInputMemo(),
          Row(
            children: [
              SvgPicture.asset(
                MsximageAsset.assetSvgMsxIconsTips,
                width: 16,
                height: 16,
              ),
              Expanded(
                child: Text(
                  context.l10n().withdraw_memo_tips,
                  style: context.h4().copyWith(color: context.cvColors().main),
                ),
              )
            ],
          )
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  Widget _buildInputMemo() {
    return MSXWalletsWithdrawInput(
      title: '',
      titleWidget: InkWell(
        onTap: () {
          showBasicDialog(
              context: context,
              title: "Memo",
              content: context.l10n().wallet_withdraw_memo_title,
              positiveText: context.l10n().i_know);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Memo',
              style: context
                  .h8()
                  .copyWith(color: context.cvColors().textSecond),
            ),
            const SizedBox(
              width: 6,
            ),
            SvgPicture.asset(
                height: 12,
                width: 12,
                context.asset(MsximageAsset.assetSvgMsxWalletsWithdrawFreeTips))
          ],
        ),
      ),
      content: null,
      placeHold: context.l10n().wallet_withdraw_longpress_title,
      textController: inputMemoC,
      onChanged: (value) {},
    );
  }

  ///选择链
  setCurrentChain(MSXWalletsChainInfoModel chain) {
    selectChain = chain;
    // 地址不为空，校验地址
    if (inputAddressC.text.isNotEmpty) {
      matchAddress(inputAddressC.text ?? '');
    }
  }

  matchAddress(String value) async {
    String currencyId = selectCoin?.id?.toString() ?? '';

    if (value.isEmpty) {
      setState(() {
        addressErrorText = context.l10n().wallet_add_address_placehold_please;
        for (var element in chainList) {
          element.canMatch = true;
        }
      });
      return;
    }

    final allMath = await MSXWithdrawRepository().matchAddress(
        address: value,
        currencyId: currencyId,
        chainId: selectChain?.chainId.toString());
    final matchList =
        allMath.filter((element) => element.isMatch ?? false).toList();

    if (matchList.isEmpty) {
      setState(() {
        selectChain = null;
        inputMemoC.text = '';
        for (var element in chainList) {
          element.canMatch = false;
        }
      });
      // 地址不匹配，判断输入的地址是否有匹配的网络，如果有不显示红色提示
      _getAddressMatchChain();
    } else {
      addressErrorText = null;
      if (selectChain != null) {
        bool containChain = false;
        for (var chain in matchList) {
          if (chain.chainId == selectChain!.chainId) {
            containChain = true;
            break;
          }
        }
        if (!containChain) {
          selectChain = null;
        }
      }
      if (matchList.length == 1) {
        //只有一条链的时候才帮用户选择
        for (var element in chainList) {
          MSXWalletsMatchAddressModel match = matchList.first;

          if (element.chainId?.toInt() == match.chainId?.toInt()) {
            selectChain = element;
            break;
          }
        }
      }

      for (var element in chainList) {
        element.canMatch = true;
      }

      for (var element in chainList) {
        final contentList = matchList
            .filter((welement) => welement.chainId == element.chainId)
            .toList();
        if (contentList.isEmpty) {
          element.canMatch = false;
        }
      }
      List emptyList = chainList.filter((element) => element.canMatch).toList();
      if (emptyList.isEmpty) {
        selectChain = null;
        inputMemoC.text = '';
      }
      setState(() {});
    }
  }

  void _getAddressMatchChain() async {
    MSXWithdrawRepository()
        .getWalletsWithdrawAddressChain(
            currencyId: chooseGenericAddress == true
                ? null
                : selectCoin?.id?.toString() ?? '',
            address: inputAddressC.text)
        .then((value) {
      if (value.isEmpty) {
        setState(() {
          addressErrorText = context.l10n().wallet_address_error_remind;
        });
      } else {
        final matchList =
            value.filter((element) => element.match == true).toList();
        if (matchList.isNotEmpty) {
          setState(() {
            addressErrorText = null;
          });
        } else {
          setState(() {
            addressErrorText = context.l10n().wallet_address_error_remind;
          });
        }
      }
    });
  }

  void twoFAResultReturned(
      String? hostUUID, String twoFABizID, String faResultId) {
    String address = inputAddressC.text;
    String id = selectChain?.relationId?.toString() ?? '';
    String name = remarkAddressC.text;
    String? memo = inputMemoC.text.isEmpty ? null : inputMemoC.text;
    String isWhiteList = addWhiteList ? '1' : '0';

    MSXLoading.show();
//withdraw_add_success
    MSXWithdrawRepository()
        .addWithdrawAddress(
      address,
      faResultId,
      chooseGenericAddress == true ? null : id,
      name,
      memo,
      isWhiteList,
      chooseGenericAddress == true ? selectChain?.chainId.toString() : null,
    )
        .then((value) {
      if (widget.address != null) {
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
