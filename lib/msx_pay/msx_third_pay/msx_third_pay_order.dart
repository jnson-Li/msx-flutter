import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_third_pay_bottom_dialog.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

class MSXThirdPayOrder extends StatefulWidget {
  final String channel;
  final String channelId;
  final String chainId;
  final String tradeType;

  final String methodId;
  final String method;
  final String fiatId;
  final String fiat;
  final String cryptoId;
  final String crypto;
  final String chainIds;
  final String amount;

  const MSXThirdPayOrder(
      {super.key,
      required this.channel,
      required this.channelId,
      required this.chainId,
      required this.tradeType,
      required this.methodId,
      required this.method,
      required this.fiatId,
      required this.fiat,
      required this.cryptoId,
      required this.crypto,
      required this.chainIds,
      required this.amount});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayOrder();
  }
}

class MSX_ThirdPayOrder extends State<MSXThirdPayOrder>
    with LifecycleAware, LifecycleMixin {
  final _payRepository = MSXPayRepository();

  MSXPayChannelConfigModel? config;
  MSXPayChannelOrderInfoModel? orderInfo;
  MSXPayOrderLimit? orderLimit;

  bool confirm = false;

  bool canSell = true;
  bool canNext = true;
  MSXThirdPayStatus orderStatus = MSXThirdPayStatus.all;

  //订单id 如果订单id不为空需要查询订单状态
  String? orderId;

  //订单url
  String? redirectUrl;
  List<Widget> orderHint = [];

  /// 轮播的定时器
  Timer? _carouselTimer;

  @override
  void initState() {
    _payRepository.getChannelConfig(widget.tradeType).then((value) {
      config = value.firstOrNullWhere(
          (element) => element.channelId?.toString() == widget.channelId);
      setState(() {});
    });
    Map<String, String> params = {};

    params['methodId'] = widget.methodId;
    params['method'] = widget.method;
    params['fiatId'] = widget.fiatId;
    params['fiat'] = widget.fiat;
    params['cryptoId'] = widget.cryptoId;
    params['crypto'] = widget.crypto;
    params['chainIds'] = widget.chainIds;
    params['amount'] = widget.amount;
    params['tradeType'] = widget.tradeType;
    params['channel'] = widget.channel;
    params['channelId'] = widget.channelId;
    params['chainId'] = widget.chainId;
    MSXLoading.show();
    _payRepository.getOrderInfo(params).then((value) {
      MSXLoading.dismiss();
      setState(() {
        orderInfo = value;
      });
      // getSellOrderLimit();
    });
    _startCarouselTimer();
    super.initState();
  }

  /**
   * 限制，买/卖币环节已经进行处理了
   */
  getSellOrderLimit() {
    MSXThirdPayTradeType type =
        MSXThirdPayTradeType.fromString(widget.tradeType) ?? MSXThirdPayTradeType.buy;
    if (type == MSXThirdPayTradeType.sell) {
      _payRepository
          .getOrderLimit(widget.fiatId, widget.cryptoId, widget.methodId)
          .then((value) {
        orderLimit = value;
        double? min = orderLimit!.minAmount?.toDouble() ?? 0.0;
        double? max = orderLimit!.maxAmount?.toDouble() ?? double.maxFinite;
        double? amount = double.parse(orderInfo?.amount ?? '0');

        if (amount < min || amount > max) {
          canSell = false;
        }
      });
    }
  }

  createOrder() {
    MSXThirdPayTradeType type =
        MSXThirdPayTradeType.fromString(widget.tradeType) ?? MSXThirdPayTradeType.buy;

    Map<String, String> params = {};

    params['methodId'] = widget.methodId;
    params['method'] = widget.method;
    params['fiatId'] = widget.fiatId;
    params['fiat'] = widget.fiat;
    params['cryptoId'] = widget.cryptoId;
    params['crypto'] = widget.crypto;
    params['chainIds'] = widget.chainIds;
    params['tradeType'] = widget.tradeType;
    params['channel'] = widget.channel;
    params['channelId'] = widget.channelId;
    params['chainId'] = widget.chainId;
    params['quoteId'] = orderInfo?.quoteId ?? '';
    params['tradeType'] = type.value;
    if (type == MSXThirdPayTradeType.buy) {
      params['fiatAmount'] = widget.amount;
      params['cryptoAmount'] = orderInfo?.amount ?? '';
    } else {
      params['fiatAmount'] = orderInfo?.amount ?? '';
      params['cryptoAmount'] = widget.amount;
    }
    // params['redirectUrl'] =
    //     '${MSXAppInfoManager().getScheme()}://${MSXAppInfoManager().getWWWHost()}/credit/records';
    params['redirectUrlFailed'] =
        '${MSXAppInfoManager().getScheme()}://${MSXAppInfoManager().getWWWHost()}/credit/records';
    params['redirectUrlCanceled'] =
        '${MSXAppInfoManager().getScheme()}://${MSXAppInfoManager().getWWWHost()}/credit/records';
    MSXLoading.show();
    _payRepository.createOrder(params, type).then((value) {
      MSXLoading.dismiss();
      String redirectUrl = value['redirectUrl'];
      String orderId = value['orderId'];
      if (redirectUrl.isEmpty) {
        XCMToast.error(context.l10n().failed);
        return;
      }
      this.orderId = orderId;
      this.redirectUrl = redirectUrl;
      pushToWebViewDelHandleMethod(url: redirectUrl);
      setState(() {
        orderStatus = MSXThirdPayStatus.PENDING;
      });
    }, onError: (error) {
      if (error is MSXJCBizError) {
        if (error.mc == '802') {
          showBasicDialog(
              context: context,
              title: context.l10n().tips,
              positiveText: context.l10n().wallet_fiat_deposit_verify,
              positiveOnPressed: () {
                pushToVerification(context);
              },
              negativeText: context.l10n().closed);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    initOrdeContentHint();
    return Center(
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: getOrderTitle(),
          actions: [
            InkWell(
                onTap: () {
                  MSXP2pRouters.goP2pOrderList(context, index: 'third-party');
                },
                child:SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxSpotHistoryIcon),colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),))
          ],
        ),
        body: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Expanded(
                child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.only(left: 20, right: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      height: 8,
                    ),
                    getOrderHeader(),
                    getOrderContent(),
                    ...orderHint
                  ],
                ),
              ),
            )),
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 34),
              child: Column(
                children: [
                  orderStatus.value == MSXThirdPayStatus.all.value
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: MSXCheckboxView(
                            onChanged: (value) {
                              setState(() {
                                confirm = value ?? false;
                              });
                            },
                            value: confirm,
                            title: context.l10n().third_pay_agree,
                            textStyle: context.h4().copyWith(
                                color: context.cvColors().textFirst),
                          ),
                        )
                      : Container(),
                  getBottomButton(),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  //底部按钮
  Widget getBottomButton() {
    //订单详情
    if (orderStatus.value == MSXThirdPayStatus.all.value) {
      return MSXCommonButton(
        context.l10n().to_pay,
        enable: (canSell && confirm),
        onTap: () {
          if (canSell && confirm) {
            showStepInfo();
          }
        },
      );
      //等待支付
    } else if (orderStatus.value == MSXThirdPayStatus.PENDING.value) {
      return MSXCommonButton(
        context.l10n().to_pay,
        onTap: () {
          showStepInfo();
        },
      );
    } else {
      return Padding(
        padding: const EdgeInsets.only(left: 20.0, right: 20.0),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () {
                  MSXP2pRouters.goP2pOrderList(context, index: 'third-party');
                },
                child: Container(
                    decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius:
                            const BorderRadius.all(Radius.circular(1000))),
                    width: double.maxFinite,
                    height: 48,
                    child: Center(
                      child: Text(context.l10n().seach_historical_orders,
                          style: context.h2().copyWith(
                              fontWeight: MSXFontWeightXT.regular,
                              color: context.cvColors().textFirst)),
                    )),
              ),
            ),
            const SizedBox(
              width: 16,
            ),
            Expanded(
              child: MSXCommonButton(
                context.l10n().reorder_again,
                onTap: () {
                  pushThirdParty(context);
                },
              ),
            ),
          ],
        ),
      );
    }
  }

  //订单详情相关提示文案
  void initOrdeContentHint() {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    if (orderStatus.value != MSXThirdPayStatus.all.value &&
        orderStatus.value != MSXThirdPayStatus.PENDING.value) {
      orderHint = [];
      return;
    }
    orderHint = [
      Container(
        width: double.maxFinite,
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: isDark
                ? const Color.fromARGB(07, 255, 255, 255)
                : const Color.fromARGB(04, 0, 0, 0)),
        child: Row(
          children: [
            SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxThirdIcPayOrderHint)),
            const SizedBox(
              width: 4,
            ),
            Expanded(
              child: Text(
                context.l10n().third_pay_order_tips,
                style: context.h4().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.regular),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(
        height: 32,
      ),
      Text(context.l10n().third_pay_disclaimer, style: context.h3()),
      const SizedBox(
        height: 8,
      ),
      Text(
        config?.disclaimer ?? '',
        style: context
            .h4()
            .copyWith(color: context.cvColors().textSecond, height: 1.5),
      ),
    ];
  }

  String getOrderTitle() {
    var title = context.l10n().spot_order_details;
    if (orderStatus.value == MSXThirdPayStatus.PENDING.value) {
      title = context.l10n().otc_waitting_pay;
    } else if (orderStatus.value == MSXThirdPayStatus.COMPLETED.value) {
      title = context.l10n().p2p_order_completed;
    } else if (orderStatus.value == MSXThirdPayStatus.FAILED.value) {
      title = title = context.l10n().third_pay_order_timeout;
    }
    return title;
  }

  /**
   * 订单详情提示信息
   */
  Widget getOrderHeader() {
    if (orderStatus.value == MSXThirdPayStatus.PENDING.value) {
      return Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 24),
          child: Text(getBuySellHint(context), style: context.h3()));
    } else if (orderStatus.value != MSXThirdPayStatus.all.value &&
        orderStatus.value != MSXThirdPayStatus.PENDING.value) {
      return Column(
        children: [
          const SizedBox(height: 16),
          SvgPicture.asset(context.asset(
              noDark: true,
              (orderStatus.value == MSXThirdPayStatus.COMPLETED.value)
                  ? MsximageAsset.assetSvgMsxThirdIcThirdPayOrderComplete
                  : MsximageAsset.assetSvgMsxThirdIcThirdPayOrderFail)),
          const SizedBox(height: 16),
          Text(
            ((orderStatus.value == MSXThirdPayStatus.COMPLETED.value))
                ? context.l10n().third_pay_order_complete_hint
                : context.l10n().third_pay_order_fail_hint,
            style: context.h3(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
        ],
      );
    } else {
      return Container();
    }
  }

  void showStepInfo() {
    List<Widget> steps = [];

    if (config?.process == 1) {
      steps = [
        getStepItem(
            MsximageAsset.assetSvgMsxThirdPayEmail,
            '${context.l10n().third_pay_step_one_title}',
            context.l10n().third_pay_phone_email_register,
            context.l10n().third_pay_first_user),
        getStepItem(
            MsximageAsset.assetSvgMsxThirdPayKyc,
            '${context.l10n().third_pay_step_two_title}',
            context.l10n().third_pay_pass_kyc,
            context.l10n().third_pay_first_user),
        getStepItem(
            MsximageAsset.assetSvgMsxSpotHistoryIcon,
            '${context.l10n().third_pay_step_three_title}',
            context.l10n().third_pay_pay_bill,
            '',
            isLast: true),
      ];
    } else if (config?.process == 2) {
      steps = [
        getStepItem(
            MsximageAsset.assetSvgMsxThirdPayEmail,
            '${context.l10n().third_pay_step_one_title}',
            context.l10n().confirm_payment_bill,
            ''),
        getStepItem(
            MsximageAsset.assetSvgMsxThirdPayKyc,
            '${context.l10n().third_pay_step_two_title}',
            context.l10n().provide_payment_method_details,
            '',
            isLast: true),
      ];
    }
    showThirdPayBottomSheet(
        context,
        context
            .l10n()
            .third_pay_jump_channel
            .format([widget.channel.capitalize()]),
        steps, () {
      if (canNext) {
        //支付中
        if (orderStatus == MSXThirdPayStatus.PENDING) {
          pushToWebViewDelHandleMethod(url: redirectUrl);
        } else {
          createOrder();
        }
        canNext = false;
      }
    }, null);
  }

  Widget getStepItem(
      String pic, String title, String content, String contentSmall,
      {bool isLast = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            SvgPicture.asset(
              context.asset(pic),
            ),
            isLast
                ? const SizedBox()
                : const SizedBox(
                    height: 24,
                  )
          ],
        ),
        const SizedBox(
          width: 20,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              height: 7,
            ),
            Text(
              title,
              style: context
                  .h4()
                  .copyWith(color: context.cvColors().textSecond),
            ),
            const SizedBox(
              height: 4,
            ),
            Text(
              content + contentSmall,
              softWrap: true,
              style:
                  context.h3().copyWith(color: context.cvColors().textFirst),
            ),
          ],
        ),
      ],
    );
  }

  //订单内容
  Widget getOrderContent() {
    String fee = orderInfo?.fee?.toDecimalString() ?? '';
    MSXThirdPayTradeType type =
        MSXThirdPayTradeType.fromString(widget.tradeType) ?? MSXThirdPayTradeType.buy;
    if (type == MSXThirdPayTradeType.sell) {
      fee = orderInfo?.jcFee?.toDecimalString() ?? '';
    }
    String paymentAmount = orderInfo?.paymentAmount ?? '';
    String feeS = '';
    String get = orderInfo?.amount ?? '';

    if (type == MSXThirdPayTradeType.buy) {
      feeS = "$fee ${orderInfo?.feeUnit ?? ''}";
      paymentAmount = "$paymentAmount ${widget.fiat}";
      get = "$get ${widget.crypto}";
    } else {
      feeS = "$fee ${orderInfo?.feeUnit ?? ''}";
      paymentAmount = "$paymentAmount ${widget.crypto}";
      get = "$get ${widget.fiat}";
    }

    return Column(
      children: [
        SizedBox(
          height: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().third_party_channels,
                style: context.h3().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: FontWeight.w400),
              ),
              Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: MSXJCNetWorkImage(config?.iconUrl ?? '',
                        isCircle: true,
                        placeholderWidget: Container(
                          width: 24,
                          height: 24,
                          color: context.cvColors().inputBackground,
                        ),
                        fit: BoxFit.contain),
                  ),
                  const SizedBox(
                    width: 6,
                  ),
                  Text(
                    orderInfo?.channel ?? '',
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textFirst),
                  )
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().third_pay_price,
                style: context.h3().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: FontWeight.w400),
              ),
              Text(
                '1 ${widget.crypto} ≈ ${orderInfo?.price ?? ''} ${widget.fiat}',
                style: context.h3().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
              )
            ],
          ),
        ),
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                  widget.tradeType == MSXThirdPayTradeType.buy.value
                      ? context.l10n().buy_amount
                      : context.l10n().sell_amount,
                  style: context.h3().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: FontWeight.w400)),
              Text(paymentAmount,
                  style: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500))
            ],
          ),
        ),
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () {
                  // showBasicDialog(
                  // context: context,
                  // title: context.l10n().jc_notices,
                  // content: context.l10n().third_pay_sell_tips,
                  // positiveText: context.l10n().confirm);
                },
                child: Row(
                  children: [
                    Text(
                      context.l10n().fee,
                      style: context.h3().copyWith(
                          color: context.cvColors().textSecond,
                          fontWeight: FontWeight.w400),
                    ),
                    // const SizedBox(
                    //   width: 6,
                    // ),
                    // type == MSXThirdPayTradeType.sell
                    //     ? SvgPicture.asset(
                    //   context.asset(MsximageAsset.assetSvgMsxWalletsFutureInfo),
                    // )
                    //     : const SizedBox()
                  ],
                ),
              ),
              Text(feeS,
                  style: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500))
            ],
          ),
        ),
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                  orderStatus == MSXThirdPayStatus.COMPLETED
                      ? context.l10n().actual_amount_obtained
                      : context.l10n().expected_amount,
                  style: context.h3().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: FontWeight.w400)),
              Text(get,
                  style: context.h3().copyWith(
                      color: canSell == false
                          ? context.cvColors().red
                          : context.cvColors().textFirst,
                      fontWeight: FontWeight.w500))
            ],
          ),
        ),
        getSellTips(),
      ],
    );
  }

  Widget getSellTips() {
    MSXThirdPayTradeType type =
        MSXThirdPayTradeType.fromString(widget.tradeType) ?? MSXThirdPayTradeType.buy;
    if (type == MSXThirdPayTradeType.sell ||
        orderLimit == null ||
        orderInfo == null ||
        canSell == true) {
      return const SizedBox();
    }

    return Column(
      children: [
        const SizedBox(
          height: 10,
        ),
        Row(
          children: [
            Image.asset(
              MsximageAsset.assetPngMsxThirdFiatAlertRedInfo,
              width: 14,
              height: 14,
            ),
            const SizedBox(
              width: 6,
            ),
            Text(
              context.l10n().third_pay_limit_min_max.format([
                orderLimit?.minAmount?.toDecimalString(minDigits: 2) ?? '',
                orderLimit?.maxAmount
                        ?.toString()
                        .toDecimalString(minDigits: 2) ??
                    ''
              ]),
              style: context.h4().copyWith(color: context.cvColors().red),
            ),
          ],
        ),
      ],
    );
  }

  /**
   * 刷新订单状态
   */
  void refreshOrderStatus() async {
    if (orderId != null) {
      var thirdPayOrderDetail =
          await _payRepository.getThirdPayOrderDetail(orderId!);
      if (thirdPayOrderDetail.status != null) {
        setState(() {
          //更新订单的最新价格，买币和卖币取值正好相反
          orderInfo?.amount = widget.tradeType == MSXThirdPayTradeType.sell.value
              ? (thirdPayOrderDetail.fiatAmount?.toDecimalString() ??
                  orderInfo?.amount)
              : (thirdPayOrderDetail.cryptoAmount?.toDecimalString() ??
                  orderInfo?.amount);
          orderInfo?.paymentAmount =
              widget.tradeType == MSXThirdPayTradeType.sell.value
                  ? (thirdPayOrderDetail.cryptoAmount?.toDecimalString() ??
                      orderInfo?.paymentAmount)
                  : (thirdPayOrderDetail.fiatAmount?.toDecimalString() ??
                      orderInfo?.paymentAmount);
          orderStatus = MSXThirdPayStatus.fromString(thirdPayOrderDetail.status)!;
        });
      }
    }
  }

  String getBuySellHint(BuildContext context) {
    return widget.tradeType == MSXThirdPayTradeType.buy.value
        ? context.l10n().third_pay_order_buy_coin_hint
        : context.l10n().third_pay_order_sell_coin_hint;
  }

  /**
   * 5秒刷新订单状态
   */
  void _startCarouselTimer() {
    const period = Duration(seconds: 5);
    _carouselTimer = Timer.periodic(period, (timer) {
      refreshOrderStatus();
    });
  }

  void _cancelCarouselTimer() {
    if (_carouselTimer != null) {
      _carouselTimer?.cancel();
      _carouselTimer = null;
    }
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        // refreshOrderStatus();
        break;
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.active:
        canNext = true;
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        _cancelCarouselTimer();
        break;
    }
  }
}
