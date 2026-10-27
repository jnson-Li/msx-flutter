import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_tag.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsWithdrawAddressPage extends StatefulWidget {
  const MSXWalletsWithdrawAddressPage(
      {super.key,
      required this.coin,
      required this.type,
      required this.address,
      required this.chainId,
      required this.memo,
      this.addressId});
  final String coin;
  final String type;
  final String? address; //区块链地址或者用户地址
  final String? chainId; //区块链地址所需要的chainID
  final String? memo;
  final String? addressId; //区块链地址所需要地址ID，区分通用地址和币种地址

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsWithdrawAddressPage();
  }
}

class MSX_WalletsWithdrawAddressPage
    extends State<MSXWalletsWithdrawAddressPage> {
  String? selectCoin;

  List<MSXWalletsAddressListItem> list = [];
  final _refreshController = RefreshController();

  int currentPage = 1;
  bool hasNextPage = true;

  bool firstLoading = false;

  MSXWalletsAddressListItem? selectAddressItem;

  final TextEditingController _textController = TextEditingController();

  bool saveWhiteAddressBox = false;

  int selectAddreessIndex = 0;

  bool openFastSetting = false;
  List<MSXWalletsChainInfoModel> chainList = [];

  @override
  void initState() {
    selectCoin = widget.coin;
    if (widget.type == '0') {
      _getCoinChainList();
    }
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  cleanDataAndReloadAddress() {
    selectAddressItem = null;
    saveWhiteAddressBox = true;
    // _textController.text = '';
    loadAddress(true);
    _getOpenFastSetting();
  }

  void _getCoinChainList() async {
    try {
      final list =
          await MSXCurrencyConfigRepository().asynGetAllCurrencyConfig() ?? [];

      final tempSelectCoin = list.firstOrNullWhere((element) =>
          element.currency?.toLowerCase() == selectCoin?.toLowerCase());
      chainList = await MSXWalletsReposity()
          .getCoinChain(tempSelectCoin?.id?.toString() ?? '');
    } catch (e) {}
  }

  ///打开快捷提币设置
  void _getOpenFastSetting() async {
    try {
      final open = await MSXWithdrawRepository().fastWithdrawStatus();
      if (open == 0) {
        openFastSetting = false;
      } else {
        openFastSetting = true;
      }
      setState(() {});
    } catch (e) {
      logger.e(e.toString());
    }
  }

  Future<void> loadAddress(bool refresh) async {
    if (refresh) {
      currentPage = 1;
    } else {
      currentPage = currentPage + 1;
    }
    try {
      MSXWalletsAddressList address = await MSXWithdrawRepository()
          .getWithdrawAddressList(
              null,
              selectCoin,
              null,
              currentPage,
              10,
              widget.type == "0"
                  ? MSXWalletsWithdrawType.outter
                  : MSXWalletsWithdrawType.innnrt);
      hasNextPage = address.items?.length == 10;
      if (currentPage == 1) {
        list = address.items ?? [];
      } else {
        list.addAll(address.items ?? []);
      }
      if (!firstLoading) {
        firstLoading = true;
      }
      for (var address in list) {
        if (widget.type == '0') {
          String memo = widget.memo ?? '';
          String addressMemo = address.memo ?? '';
          if (address.address == widget.address &&
              address.chainId?.toString() == widget.chainId &&
              memo == addressMemo &&
              address.id == widget.addressId) {
            selectAddressItem = address;
            break;
          }
        } else {
          if (address.address == widget.address) {
            selectAddressItem = address;
            break;
          }
        }
      }

      setState(() {});
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title:
            "${widget.coin.toUpperCase()} ${context.l10n().wallet_withdraw_address_book}",
        actions: [
          InkWell(
              onTap: () {
                context.push(MSXSecurityCenterRouters.fastWithdrawSettings);
              },
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxWalletsSetting)))
        ],
      ),
      body: PageViewLifecycleWrapper(
        onLifecycleEvent: (event) {
          if (event == LifecycleEvent.visible) {
            cleanDataAndReloadAddress();
          }
        },
        child: SafeArea(
          bottom: true,
          child: Column(
            children: [
              Expanded(
                child: SmartRefresher(
                  controller: _refreshController,
                  enablePullDown: true,
                  enablePullUp: hasNextPage,
                  onRefresh: () {
                    loadAddress(true).whenComplete(() {
                      _refreshController.refreshCompleted();
                    });
                  },
                  onLoading: () {
                    loadAddress(false).whenComplete(() {
                      _refreshController.loadComplete();
                    });
                  },
                  child: firstLoading ? getBody() : _shimmerWidget(),
                ),
              ),
              getSaveWhiteAdreesTips(),
              Padding(
                  padding:
                      const EdgeInsets.only(left: 20, right: 20, bottom: 8),
                  child: MSXCommonButton(
                    context.l10n().wallet_add_adress,
                    enableBackgroundColor: context.cvColors().btnPrimary,
                    enableTextColor: context.cvColors().btnTextPrimary,
                    borderRadius: 9999,
                    onTap: () {
                      if (widget.type == '0') {
                        context.push(MSXWalletsRouters.withdrawAddAddres(
                            selectCoin ?? '', null, null));
                      } else {
                        context.push(MSXWalletsRouters.withdrawInnerAddAddres(
                            null, null, null));
                      }
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  // 加载中列表
  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 10; i++) {
      list.add(Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          height: widget.type == '0' ? 60 : 60,
          color: context.cvColors().bgThird,
        ).intoShimmer(context),
      ));
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  Widget getBody() {
    if (list.isEmpty) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().no_data,
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoDataNew),
        imgWidth: 96,
        imgHeight: 96,
        top: 200,
        drawablePadding: 8,
        textStyle: context.font16().copyWith(
            color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
      );
    }
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(left: 16, top: 16, right: 16),
        child: Column(
          children: [
            ...getAddressList(),
          ],
        ),
      ),
    );
  }

  List<Widget> getAddressList() {
    List<Widget> widgetList = [];

    for (var i = 0; i < list.length; i++) {
      MSXWalletsAddressListItem e = list[i];
      widgetList.add(getSilderContent(e, i));
    }
    return widgetList;
  }

  deletAddress(MSXWalletsAddressListItem item, int index) {
    showBasicDialog(
        context: context,
        title: context.l10n().jc_confirm_delete,
        content: context.l10n().wallet_delete_address_content,
        positiveText: context.l10n().confirm,
        positiveOnPressed: () {
          Navigator.of(context).pop();
          MSXLoading.show();
          MSXWithdrawRepository().deleteWithdrawAddress(item.id ?? '').then(
              (value) {
            MSXLoading.dismiss();
            XCMToast.success(context.l10n().jc_operation_successful);
            cleanDataAndReloadAddress();
          }, onError: (e) {
            MSXLoading.dismiss();
          });
        },
        negativeText: context.l10n().cancel);
  }

  Widget getSilderContent(MSXWalletsAddressListItem item, int index) {
    return Slidable(
      endActionPane: ActionPane(
        extentRatio: 0.4,
        motion: const ScrollMotion(),
        children: [
          CustomSlidableAction(
            backgroundColor: context.cvColors().bgFirst,
            padding: const EdgeInsets.only(top: 8, bottom: 8, left: 8),
            onPressed: (context) {
              MSXWalletsAddressListItem item = list[index];
              _textController.text = item.name ?? '';
              selectAddreessIndex = index;
              saveWhiteAddressBox = item.isWhiteList == 1;

              showJCSafeModalBottomSheet(
                  context, context.l10n().jc_edit, showEditAddress(item), null);
            },
            child: Container(
              decoration: BoxDecoration(
                  color: context.cvColors().bgThird,
                  borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      bottomLeft: Radius.circular(4))),
              child: Center(
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxWalletsMoreAddressEdit,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textThird, BlendMode.srcIn),
                ),
              ),
            ),
          ),
          CustomSlidableAction(
            backgroundColor: context.cvColors().bgFirst,
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            onPressed: (context) {
              deletAddress(item, index);
            },
            child: Container(
              decoration: BoxDecoration(
                  color: context.cvColors().textError,
                  borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(4),
                      bottomRight: Radius.circular(4))),
              child: Center(
                child: Text(
                  context.l10n().jc_delete,
                  style: context
                      .h4()
                      .copyWith(color: context.cvColors().textWhite),
                ),
              ),
            ),
          ),
        ],
      ),
      child: InkWell(
        child: getAddressContent(item),
        onTap: () {
          eventBus.fire(item);
          // context.pop();
          Future.delayed(const Duration(milliseconds: 100)).then((value) {
            context.pop();
          });
          // setState(() {
          //   selectAddreessIndex = index;
          //   selectAddressItem = item;
          //   saveWhiteAddressBox = selectAddressItem?.isWhiteList == 1;
          //   _textController.text = item.name ?? '';
          // });
        },
      ),
    );
  }

  bool containNoWhiteAddress() {
    List noWhiteList =
        list.filter((element) => element.isWhiteList == 0).toList();

    return noWhiteList.length < list.length;
  }

  Widget getSaveWhiteAdreesTips() {
    return Offstage(
      offstage: !(containNoWhiteAddress() & !openFastSetting),
      child: InkWell(
        onTap: () {
          context.push(MSXWalletsRouters.getFastSetting());
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          margin: const EdgeInsets.only(bottom: 10),
          color: context.cvColors().mainA10,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            // mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    SvgPicture.asset(
                      MsximageAsset.assetSvgMsxIconsMainAlert,
                      width: 16,
                      height: 16,
                    ),
                    const SizedBox(
                      width: 6,
                    ),
                    Expanded(
                      child: Text(
                        context.l10n().wallet_open_fast_withdraw_tips,
                        style: context
                            .h4()
                            .copyWith(color: context.cvColors().textFirst),
                      ),
                    ),
                    const SizedBox(
                      width: 6,
                    ),
                  ],
                ),
              ),
              SvgPicture.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon)
            ],
          ),
        ),
      ),
    );
  }

  Widget showEditAddress(MSXWalletsAddressListItem item) {
    MSXWalletsChainInfoModel? itemChain;
    if (widget.type == '0') {
      itemChain = chainList.firstOrNullWhere(
          (element) => item.chainId == element.chainId?.toInt());
    }

    return StatefulBuilder(
      builder: (context, setState) {
        return widget.type == '0'
            ? Padding(
                padding: const EdgeInsets.only(left: 16, right: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().wallets_coin,
                          style: context
                              .h3()
                              .copyWith(color: context.cvColors().textDisable),
                        ),
                        Text(
                          item.withdrawType == 0 && item.currencyId == 0
                              ? context.l10n().generic_address
                              : item.currency?.toUpperCase() ?? '',
                          style: context
                              .h3()
                              .copyWith(color: context.cvColors().textFirst),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              context.l10n().wallet_address,
                              style: context.h3().copyWith(
                                  color: context.cvColors().textDisable),
                            ),
                            const SizedBox(
                              width: 50,
                            )
                          ],
                        ),
                        Expanded(
                          child: Text(
                            textAlign: TextAlign.end,
                            item.address ?? '',
                            style: context
                                .h3()
                                .copyWith(color: context.cvColors().textFirst),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().wallet_network_name,
                          style: context
                              .h3()
                              .copyWith(color: context.cvColors().textDisable),
                        ),
                        Text(
                          "${item.chain ?? ""}${item.protocol.isNotNullOrBlank ? "(${item.protocol})" : ""}",
                          style: context
                              .h3()
                              .copyWith(color: context.cvColors().textFirst),
                        ),
                      ],
                    ),
                    if (itemChain?.isNeedMemo == 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Memo',
                              style: context.h3().copyWith(
                                  color: context.cvColors().textDisable),
                            ),
                            Text(
                              (item.memo ?? '').isEmpty
                                  ? '--'
                                  : (item.memo ?? ''),
                              style: context.h3().copyWith(
                                  color: context.cvColors().textFirst),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      children: [
                        Text(
                          context.l10n().remark,
                          style: context
                              .h3()
                              .copyWith(color: context.cvColors().textDisable),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Container(
                      // height: 46,
                      width: double.maxFinite,
                      padding: const EdgeInsets.only(
                          top: 12, bottom: 12, left: 8, right: 8),
                      decoration: BoxDecoration(
                          color: context.cvColors().bgInputBoxBg,
                          borderRadius: BorderRadius.circular(4)),
                      child: TextField(
                          maxLines: null,
                          controller: _textController,
                          // maxLength: maxCharacterLimit,
                          onChanged: (value) {
                            setState(() {
                              // currenctLeng = _textController.text.length;
                            });
                          },
                          style: context.h3(),
                          decoration: InputDecoration(
                              counterText: '',
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                              isCollapsed: true,
                              hintStyle: context.h3().copyWith(
                                  color: context
                                      .cvColors()
                                      .textIconCommonQuaternary))),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    MSXCheckboxView(
                      value: saveWhiteAddressBox,
                      onChanged: (value) {
                        saveWhiteAddressBox = value ?? false;
                        setState(() {});
                      },
                      title: context
                          .l10n()
                          .wallet_withdraw_whitelist_address_remind,
                      textStyle: context
                          .h4()
                          .copyWith(color: context.cvColors().textFirst),
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    InkWell(
                      onTap: () {
                        if (selectAddreessIndex > list.length - 1) {
                          return;
                        }
                        MSXWalletsAddressListItem item =
                            list[selectAddreessIndex];

                        if (saveWhiteAddressBox && item.isWhiteList == 0) {
                          Navigator.of(context).pop();
                          BuildContext? globalContext =
                              Global.navigatorKey.currentState?.context;
                          if (globalContext == null) {
                            return;
                          }
                          getFaCheckItem(
                                  faBizType: MSXFaBizType
                                      .innerSaveWhiteListAddress.value,
                                  faCheckId: null,
                                  userName: null)
                              .then((value) {
                            MSXWithdrawDto dto = MSXWithdrawDto();
                            dto.address = item.address;
                            if (item.memo.isNotNullOrBlank) {
                              dto.memo = item.memo;
                            }
                            MSXSecurityAuthenticationRouters()
                                .flutterPushToAuth(globalContext,
                                    faBizType:
                                        MSXFaBizType.innerSaveWhiteListAddress,
                                    model: value,
                                    puzzleValidateString: "",
                                    withdrawData: dto)
                                .then((faResultId) {
                              if (faResultId != null &&
                                  faResultId.isNotNullOrBlank) {
                                twoFAResultReturned(
                                    null,
                                    MSXWalletsConst.innerSaveWhiteListAddress,
                                    faResultId);
                              }
                            });
                          });
                        } else {
                          Navigator.of(context).pop();
                          twoFAResultReturned(null,
                              MSXWalletsConst.innerSaveWhiteListAddress, "");
                        }
                      },
                      child: Container(
                          // padding: const EdgeInsets.only(bottom: 12),
                          height: 40,
                          decoration: BoxDecoration(
                              color: context.cvColors().main,
                              borderRadius: BorderRadius.circular(4)),
                          child: Center(
                            child: Text(
                              context.l10n().save,
                              style: context.h2().copyWith(
                                  fontWeight: MSXFontWeightXT.medium2,
                                  color: context.cvColors().textBlack),
                            ),
                          )),
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.only(left: 16, right: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      height: 10,
                    ),
                    Row(
                      children: [
                        Text(
                          context.l10n().remark,
                          style: context
                              .h3()
                              .copyWith(color: context.cvColors().textDisable),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Container(
                      padding: const EdgeInsets.only(
                          top: 12, bottom: 12, left: 8, right: 8),
                      decoration: BoxDecoration(
                          color: context.cvColors().bgInputBoxBg,
                          borderRadius: BorderRadius.circular(4)),
                      child: TextField(
                          controller: _textController,
                          maxLines: null,
                          // maxLength: maxCharacterLimit,
                          onChanged: (value) {
                            setState(() {
                              // currenctLeng = _textController.text.length;
                            });
                          },
                          style: context.h3(),
                          decoration: InputDecoration(
                              counterText: '',
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintStyle: context.h3().copyWith(
                                  color: context
                                      .cvColors()
                                      .textIconCommonQuaternary))),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    MSXCheckboxView(
                      value: saveWhiteAddressBox,
                      onChanged: (value) {
                        saveWhiteAddressBox = value ?? false;
                        setState(() {});
                      },
                      title: context
                          .l10n()
                          .wallet_withdraw_whitelist_address_remind,
                      textStyle: context
                          .h4()
                          .copyWith(color: context.cvColors().textFirst),
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    InkWell(
                      onTap: () async {
                        if (selectAddreessIndex > list.length - 1) {
                          return;
                        }
                        MSXWalletsAddressListItem item =
                            list[selectAddreessIndex];
                        if (saveWhiteAddressBox && item.isWhiteList == 0) {
                          context.pop();
                          BuildContext? globalContext =
                              Global.navigatorKey.currentState?.context;
                          if (globalContext == null) {
                            return;
                          }
                          getFaCheckItem(
                                  faBizType: MSXFaBizType
                                      .innerSaveWhiteListAddress.value,
                                  faCheckId: null,
                                  userName: null)
                              .then((value) {
                            MSXWithdrawDto dto = MSXWithdrawDto();
                            dto.address = item.address;
                            if (item.countryCode.isNotNullOrBlank) {
                              dto.countryCode = item.countryCode;
                            }
                            if (item.memo.isNotNullOrBlank) {
                              dto.memo = item.memo;
                            }
                            MSXSecurityAuthenticationRouters()
                                .flutterPushToAuth(globalContext,
                                    faBizType:
                                        MSXFaBizType.innerSaveWhiteListAddress,
                                    model: value,
                                    puzzleValidateString: "",
                                    withdrawData: dto)
                                .then((faResultId) {
                              if (faResultId != null &&
                                  faResultId.isNotNullOrBlank) {
                                twoFAResultReturned(
                                    null,
                                    MSXWalletsConst.innerSaveWhiteListAddress,
                                    faResultId);
                              }
                            });
                          });
                        } else {
                          Navigator.of(context).pop();
                          twoFAResultReturned(null,
                              MSXWalletsConst.innerSaveWhiteListAddress, "");
                        }
                      },
                      child: Opacity(
                        opacity: 1,
                        child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                                color: context.cvColors().bgInversePrimary,
                                borderRadius: BorderRadius.circular(20)),
                            child: Center(
                              child: Text(
                                context.l10n().save,
                                style: context.h2().copyWith(
                                    fontWeight: MSXFontWeightXT.medium2,
                                    color: context.cvColors().textInverseMain),
                              ),
                            )),
                      ),
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                  ],
                ),
              );
      },
    );
  }

  Widget getAddressContent(MSXWalletsAddressListItem item) {
    return widget.type == "0"
        ? Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Container(
              padding: const EdgeInsets.only(left: 16, right: 16),
              decoration: BoxDecoration(
                  border: selectAddressItem?.id == item.id
                      ? Border.all(
                          color: context.cvColors().main, // 边框颜色为红色
                          width: 0.5, // 边框宽度为1
                        )
                      : Border.all(
                          color: context.cvColors().borderSubtle, // 边框颜色为红色
                          width: 0.5, // 边框宽度为1
                        ),
                  borderRadius: BorderRadius.circular(4),
                  ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(
                    height: 6,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            if ((item.name ?? '').isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  item.name ?? '',
                                  style: context.cvColors().textFirst.s16W500,
                                ),
                              )
                            else
                              Text(
                                item.withdrawType == 0 && item.currencyId == 0
                                    ? context.l10n().generic_address
                                    : (item.currency?.toUpperCase() ?? ''),
                                style: context.h3(),
                              ),

                            if (item.withdrawStatus == 0)
                              Text(
                                context.l10n().wallet_pause,
                                style: context.cvColors().textDisable.s10W400,
                              )
                            // MSXWalletsTag(
                            //     bgColor: context.cvColors().mainA10,
                            //     textColor: context.cvColors().main,
                            //     text: "${item.chain ?? ""}${item.protocol.isNotNullOrBlank ? "(${item.protocol})" : ""}"),
                          ],
                        ),
                      ),
                      if (item.isWhiteList == 1)
                        MSXWalletsTag(
                          bgColor: context.cvColors().main,
                          text:
                              context.l10n().wallet_withdraw_whitelist_address,
                          textColor: context.cvColors().textFirst,
                        )
                    ],
                  ),
                  const SizedBox(
                    height: 5,
                  ),
                  Text(
                    (item.address ?? ''),
                    style: context.cvColors().textFirst.s14W400,
                  ),
                  const SizedBox(
                    height: 6,
                  ),
                  Text(
                    "${item.chain ?? ""}${item.protocol.isNotNullOrBlank ? "(${item.protocol})" : ""}",
                    style: context.cvColors().textSecond.s12W400,
                  ),
                  const SizedBox(
                    height: 6,
                  ),
                ],
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  border: selectAddressItem?.id == item.id
                      ? Border.all(
                          color: context.cvColors().main, // 边框颜色为红色
                          width: 0.5, // 边框宽度为1
                        )
                      : Border.all(
                          color: context.cvColors().borderSubtle, // 边框颜色为红色
                          width: 0.5, // 边框宽度为1
                        ),
                  borderRadius: BorderRadius.circular(4)
                  ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                        (item.name ?? ''),
                        style: context.cvColors().textFirst.s16W500,
                      ),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      item.isWhiteList == 1
                          ? MSXWalletsTag(
                              bgColor: context.cvColors().main,
                              textColor: context.cvColors().textFirst,
                              text: context
                                  .l10n()
                                  .wallet_withdraw_whitelist_address)
                          : const SizedBox()
                    ],
                  ),
                  const SizedBox(
                    height: 6,
                  ),
                  Text(
                    // ((item.countryCode ?? '') + (item.address ?? '')),
                    item.countryCode == null
                        ? (item.address ?? '')
                        : ('+${item.countryCode ?? ''} ${item.address ?? ''}'),
                    style: context.cvColors().textFirst.s14W400,
                  ),
                ],
              ),
            ),
          );
  }

  void twoFAResultReturned(
      String? hostUUID, String twoFABizID, String faResultId) {
    MSXLoading.show();
    if (selectAddreessIndex >= list.length) {
      return;
    }
    MSXWalletsAddressListItem item = list[selectAddreessIndex];
    String id = item.id ?? '';
    String isWhiteList = saveWhiteAddressBox ? '1' : '0';
    String name = _textController.text;

    MSXWithdrawRepository()
        .editWithdrawAddress(id, faResultId, isWhiteList, name)
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().jc_operation_successful);

      cleanDataAndReloadAddress();
    }, onError: (e) {});
  }
}
