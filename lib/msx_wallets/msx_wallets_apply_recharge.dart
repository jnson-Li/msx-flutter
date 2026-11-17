import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_wallets/msx_wallets_deposit_provide.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_currency_chain_list.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_recharge_title.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/pigeon/AppHostApi.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsApplyRecharge extends ConsumerStatefulWidget {
  final String currency;
  final String chainID;

  const MSXWalletsApplyRecharge(
      {super.key, required this.currency, required this.chainID});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WalletsApplyRecharge();
  }
}

class MSX_WalletsApplyRecharge extends ConsumerState<MSXWalletsApplyRecharge> {
  String _coin = '';
  String _chainID = '';
  int _coinRequestId = 0;

  MSXCurrencyConfig? coinItem;
  List<MSXWalletsChainInfoModel> chainList = [];
  MSXWalletsChainInfoModel? selectChain;

  //TXID输入框
  TextEditingController inputTXIDC = TextEditingController();
  FocusNode txidF = FocusNode();

  final ScrollController _controller = ScrollController();
  MSXWalletsCoinAddressModel? coinAddressModel;

  static final HostAppInfoApi _hostApi = MSXHostAppRepository().hostAppInfoApi;

  @override
  void initState() {
    super.initState();
    _coin = widget.currency;
    _chainID = widget.chainID;

    _getCoinData();
  }

  @override
  void dispose() {
    super.dispose();
    _controller.removeListener(() {});
  }

  @override
  Widget build(BuildContext context) {
    final needUpdate = ref.watch(updateAddressProvide);
    if (needUpdate) {
      getAddress();
    }
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().recharge_fast_apply),
      body: Column(
        children: [
          Expanded(
              child: SingleChildScrollView(
            controller: _controller,
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSelectCoin(),
                _buildCurrencyChain(),
                _buildAddress(),
                _buildInputTXID(),
                Padding(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 6),
                  child: Text(
                    context.l10n().recharge_fast_can_browser_txid,
                    style: context.h4().copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                _buildRechargeRecored()
              ],
            ),
          )),
          InkWell(
            onTap: () {
              if (inputTXIDC.text.isEmpty) {
                XCMToast.error(context.l10n().recharge_fast_input_txid);
                return;
              }
              applyFast();
            },
            child: Padding(
              padding: const EdgeInsets.only(
                  left: 16, right: 16, bottom: 30, top: 6),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                    color: context.cvColors().main,
                    borderRadius: BorderRadius.circular(5)),
                child: Center(
                  child: Text(
                    context.l10n().confirm,
                    style: context
                        .h2()
                        .copyWith(color: context.cvColors().textBlack),
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  void applyFast() async {
    if (selectChain == null) {
      return;
    }
    txidF.unfocus();
    MSXLoading.show();

    String currencyId = selectChain?.currencyId.toString() ?? '';
    String relationId = selectChain?.id.toString() ?? '';
    String txId = inputTXIDC.text;
    MSXWalletsReposity()
        .applyRechargeFast(
            currencyId, relationId, txId, coinAddressModel?.address ?? '')
        .then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().recharge_fast_apply_success);
      context.popHybrid();
    }, onError: (e) {
      MSXLoading.dismiss();
      if (e is MSXJCBizError) {
        if (e.mc == 'DEPOSIT_009') {
          /// 该笔TX-ID的充值加速申请正在处理中，请耐心等候
          showBasicDialog(
            context: context,
            title: context.l10n().jc_reminder,
            content: context.l10n().recharge_apply_deposit_009,
            positiveText: context.l10n().confirm,
            positiveOnPressed: () {
              context.pop();
            },
          );
        } else if (e.mc == 'DEPOSIT_010') {
          ///该笔TX-ID对应的充值已入账
          showBasicDialog(
            context: context,
            title: context.l10n().jc_reminder,
            content: context.l10n().recharge_apply_deposit_010,
            positiveText: context.l10n().recharge_fast_look_now,
            negativeText: context.l10n().ok,
            //ok
            positiveOnPressed: () {
              pushNewFundingHistory(
                context,
                initialTab: MSXFundingHistoryTab.deposit,
              );
            },
            negativeOnPressed: () {
              context.pop();
            },
          );
        } else {
          final maList = e.ma.map((it) => it.toString()).toList();
          var value = MSXLocalizationUtils.getString(context,e.mc,args: maList);
          String subtitle = "";
          if (kDebugMode) {
            subtitle = e.requestOptions.path;
          }
          XCMToast.error(value, subtitle: subtitle);
        }
      }
    });
  }

  /// 币种配置按 USDT/RWA 分流查，选币页已包含 RWA 代币；切币后旧请求结果丢弃。
  void _getCoinData() async {
    final requestId = ++_coinRequestId;
    try {
      final config =
          await MSXWalletRepository().getWithdrawCurrencyConfig(_coin);
      if (!mounted || requestId != _coinRequestId) {
        return;
      }
      coinItem = config;

      final tempChainList =
          await MSXWalletsReposity().getCoinChain(coinItem?.id.toString() ?? '');
      if (!mounted || requestId != _coinRequestId) {
        return;
      }

      MSXWalletsChainInfoModel firstChain = tempChainList.first;

      if (_chainID.isNotEmpty) {
        firstChain = tempChainList
            .filter(
              (element) {
                return element.chainId?.toString() == _chainID;
              },
            )
            .toList()
            .first;
      }

      setState(() {
        chainList = tempChainList;
        selectChain = firstChain;
        getAddress();
      });
    } catch (e) {
      logger.i(e);
    }
  }

  Widget _buildRechargeRecored() {
    String url = selectChain?.blockLink ?? '';
    String address = coinAddressModel?.address ?? '';

    String copyUrl = url + (coinAddressModel?.address ?? '');

    return (url.isEmpty || address.isEmpty)
        ? const SizedBox()
        : Padding(
            padding: const EdgeInsets.fromLTRB(16, 30, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n().recharge_fast_look_txid_in_browser,
                  style: context.h3(),
                ),
                const SizedBox(
                  height: 6,
                ),
                Row(
                  children: [
                    Expanded(
                        child: InkWell(
                      onTap: () {
                        // hostAppRepository.hostAppInfoApi
                        //     .navigateWebView("push", hostUUID, url);
                        pushToWebView(url: url);
                      },
                      child: Text(
                        copyUrl,
                        style: context
                            .h3()
                            .copyWith(color: context.cvColors().main),
                      ),
                    )),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: copyUrl));
                        XCMToast.success(context.l10n().copy_success);
                      },
                      child: SvgPicture.asset(
                        context
                            .assetNoDark(MsximageAsset.assetSvgMsxWalletsWalletCopy),
                        width: 20,
                        height: 20
                        // colorFilter: ColorFilter.mode(
                        //     context.cvColors().iconFillColor, BlendMode.srcATop)
                        // )
                      ),
                    )
                  ],
                )
              ],
            ),
          );
  }

  Widget _buildInputTXID() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 20),
      child: MSXApplyDepositeInput(
        title: '',
        titleWidget: Text(
          'TXID',
          style: context.h8().copyWith(fontWeight: FontWeight.w500),
        ),
        content: null,
        placeHold: context.l10n().recharge_fast_input_txid,
        textController: inputTXIDC,
        focusNode: txidF,
        onChanged: null,
      ),
    );
  }

  Widget _buildSelectCoin() {
    return InkWell(
      onTap: () {
        pushCoinList();
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 20),
        child: MSXWalletsRechargeTitle(
          title: context.l10n().recharge_fast_coin_name,
          //recharge_fast_coin_name
          value: _coin.toUpperCase(),
          valueAction: null,
          placeHoldText: context.l10n().wallet_select_chain_placehold_please,
          placeHoldStyle:
              context.h7().copyWith(color: context.cvColors().blackWhiteA20),
          rightAction: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsRechargeToRight),
            width: 8,
            height: 12,
          ),
          alert: null,
        ),
      ),
    );
  }

  Widget _buildAddress() {
    if (coinAddressModel == null) {
      return const SizedBox();
    }
    if (selectChain?.chain?.toUpperCase() == 'FIO' ||
        _coin.toUpperCase() == 'FIO' ||
        selectChain?.isNeedMemo?.toInt() == 1) {
      return const SizedBox();
    }

    return InkWell(
      onTap: () async {
        String memo = coinAddressModel?.memo ?? '';
        if (memo.isNotEmpty) {
          return;
        }
        String? address = await context.push(
            MSXWalletsRouters.rechagreShowMoreAddress(
                selectChain?.chainId.toString() ?? '',
                selectChain?.id.toString() ?? '',
                true,
                coinAddressModel?.address ?? ''));
        if (address == null) {
          return;
        }
        setState(() {
          coinAddressModel?.address = address;
        });
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 20),
        child: MSXWalletsRechargeTitle(
          title:
              context.l10n().wallet_network_china_recharge_address.format([""]),
          //recharge_fast_coin_name
          value: coinAddressModel?.address ?? '',

          placeHoldText: context.l10n().wallet_select_chain_placehold_please,
          placeHoldStyle:
              context.h7().copyWith(color: context.cvColors().blackWhiteA20),
          rightAction: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsRechargeToRight),
            width: 8,
            height: 12,
          ),
          alert: null,
        ),
      ),
    );
  }

  void pushCoinList() async {
    final coin = await context.push(MSXWalletsRouters.rechargeCoinList(pop: true));
    if (coin == null) {
      return;
    }
    setState(() {
      _coin = coin.toString();
      _chainID = '';
      coinAddressModel = null;

      _getCoinData();
    });

    logger.e(coin);
  }

  Widget _buildCurrencyChain() {
    return InkWell(
      onTap: () {
        showCurrencyChainList(context, chainList, MSXShowChainType.rechargeFast,
            null, (model, fee) => {selectChainModel(model)});
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 20),
        child: MSXWalletsRechargeTitle(
          title: context.l10n().wallet_network_name,
          value: selectChain?.chain,
          valueAction: getChainValueAction(),
          placeHoldText: context.l10n().wallet_select_chain_placehold_please,
          placeHoldStyle:
              context.h7().copyWith(color: context.cvColors().blackWhiteA20),
          rightAction: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsRechargeToRight),
            width: 8,
            height: 12,
          ),
          alert: null,
        ),
      ),
    );
  }

  Widget? getChainValueAction() {
    if (selectChain == null) {
      return null;
    } else {
      if (selectChain!.canDeposit()) {
        return null;
      } else {
        return Container(
          margin: const EdgeInsets.only(left: 5),
          decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(2)),
              color: context.cvColors().redA10),
          padding: const EdgeInsets.only(left: 5, right: 5, top: 2, bottom: 2),
          child: Text(
            context.l10n().wallet_network_china_suspended,
            style: context.h5().copyWith(color: context.cvColors().red),
          ),
        );
      }
    }
  }

  void selectChainModel(MSXWalletsChainInfoModel model) async {
    setState(() {
      selectChain = model;
      getAddress();
    });
  }

  void getAddress() async {
    try {
      final address = await MSXWalletsReposity()
          .getAddress(selectChain?.id?.toString() ?? '', false);
      resetUpdateAddressProvide();
      setState(() {
        coinAddressModel = address;
      });
    } catch (e) {
      coinAddressModel = null;
      setState(() {});
    }
  }
}
