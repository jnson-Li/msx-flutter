import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_index.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

class MSXThirdPayChannel extends StatefulWidget {
  final String methodId;
  final String method;
  final String fiatId;
  final String fiat;
  final String cryptoId;
  final String crypto;
  final String chainIds;
  final String amount;
  final String tradeType;

  final List<MSXPayChannelModel> channels;

  const MSXThirdPayChannel(
      {super.key,
      required this.methodId,
      required this.method,
      required this.fiatId,
      required this.fiat,
      required this.cryptoId,
      required this.crypto,
      required this.chainIds,
      required this.amount,
      required this.tradeType,
      required this.channels});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayChannel();
  }
}

class MSX_ThirdPayChannel extends State<MSXThirdPayChannel> {
  bool hasLoading = false;
  MSXPayChannelModel? selectChannel;

  int? selectChannelId;
  late MSXThirdPayTradeType tradeType;

  @override
  void initState() {
    if (widget.tradeType == 'buy') {
      tradeType = MSXThirdPayTradeType.buy;
    } else {
      tradeType = MSXThirdPayTradeType.sell;
    }

    getBestPlan();

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().third_pay_channel,
        actions: [
          InkWell(
              onTap: () {
                MSXP2pRouters.goP2pOrderList(context, index: '');
              },
              child: SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxSpotHistoryIcon),colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.only(left: 20, right: 20, top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n().third_pay_chose_channel,
              style: context
                  .h3()
                  .copyWith(color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400),
            ),
            SizedBox(height: 16,),
            Row(
              children: [
                Text(
                  context.l10n().pay,
                  style: context
                      .h3()
                      .copyWith(color: context.cvColors().textSecond,
                      fontWeight: FontWeight.w400),
                ),
                SizedBox(width: 6,),
                Text('${widget.amount} ${widget.tradeType==MSXThirdPayTradeType.buy?widget.fiat:widget.crypto}',
                     style: context.font12().copyWith(
                       color: context.cvColors().textFirst,
                       fontWeight: FontWeight.w500
                     ),)
              ],
            ),
            SizedBox(height: 14,),
            Expanded(
                child: ListView(
              padding: EdgeInsets.zero,
              children: hasLoading ? getChannelList() : getShimmerList(),
            )),
            MSXCommonButton(
              context.l10n().confirm_scheme_details,
              onTap: (){
                MSXEventsTrackUtil.track(widget.tradeType == MSXThirdPayTradeType.buy ? eventFastDepositSubmitClick : eventFastWithdrawSubmitClick,
                    properties: {
                      'deposit_coin_type': widget.crypto,
                      'deposit_coin_amount': selectChannel?.amount ?? '',
                      'currency_type': widget.fiat,
                      'currency_amount': widget.amount,
                      'pay_method': widget.method,
                    });
                String router = MSXThirdPayRouters.getThirdPayOrderPath(
                    selectChannel?.channel ?? '',
                    selectChannel?.channelId?.toString() ?? '0',
                    selectChannel?.chainId ?? '0',
                    tradeType.value,
                    widget.methodId,
                    widget.method,
                    widget.fiatId,
                    widget.fiat,
                    widget.cryptoId,
                    widget.crypto,
                    widget.chainIds,
                    widget.amount);
                context.push(router);
              },
            ),
            SizedBox(height:  34,)
          ],
        ),
      ),
    );
  }

  List<Widget> getChannelList() {
    return widget.channels.map((e) => Column(children: [
      getThirdPayChannelItem(e),
      SizedBox(height: 14,)
    ],) ).toList();
  }

  void getBestPlan() {
    Map<String, String> params = {};

    String methodId = widget.methodId;
    String method = widget.method;
    String fiatId = widget.fiatId;
    String fiat = widget.fiat;
    String cryptoId = widget.cryptoId;
    String crypto = widget.crypto;

    String chainIds = widget.chainIds;
    String amount = widget.amount;

    String tradeType = widget.tradeType;

    params['methodId'] = methodId;
    params['method'] = method;
    params['fiatId'] = fiatId;
    params['fiat'] = fiat;
    params['cryptoId'] = cryptoId;
    params['crypto'] = crypto;
    params['chainIds'] = chainIds;
    params['amount'] = amount;
    params['tradeType'] = tradeType;

    hasLoading = true;
    selectChannel =
        widget.channels.firstWhereOrNull((element) => element.best == true);
    selectChannelId = selectChannel?.channelId;

    Future.delayed(const Duration(seconds: 2)).then((value) {
      setState(() {
        hasLoading = true;
      });
    });
  }

  Widget getThirdPayChannelItem(MSXPayChannelModel model) {
    return InkWell(
      onTap: () {
        setState(() {
          selectChannelId = model.channelId;
          selectChannel = model;
        });
      },
      child: Container(
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
            border: selectChannelId == model.channelId
                ? Border.all(width: 1, color: context.cvColors().textFirst)
                : Border.all(width: 1, color: context.cvColors().divideFirstLine)),
        child: Container(
          padding:
              const EdgeInsets.only(left: 16,top: 10,bottom: 10,right: 10),
          child: Row(
            children: [
              SizedBox(
                width: 17,
                height: 17,
                child: MSXJCNetWorkImage(model.iconUrl ?? '',
                    placeholderWidget: Container(
                      color: context.cvColors().inputBackground,
                    ),fit: BoxFit.contain,),
              ),
              const SizedBox(
                width: 6,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        height: 20,
                        child: Text(
                          model.channel ?? '',
                          style: context
                              .h3()
                              .copyWith(fontWeight: MSXFontWeightXT.medium),
                        ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      model.best == true
                          ? Container(
                             padding: EdgeInsets.only(top: 1.0),
                              height: 18,
                              width: 48,
                              decoration: BoxDecoration(
                                borderRadius:const BorderRadius.all(Radius.circular(2)),
                                color: context.cvColors().main,
                              ),
                                child: Center(
                                  child: Text(
                                    context.l10n().best_bid,
                                    style: context.h6().copyWith(
                                        color: context.cvColors().white),
                                  ),
                                ),
                            )
                          : const SizedBox()
                    ],
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    '${context.l10n().third_pay_approx} ${model.amount?.toDecimalString()} ${tradeType == MSXThirdPayTradeType.buy ? widget.crypto : widget.fiat}',
                    style: context.h4().copyWith(
                      color: context.cvColors().textSecond
                    ),
                  ),
                ],
              ),
              model.channelId == selectChannelId
                  ? Expanded(
                      child: Align(
                      alignment: Alignment.centerRight,
                      child: SvgPicture.asset(
                          MsximageAsset.assetSvgMsxThirdFiatChannelSelect),
                    ))
                  : Container()
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> getShimmerList() {
    List<Widget> contents = [];

    for (var i = 0; i < 8; i++) {
      Widget widget = Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 8),
        child: Container(
          height: 80,
        ).intoShimmer(context),
      );

      contents.add(widget);
    }

    return contents;
  }
}
