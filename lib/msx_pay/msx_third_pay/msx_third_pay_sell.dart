import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_third_pay_channel.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_input_bg.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_method_list.dialog.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_placehold.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_search_list_dialog.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_select_bg.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_pay/msx_third_pay/msx_controller/msx_notity_event_controller.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_get_icons_bg.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXThirdSellBuy extends ConsumerStatefulWidget {
  const MSXThirdSellBuy({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_ThirdSellBuy();
  }
}

class MSX_ThirdSellBuy extends ConsumerState<MSXThirdSellBuy> {
  final _payRepository = MSXPayRepository();

  ///法币列表
  List<MSXPayFiatModel> fiatList = [];
  MSXPayFiatModel currentFiat = MSXPayFiatModel();

  ///支持的加密货币列
  List<MSXPayCryptosModel> cryptoList = [];
  MSXPayCryptosModel? currentCrypto;

  ///现货配置列表
  List<MSXCurrencyConfig> spotCoinList = [];
  MSXCurrencyConfig? currentSpotCoin;

  ///支付方法
  List<MSXPayMethodsModel> methodList = [];
  MSXPayMethodsModel? currentMethod;
  /// 支付限制
  MSXPayLimitModel? limit;
  ///调用子Widget对象
  MSXNotityEventController notityEventController=MSXNotityEventController();

  List<MSXWalletUserBalanceModel>? balanceList;
  MSXWalletUserBalanceModel? balanceItem;

  final TextEditingController _controller = TextEditingController();
  final TextEditingController _controllerFiat = TextEditingController();

  final FocusNode _focusNode = FocusNode();

  late ScrollController _scrollController;

  bool canTrade = false;

  bool firstLoad = true;

  int minChainPresion = 8;

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(
      child: PageViewLifecycleWrapper(
        onLifecycleEvent: (event) {
          if (event == LifecycleEvent.visible) {
            getBalance();
          }
        },
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                child: getContent(),
              ),
            ),
            getBottomButton()
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    MSXEventsTrackUtil.track(eventFastDepositPageView, properties: {
      'trade_direction': '卖出',
    });
    getList();
    getBalance();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      _focusNode.unfocus();
    });
    // WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    super.dispose();
    // WidgetsBinding.instance.removeObserver(this);
  }

  // @override
  // void didChangeAppLifecycleState(AppLifecycleState state) {
  //   if (state == AppLifecycleState.resumed) {
  //     getBalance();
  //   }
  // }

  void getBalance() {
    MSXSpotUserBalanceRepositor().getSpotBalance().then((value) {
      setState(() {
        balanceList = value;
      });
    });
  }

  void getList() async {
    try {
      //法币和加密货币
      var list =
          await _payRepository.getThirdPayFiatList(MSXThirdPayTradeType.sell);
      var cryptos =
          await _payRepository.getThirdPayCryptosList(MSXThirdPayTradeType.sell);

      var spotList = MSXCurrencyConfigRepository().getAllCurrencyConfig();

      var notEmptySpotList =
      spotList?.mapNotNull((element) => element).toList();

      for (int i = 0; i < cryptos.length; i++) {
        MSXPayCryptosModel crypto = cryptos[i];
        String cryptoId = crypto.id?.toString() ?? "";

        MSXCurrencyConfig? item = spotList
            ?.firstWhereOrNull((element) => element.id?.toString() == cryptoId);
        crypto.imgUrl = item?.logo;
        crypto.maxPrecision = item?.maxPrecision;
      }
      //法币和加密货币单独刷新避免没有渠道影响界面显示
      setState(() {
        fiatList = list;
        if(fiatList.isNotEmpty) {
          currentFiat = fiatList.first;
        }
        cryptoList = cryptos;

        if (cryptoList.isEmpty) {
          currentCrypto = null;
        } else {
          currentCrypto = cryptoList.first;
        }

      });

      //渠道
      List<MSXPayMethodsModel> methods = [];
      if (list.isNotEmpty && cryptos.isNotEmpty) {
        methods = await _payRepository.getThirdPayMethodsList(
            MSXThirdPayTradeType.sell,
            list.first.fiat ?? "",
            cryptos.first.crypto ?? "");
        if (methods.isEmpty) {
          currentMethod = null;
        } else {
          currentMethod = methods.first;
        }
      }
      //渠道和获取限制
      setState(() {
        // getMinChainWithdraw();
        methodList = methods;

        if (notEmptySpotList != null) {
          spotCoinList = notEmptySpotList;
        } else {
          spotCoinList = [];
        }
        getLimit();
      });
    } catch (e) {
      logger.e(e);
     setState(() {
       firstLoad = false;
     });
    }
  }

  void getMinChainWithdraw() async {
    final tempChainList = await MSXWalletsReposity()
        .getCoinChain(currentCrypto?.id?.toString() ?? '');
    MSXWalletsChainInfoModel? minChain = tempChainList.minWith(
        (a, b) => a.withdrawPrecision!.compareTo(b.withdrawPrecision ?? 0));
    minChainPresion = minChain?.withdrawPrecision?.toInt() ?? 0;
    setState(() {});
  }

  void getMethod() async {
    try{
      List<MSXPayMethodsModel> list = await _payRepository.getThirdPayMethodsList(
          MSXThirdPayTradeType.sell,
          currentFiat.fiat ?? "",
          currentCrypto?.crypto ?? "");

      setState(() {
        methodList = list;
        if (list.isEmpty) {
          XCMToast.warning(context
              .l10n()
              .change_currency_crypto_again);
          currentMethod = null;
          notityNotPay();
        } else {
          _controllerFiat.text='';
          currentMethod = list.first;
        }
        getLimit();
      });
    }catch(e){
      setState(() {
        currentMethod = null;
        notityNotPay();
      });
    }

  }

  /**
   * 接口返回数据不全不能支付
   */
  void notityNotPay(){
    limit=null;
    canTrade=false;
    _controllerFiat.text='';
    notityEventController.notityJudgePayLimit(null);
  }

  void getLimit() async {
    try {
      if(currentMethod?.id!=null){
        MSXPayLimitModel limitModel = await _payRepository.getPayLimit(
            MSXThirdPayTradeType.sell,
            currentFiat.id?.toString() ?? "",
            currentCrypto?.id?.toString() ?? "",
            currentMethod?.id?.toString() ?? "");

        setState(() {
          firstLoad = false;
          limit = limitModel;
          notityEventController.notityJudgePayLimit(limit);
        });
      }else{
        setState(() {
          firstLoad = false;
          limit = null;
        });
      }
    } catch (e) {
      logger.e(e);
      setState(() {
        firstLoad = false;
        limit = null;
      });

    }
  }

  Widget getContent() {
    if (firstLoad) {
      return const MSXThirdPayPlaceHold();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 18,
        ),
        getCryptoSellInput(),
        const SizedBox(
          height: 32,
        ),
        getIcons(),
        const SizedBox(
          height: 32,
        ),
        InkWell(
          child: getPayMethod(),
          onTap: () {
            if (currentMethod == null) {
              return;
            }
            showMethodsList(
                context,
                currentMethod!,
                methodList,
                (model) => {
                      setState(() {
                        currentMethod = model;
                      })
                    });
          },
        )
        // widget.height?.isNaN == true ? const SizedBox() : getBottomButton(),
      ],
    );
  }
  //获取最佳报价
  void toBestPlan(){
    //我要支付满足限制或者是通过加密货币得到我要支付的金额
    if(canTrade){
      String method = currentMethod?.method ?? '';
      String fiat =currentFiat.fiat ?? '';
      String crypto = currentCrypto?.crypto ?? '';
      String amount = _controller.text.reverseFormatNormalString() ?? '';
      String tradeType =MSXThirdPayTradeType.sell.value;
      Map<String, String> params = {};
      params['method'] = method;
      params['fiat'] = fiat;
      params['crypto'] = crypto;
      params['amount'] = amount;
      params['tradeType'] = tradeType;
      MSXLoading.show();
      _payRepository.getEstimatedQuotation(params).then((value) {
        MSXLoading.dismiss();
        //预估报价
        if(value.amount!=null) {
          _controllerFiat.text = value.amount!;
        }

      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }
  Widget getBottomButton() {
    String crypto = currentCrypto?.crypto ?? '';
    if (crypto.isEmpty) {
      crypto = context.l10n().asset_seed_sell;
    } else {
      crypto = '${context.l10n().asset_seed_sell} $crypto';
    }
    return Align(
      alignment: Alignment.center,
      child: Padding(
        padding: EdgeInsets.only(left: 16, right: 16, bottom:kJCScreenUtil.sheetBottomPadding),
        child: Opacity(
          opacity: canTrade ? 1.0 : 0.5,
          child: MSXCommonButton(
            '${context.l10n().asset_seed_sell} ${currentCrypto?.crypto ?? ""}',
            enable: canTrade,
            onTap: (){
              if (!canTrade) {
                return;
              }
              MSXWalletUserBalanceModel? balance = getUserBalance();

              String coinAvailableAmount = balance?.coinAvailableAmount ?? '0';
              double userAmount = double.tryParse(coinAvailableAmount) ?? 0;

              double inputAmount = _controller.text.reverseFormat() ?? 0;

              if (inputAmount > userAmount||inputAmount==0) {
                XCMToast.error(context.l10n().insufficient_balance);
                return;
              }

              String methodId = currentMethod?.id?.toString() ?? '';
              String method = currentMethod?.method ?? '';
              String fiatId = currentFiat.id?.toString() ?? '';
              String fiat = currentFiat.fiat ?? '';
              String cryptoId = currentCrypto?.id?.toString() ?? '';
              String crypto = currentCrypto?.crypto ?? '';

              String chainIds =
                  currentCrypto?.chainIds?.map((e) => e.toString()).join(',') ??
                      '';
              String amount =
                  _controller.text.reverseFormatNormalString() ?? '';

              String tradeType = MSXThirdPayTradeType.sell.value;

              Map<String, String> params = {};

              params['methodId'] = methodId;
              params['method'] = method;
              params['fiatId'] = fiatId;
              params['fiat'] = fiat;
              params['cryptoId'] = cryptoId;
              params['crypto'] = crypto;
              params['chainIds'] = chainIds;
              params['amount'] = amount;
              params['tradeType'] = tradeType;

              MSXLoading.show();

              _payRepository.getBestPlan(params).then((value) {
                MSXLoading.dismiss();
                if (value.isEmpty) {
                  XCMToast.error(context.l10n().third_pay_no_channel);
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) {
                    return MSXThirdPayChannel(
                        methodId: methodId,
                        method: method,
                        fiatId: fiatId,
                        fiat: fiat,
                        cryptoId: cryptoId,
                        crypto: crypto,
                        chainIds: chainIds,
                        amount: amount,
                        tradeType: tradeType,
                        channels: value);
                  }),
                );
              });
            },

          ),
        ),
      ),
    );
  }

  MSXWalletUserBalanceModel? getUserBalance() {
    if (balanceList != null && currentCrypto != null) {
      for (int i = 0; i < balanceList!.length; i++) {
        MSXWalletUserBalanceModel item = balanceList![i];
        if (item.coinId == currentCrypto?.id.toString()) {
          return item;
        }
      }
    }
    return null;
  }

  Widget getCryptoSellInput() {
    String balance = '';
    String coinAvailableAmount = '';
    MSXWalletUserBalanceModel? item = getUserBalance();

    int maxPresion = currentCrypto?.maxPrecision ?? 16;
    String number =
        item?.coinAvailableAmount?.toDecimalString(scale: maxPresion) ?? '0';
    String crypto = currentCrypto?.crypto ?? '';
    balance = '$number $crypto';
    coinAvailableAmount = item?.coinAvailableAmount ?? '0';

    return Padding(
        padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro, right: MSXUIConstants.commonPageMarginPro),
        child: Column(
          children: [
            MSXThirdPayInputBg(
              controller: _controller,
              focusNode: _focusNode,
              coin: currentCrypto,
              model: null,
              limit: limit,
              notityEventController: notityEventController,
              type: MSXThirdPayTradeType.sell,
              maxPrecision: currentCrypto?.decimals ?? minChainPresion,
              balance: coinAvailableAmount,
              callBack: () {
                // showCryptoist(context, currentCrypto, fiats, (model) => null)
                if (currentCrypto != null) {
                  showCryptoist(
                      context,
                      currentCrypto!,
                      cryptoList,
                      (model) => {
                            setState(() {
                              currentCrypto = model;
                              getMethod();
                            })
                          });
                }
              },
              tradeCallBack: (can) {
                Future.delayed(Duration.zero, () async {
                  setState(() {
                    canTrade = can;
                  });
                  if(canTrade){
                    toBestPlan();
                  }
                });

              },
            ),
            SizedBox(height: 8,),
            getSellUserInfo(balance)
          ],
        ));
  }

  Widget getSellUserInfo(String balance) {
    if (balance.isEmpty && currentCrypto != null) {
      String crypto = currentCrypto?.crypto ?? '';
      balance = '0 $crypto';
    }

    return InkWell(
      onTap: (){
        String currentCypto = currentCrypto?.crypto ?? '';
        pushToTransfer(
            from: 'FUTURES_C',
            to: 'SPOT',
            currency: currentCypto.toUpperCase());
      },
      child: Row(
        children: [
          Text(
            context.l10n().flutter_wallet_margin_available,
            style: context
                .h8()
                .copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400
                  ),
          ),
          const SizedBox(
            width: 8,
          ),
          Text(balance,
               style: context.h8().copyWith(
                 color: context.cvColors().textFirst,
                 fontWeight: FontWeight.w400
               ),),
          const SizedBox(
            width: 7,
          ),
          SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxThirdIcSellTransfer))
        ],
      ),
    );
  }

  Widget getPayMethod() {
    return Padding(
        padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro, right: MSXUIConstants.commonPageMarginPro),
        child: MSXThirdPaySelectBg(
          type: MSXThirdPaySelectBgType.payment,
          title: context.l10n().payment_method,
          method: currentMethod,
          placehold: context.l10n().third_pay_no_pay_menthod,
        ));
  }

  Widget getSelectFiat() {
    return Padding(
        padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro, right: MSXUIConstants.commonPageMarginPro),
        child: MSXThirdPaySelectBg(
          type: MSXThirdPaySelectBgType.fiat,
          title: context.l10n().third_pay_get,
          fiat: currentFiat,
        ));
  }
  Widget getIcons() {
    return Padding(
        padding: const EdgeInsets.only(left: MSXUIConstants.commonPageMarginPro, right: MSXUIConstants.commonPageMarginPro),
        child: MSXThirdGetIconsBg(
          type: MSXThirdGetIconsType.fiat,
          title: context.l10n().third_pay_get,
          fiat: fiatList.isEmpty ? null : currentFiat,
          contraoller: _controllerFiat,
          thirdPayTradeType: MSXThirdPayTradeType.sell,
          callBack: (){
            showFiatList(
                context,
                currentFiat,
                fiatList,
                    (model) => {
                  setState(() {
                    currentFiat = model;
                    // getPayMethod();
                    getMethod();
                  })
                });
          },
        ));
  }
}
