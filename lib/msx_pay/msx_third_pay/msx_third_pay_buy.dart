import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_third_pay_channel.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_get_icons_bg.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_input_bg.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_method_list.dialog.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_placehold.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_search_list_dialog.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_widget/msx_third_pay_select_bg.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_controller/msx_notity_event_controller.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

class MSXThirdPayBuy extends StatefulWidget {
  const MSXThirdPayBuy({super.key});
  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayBuy();
  }
}

class MSX_ThirdPayBuy extends State<MSXThirdPayBuy> {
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

  final TextEditingController _controller = TextEditingController();
  final TextEditingController _controllerCrypto = TextEditingController();

  final FocusNode _focusNode = FocusNode();

  bool canTrade = false;
  late ScrollController _scrollController;
  //界面加载动画
  bool isLoading=true;

  @override
  Widget build(BuildContext context) {
    return MSXKeepAliveWrapper(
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
    );
  }

  @override
  void initState() {
    super.initState();
    MSXEventsTrackUtil.track(eventFastDepositPageView, properties: {
      'trade_direction': '买入',
    });
    getList();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      _focusNode.unfocus();
    });
  }

  void getList() async {
    try {
      //法币和加密货币
      var list =
          await _payRepository.getThirdPayFiatList(MSXThirdPayTradeType.buy);
      var cryptos =
          await _payRepository.getThirdPayCryptosList(MSXThirdPayTradeType.buy);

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
      List<MSXPayMethodsModel> methods = [];
      //法币和加密货币单独刷新避免没有渠道影响界面显示
       setState(() {
         fiatList = list;
         if(fiatList.isNotEmpty) {
           currentFiat = list.first;
         }
         cryptoList = cryptos;
         if(cryptoList.isNotEmpty) {
           currentCrypto = cryptoList.first;
         }
       });

       //获取渠道
      if (list.isNotEmpty && cryptos.isNotEmpty) {
        methods = await _payRepository.getThirdPayMethodsList(
            MSXThirdPayTradeType.buy,
            list.first.fiat ?? "",
            cryptos.first.crypto ?? "");
        if (methods.isEmpty) {
          currentMethod = null;
        } else {
          currentMethod = methods.first;
        }
      }
      setState(() {
        methodList = methods;
        if (notEmptySpotList != null) {
          spotCoinList = notEmptySpotList;
        }
        getLimit();
      });
    } catch (e) {
      logger.e(e);
      setState(() {
        isLoading=false;
      });
    }
  }

  void getMethod() async {
    try{
      List<MSXPayMethodsModel> list = await _payRepository.getThirdPayMethodsList(
          MSXThirdPayTradeType.buy,
          currentFiat.fiat ?? "",
          currentCrypto?.crypto ?? "");

      setState(() {
        methodList = list;
        if (list.isEmpty) {
          currentMethod = null;
          XCMToast.warning(context
              .l10n()
              .change_currency_crypto_again);
          notityNotPay();
        } else {
          _controllerCrypto.text='';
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
    _controllerCrypto.text='';
    notityEventController.notityJudgePayLimit(null);
  }

  void getLimit() async {
    try {
      if(currentMethod?.id!=null){
      MSXPayLimitModel limitModel = await _payRepository.getPayLimit(
          MSXThirdPayTradeType.buy,
          currentFiat.id?.toString() ?? "",
          currentCrypto?.id?.toString() ?? "",
          currentMethod?.id?.toString() ?? "");

      setState(() {
        isLoading=false;
        limit = limitModel;
        notityEventController.notityJudgePayLimit(limit);
      });
      }else{
        isLoading=false;
      }
    } catch (e) {
      logger.e(e);
      setState(() {
       isLoading=false;
      });
    }
  }

  Widget getContent() {
    if (isLoading) {
      return const MSXThirdPayPlaceHold();
    }
    return Container(
      color: context.cvColors().bgFirst,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            height: 18,
          ),
          getFiatPayInput(),
          const SizedBox(
            height: 32,
          ),
          getCryptocurrency(),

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
                          getLimit();
                        })
                      });
              // showme
            },
          ),
        ],
      ),
    );
  }

  Widget getBottomButton() {
    return Align(
      alignment: Alignment.center,
      child: Padding(
        padding: EdgeInsets.only(left: 16, right: 16, bottom: kJCScreenUtil.sheetBottomPadding),
        child: MSXCommonButton(
          cryptoList.isEmpty
              ? context.l10n().asset_seed_buy
              : "${context.l10n().asset_seed_buy } ${currentCrypto?.crypto ?? ""}",
          enable: canTrade,
          onTap: () {
            if (!canTrade) {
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
            String amount = _controller.text.reverseFormatNormalString() ?? '';

            String tradeType = MSXThirdPayTradeType.buy.value;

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
            })..onError((error, stackTrace) {
              MSXLoading.dismiss();
              XCMToast.error(context.l10n().third_pay_no_channel);
            });
          },
        )
          ),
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
      String tradeType =MSXThirdPayTradeType.buy.value;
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
          if(value?.amount!=null) {
            _controllerCrypto.text = value.amount!;
          }
        }).onError((error, stackTrace) {
          MSXLoading.dismiss();
        });
    }
  }


  /**
   * 获取货币
   */
  Widget getCryptocurrency(){
    return  Padding(
        padding: const EdgeInsets.only(left: 16, right: 16),
        child: MSXThirdGetIconsBg(
          type: MSXThirdGetIconsType.coin,
          title: context.l10n().third_pay_get,
          crypto: cryptoList.isEmpty ? null : currentCrypto,
          contraoller: _controllerCrypto,
          thirdPayTradeType: MSXThirdPayTradeType.buy,
          callBack:(){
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
              ///不加deley 会crash，子 widget和夫wiget在同时 setState
              // Future.delayed(Duration.zero, () async {
              //     toBestPlan();
              // });

            }
        ));
  }

  /**
   * 支付货币
   */
  Widget getFiatPayInput() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: MSXThirdPayInputBg(
        model: fiatList.isEmpty ? null : currentFiat,
        coin: null,
        controller: _controller,
        focusNode: _focusNode,
        maxPrecision: 2,
        limit: limit,
        type: MSXThirdPayTradeType.buy,
        notityEventController: notityEventController,
        callBack: () {
          showFiatList(
              context,
              currentFiat,
              fiatList,
              (model) => {
                    setState(() {
                      currentFiat = model;
                      getMethod();
                    })
                  });
        },
        tradeCallBack: (can) {
          ///不加deley 会crash，子 widget和夫wiget在同时 setState
          Future.delayed(Duration.zero, () async {
            if (can != canTrade) {
              setState(() {
                canTrade = can;
              });
            }
            if(can){
              toBestPlan();
            }
          });

        },
      ),
    );
  }

  Widget getPayMethod() {
    return Padding(
        padding: const EdgeInsets.only(left: 16, right: 16),
        child: MSXThirdPaySelectBg(
          type: MSXThirdPaySelectBgType.payment,
          title: context.l10n().third_pay_method,
          crypto: null,
          method: currentMethod,
          placehold: context.l10n().third_pay_no_pay_menthod,
        ));
  }

}
