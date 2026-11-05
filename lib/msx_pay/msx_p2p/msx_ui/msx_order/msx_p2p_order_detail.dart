import 'dart:async';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx_io.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:screenshot/screenshot.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_otc_contact_alert.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_otc_remind_alert.dart';

class MSXP2pOrderDetail extends StatefulWidget {
  const MSXP2pOrderDetail({super.key, required this.orderId});

  final String orderId;

  @override
  MSXP2pOrderDetailState createState() => MSXP2pOrderDetailState();
}

class MSXP2pOrderDetailState extends State<MSXP2pOrderDetail>
    with LifecycleAware, LifecycleMixin {
  final MSXP2pRepository _otcRepository = MSXP2pRepository();

  //订单详情
  MSXP2pOrderDetailModel? _otcOrderDetailModel;

  //服务器时间
  MSXServiceTime? _serviceTime;

  //未读消息数量
  int? _unreadMessageCount;

  Timer? _timer;

  final ScreenshotController _screenshotController = ScreenshotController();

  MSXP2pOrderStatus? _status; //订单状态
  String? _countDownStr;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: ' ',
        actions: [
          // _phone(),
          _msg(),
        ],
      ),
      body: SafeArea(child: _getBody(context)),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _getOrderDetail() {
    _otcRepository.getOrderDetail(id: widget.orderId).then((value) {
      if (mounted) {
        setState(() {
          _otcOrderDetailModel = value;
          countdown();
          _status = _otcOrderDetailModel?.status;
        });
      }
    }).onError((error, stackTrace) {
      // context.popHybrid();
    });
  }

  Timer? _countDownTimer;
  int seconds = 0;

  //倒计时功能
  void countdown() {
    bool showCountDown = _otcOrderDetailModel?.status?.isShowCounter() ?? false;
    if ((_status == null || _status != _otcOrderDetailModel?.status) &&
        showCountDown) {
      MSXStarterRepository().getServiceTime().then((value) {
        if (mounted) {
          setState(() {
            _serviceTime = value;
          });
          seconds = getSeconds();
          startTimer();
        }
      });
    }
  }

  void startTimer() {
    cancelTimer();
    //设置 1 秒回调一次
    const period = Duration(seconds: 1);
    _countDownTimer = Timer.periodic(period, (timer) {
      //更新界面
      if (mounted) {
        setState(() {
          //秒数减一，因为一秒回调一次
          seconds--;
          _countDownStr = otcCountDownString(seconds);
        });
      }
      if (seconds == 0) {
        // _getData();
        //倒计时秒数为0，取消定时器
        cancelTimer();
      }
    });
  }

  void cancelTimer() {
    if (_countDownTimer != null) {
      _countDownTimer?.cancel();
      _countDownTimer = null;
    }
  }

  String otcCountDownString(int seconds) {
    var times = seconds % 86400;
    int minute = times % 3600 ~/ 60;
    int second = times % 60;
    return '${formatTime(minute)}:${formatTime(second)}';
  }

  //数字格式化，将 0~9 的时间转换为 00~09
  String formatTime(int timeNum) {
    return timeNum < 10 ? "0$timeNum" : timeNum.toString();
  }

  int getSeconds() {
    var startTime = DateTime.fromMillisecondsSinceEpoch(
        _serviceTime?.serverTime ?? DateTime.now().millisecondsSinceEpoch);
    var statusEndTime = _otcOrderDetailModel?.status?.getEndTime(
        serviceTime: _serviceTime?.serverTime ??
            DateTime.now().millisecondsSinceEpoch,
        otcOrderDetailModel: _otcOrderDetailModel) ??
        DateTime.now().millisecondsSinceEpoch;
    var endTime = DateTime.fromMillisecondsSinceEpoch(statusEndTime);
    return DateTimeRange(start: startTime, end: endTime).duration.inSeconds;
  }

  Widget _getBody(BuildContext context) {
    bool showCountDown = _otcOrderDetailModel?.status?.isShowCounter() ?? false;
    bool exceed = _otcOrderDetailModel?.status?.exceed(
        otcOrderDetailModel: _otcOrderDetailModel,
        serviceTime: _serviceTime?.serverTime ??
            DateTime.now().millisecondsSinceEpoch) ==
        false;

    Pair<MSXOrderBtn, MSXOrderBtn> orderBtn = _otcOrderDetailModel?.status
        ?.buttonType(sellUserId: _otcOrderDetailModel?.sellUserId) ??
        const Pair(MSXOrderBtn.none, MSXOrderBtn.none);
    String leftBtnContent = orderBtn.first.getButtonTypeContent(context);
    String rightBtnContent = orderBtn.second.getButtonTypeContent(context);
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20),
      child: Column(
        children: [
          Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(
                      height: 16,
                    ),
                    Row(
                      children: [
                        Text(
                          _otcOrderDetailModel?.status?.typeName(context,
                              sellUserId: _otcOrderDetailModel?.sellUserId) ??
                              '',
                          style: context.font25(),
                          strutStyle: const StrutStyle(forceStrutHeight: true),
                        ),
                        const SizedBox(width: 10),
                        _otcOrderDetailModel != null && _serviceTime != null
                            ? exceed
                            ? Visibility(
                          visible: showCountDown,
                          child: Text(
                            _countDownStr ?? '00:00',
                            style: context.font25(),
                            strutStyle:
                            const StrutStyle(forceStrutHeight: true),
                          ),
                          // child: CountDownP2p(
                          //   callback: () {
                          //     _getServiceTime();
                          //     _getOrderDetail();
                          //   },
                          //   otcCountDown: true,
                          //   textStyle: context.h1(),
                          //   textAlign: TextAlign.right,
                          //   currentTime: _serviceTime?.serverTime ?? 0,
                          //   endTime: _otcOrderDetailModel?.status
                          //       ?.getEndTime(
                          //           serviceTime:
                          //               _serviceTime?.serverTime ??
                          //                   DateTime.now()
                          //                       .millisecondsSinceEpoch,
                          //           otcOrderDetailModel:
                          //               _otcOrderDetailModel),
                          // ),
                        )
                            : Visibility(
                          visible: showCountDown,
                          child: Text(
                            '00:00',
                            style: context.font25(),
                            strutStyle:
                            const StrutStyle(forceStrutHeight: true),
                          ),
                        )
                            : Container(),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _otcOrderDetailModel?.status?.tips(context,
                          repayLimitTime: _otcOrderDetailModel?.repayLimitTime,
                          sellUserId: _otcOrderDetailModel?.sellUserId) ??
                          '',
                      style: context.font14().copyWith(
                          color: context.cvColors().textFirst),
                    ),
                    const SizedBox(height: 20),
                    _orderEntry(),
                    Visibility(
                      visible: _otcOrderDetailModel?.status?.isShowTips(
                          sellUserId: _otcOrderDetailModel?.sellUserId,
                          types: _otcOrderDetailModel?.types) ??
                          false,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.l10n().jc_notes,
                                style: context
                                    .font14()
                                    .copyWith(fontWeight: FontWeight.w500)),
                            const SizedBox(
                              height: 15,
                            ),
                            Text(context.l10n().otc_buy_order_detail_tips_content,
                                style: context.font12().copyWith(
                                    color:
                                    context.cvColors().textFirst))
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              )),
          Visibility(
            visible: _otcOrderDetailModel?.status?.isShowBottomBtn(
                sellUserId: _otcOrderDetailModel?.sellUserId) ??
                false,
            child: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 16),
              child: Row(
                children: [
                  Visibility(
                    visible: orderBtn.first != MSXOrderBtn.none,
                    child: Expanded(
                      child: InkWell(
                        onTap: () {
                          if (orderBtn.first != MSXOrderBtn.appealingGray) {
                            _getButtonClick(orderBtn: orderBtn.first);
                          }
                        },
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: orderBtn.first != MSXOrderBtn.appealingGray
                                  ? context.cvColors().main
                                  : context.cvColors().mainA40,
                              borderRadius: BorderRadius.circular(24)),
                          child: AutoSizeText(
                              minFontSize: 8,
                              maxLines: 1,
                              leftBtnContent,
                              style: context.font16().copyWith(
                                  color: context
                                      .cvColors()
                                      .textFirstWhiteBlack)),
                        ),
                      ),
                    ),
                  ),
                  Visibility(
                    visible: orderBtn.first != MSXOrderBtn.none &&
                        orderBtn.second != MSXOrderBtn.none,
                    child: const SizedBox(
                      width: 12,
                    ),
                  ),
                  Visibility(
                    visible: orderBtn.second != MSXOrderBtn.none,
                    child: Expanded(
                      child: InkWell(
                        onTap: () {
                          if (orderBtn.second != MSXOrderBtn.appealingGray) {
                            _getButtonClick(orderBtn: orderBtn.second);
                          }
                        },
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: orderBtn.second != MSXOrderBtn.appealingGray
                                  ? context.cvColors().main
                                  : context.cvColors().mainA40,
                              borderRadius: BorderRadius.circular(24)),
                          child: Text(rightBtnContent,
                              style: context.font16().copyWith(
                                  color: context
                                      .cvColors()
                                      .textFirstWhiteBlack)),
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _orderEntry() {
    String fee = (MSXUserInfoManager().userId ==
        _otcOrderDetailModel?.ad?.user?.simple?.userId
        ? _otcOrderDetailModel?.makerFee
        : _otcOrderDetailModel?.takerFee) ??
        '0';

    String name;
    if (_otcOrderDetailModel?.types == 1) {
      if (MSXUserInfoManager().userId == _otcOrderDetailModel?.sellUserId) {
        name = _otcOrderDetailModel?.user?.simple?.realName ?? '';
      } else {
        name = _otcOrderDetailModel?.ad?.user?.simple?.realName ?? '';
      }
    } else {
      if (MSXUserInfoManager().userId == _otcOrderDetailModel?.sellUserId) {
        name = _otcOrderDetailModel?.ad?.user?.simple?.realName ?? '';
      } else {
        name = _otcOrderDetailModel?.user?.simple?.realName ?? '';
      }
    }

    // 购买的币种
    String? coinName = MSXCurrencyConfigRepository()
        .getCurrencyConfig(
        currency: MSXP2pMarketConfigRepository()
            .getP2pMarketConfig(
            market: _otcOrderDetailModel?.ad?.market ?? '')
            ?.symbol ??
            '')
        ?.displayName;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      // margin: const EdgeInsets.only(left: 2, right: 2),
      // decoration: getDecoration(),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MSXUIConstants.px_12), // 圆角半径
        border: Border.all(color: context.cvColors().buttonBorder),
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row(
          //   children: [
          //     Text(
          //       _otcOrderDetailModel?.types == 1
          //           ? context.l10n().asset_seed_sell
          //           : context.l10n().asset_seed_buy,
          //       style: context.font16().copyWith(
          //           // color: dealType == context.l10n().asset_seed_buy
          //           //     ? context.cvColors().positive
          //           //     : context.cvColors().negative,
          //           color: context.cvColors().positive,
          //           fontWeight: FontWeight.w500),
          //     ),
          //     const SizedBox(width: 5),
          //     Padding(
          //       padding: const EdgeInsets.only(top: 3),
          //       child: Text(
          //         coinName ?? '',
          //         style: context.font16().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: FontWeight.w500),
          //       ),
          //     )
          //   ],
          // ),
          if(_otcOrderDetailModel!=null)
            _getOrderItem(context,
                title:context.l10n().msx_pay_c2c_buy_sell_type,
                value:MSXUserInfoManager().getUserInfo()?.userId?.toString() ==
                    _otcOrderDetailModel?.sellUserId
                    ? context.l10n().asset_seed_sell
                    : context.l10n().asset_seed_buy,valueColor:MSXUserInfoManager().getUserInfo()?.userId?.toString() ==
                    _otcOrderDetailModel?.sellUserId
                    ?context.cvColors().negative:context.cvColors().positive),
          const SizedBox(height: 12),
          _getOrderItem(context,
              title:context.l10n().on_chain_home_coin_title,
              value:_otcOrderDetailModel?.ad?.market?.split('-')[0]??''),
          const SizedBox(height: 12),
          _getOrderItem(context,
              title: context.l10n().red_packet_total_amount,
              value:
              '${_otcOrderDetailModel?.symbol ?? ''} ${_otcOrderDetailModel?.money?.toDecimalString() ?? ''}'),
          const SizedBox(height: 12),
          _getOrderItem(context,
              title: context.l10n().otc_price,
              value:
              '${_otcOrderDetailModel?.symbol ?? ''} ${_otcOrderDetailModel?.price?.toDecimalString() ?? ''}'),
          const SizedBox(height: 12),
          _getOrderItem(context,
              tipIconCall: Decimal.parse(fee) == Decimal.zero
                  ? null
                  : () {
                showBasicDialog(
                    context: context,
                    customContent: _getFeeDialogWidget(context),
                    positiveText: context.l10n().jc_sure);
              },
              title: context.l10n().count,
              value: _otcOrderDetailModel?.amount?.toDecimalString() ?? ''),
          // Container(
          //   margin: const EdgeInsets.only(top: 12),
          //   decoration: BoxDecoration(
          //     border: RDottedLineBorder(
          //       dottedLength: 4,
          //       dottedSpace: 2,
          //       bottom: BorderSide(
          //         color: context.cvColors().bgStrokeTertiaryLine,
          //       ),
          //     ),
          //   ),
          // ),
          const SizedBox(
            height: 12,
          ),
          MSXCommonDividerLine(
            color: context.cvColors().divideSecondLine,
          ),
          const SizedBox(
            height: 12,
          ),
          Visibility(
            visible: _otcOrderDetailModel?.status?.isShowPayInfo(
                sellUserId: _otcOrderDetailModel?.sellUserId) ??
                false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EasyRichText(
                    context.l10n().otc_buy_order_detail_wait_pay_tips.format([
                      '*${name.isNotEmpty ? name.substring(name.length - 1, name.length) : ''}',
                      _otcOrderDetailModel?.pays != null &&
                          _otcOrderDetailModel?.pays?.isNotEmpty == true
                          ? _otcOrderDetailModel?.pays![0].payName ?? ''
                          : ''
                    ]),
                    patternList: [
                      EasyRichTextPattern(
                          targetString:
                          '\\*${name.isNotEmpty ? name.substring(name.length - 1, name.length) : ''}',
                          style: context.font12().copyWith(
                            color: context.cvColors().main,
                          ))
                    ],
                    defaultStyle: context.font12().copyWith(
                      color: context.cvColors().textThird,
                    )),
                Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: _getOrderItem(context,
                      title: context.l10n().otc_buy_order_detail_receive_name_tip,
                      value: _otcOrderDetailModel?.pays?.isNotEmpty == true
                          ? _otcOrderDetailModel?.pays![0].realName
                          : '',
                      valueColor: context.cvColors().textFirst,
                      rightIcon: SvgPicture.asset(
                        context.asset('assets/p2p/icon_otc_order_detail_copy.svg',
                            noDark: true),
                        width: 16,
                        height: 16,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                      ), rightIconTapCall: () {
                        if (_otcOrderDetailModel?.pays?.isNotEmpty == true) {
                          Clipboard.setData(ClipboardData(
                              text: _otcOrderDetailModel?.pays![0].realName ?? ''));
                          XCMToast.success(context.l10n().copy_success);
                        }
                      }),
                ),
                const SizedBox(
                  height: 12,
                ),
                ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemBuilder: _itemBuilder,
                    shrinkWrap: true,
                    itemCount: _otcOrderDetailModel?.pays?.isNotEmpty == true
                        ? _otcOrderDetailModel?.pays![0].columns?.length ?? 0
                        : 0),
                // Container(
                //   margin: const EdgeInsets.only(top: 12),
                //   decoration: BoxDecoration(
                //     border: RDottedLineBorder(
                //       dottedLength: 4,
                //       dottedSpace: 2,
                //       bottom: BorderSide(
                //         color: context.cvColors().bgStrokeTertiaryLine,
                //       ),
                //     ),
                //   ),
                // ),
                MSXCommonDividerLine(
                  color: context.cvColors().divideSecondLine,
                ),
                const SizedBox(
                  height: 12,
                ),
              ],
            ),
          ),

          _getOrderItem(context,
              title:
              MSXUserInfoManager().userId == _otcOrderDetailModel?.sellUserId
                  ? context.l10n().otc_order_detail_buy_nick_name
                  : context.l10n().otc_buy_order_detail_nickname_tips,
              valueColor: context.cvColors().textFirst,
              value:
              MSXUserInfoManager().userId == _otcOrderDetailModel?.sellUserId
                  ? _otcOrderDetailModel?.buyUserId ==
                  _otcOrderDetailModel?.user?.simple?.userId
                  ? _otcOrderDetailModel?.user?.simple?.nickName
                  : _otcOrderDetailModel?.ad?.user?.simple?.nickName
                  : _otcOrderDetailModel?.sellUserId ==
                  _otcOrderDetailModel?.user?.simple?.userId
                  ? _otcOrderDetailModel?.user?.simple?.nickName
                  : _otcOrderDetailModel?.ad?.user?.simple?.nickName),
          Visibility(
            visible: _otcOrderDetailModel?.status?.isShowBuyer(
                sellUserId: _otcOrderDetailModel?.sellUserId) ??
                false,
            child: Column(
              children: [
                const SizedBox(
                  height: 12,
                ),
                _getOrderItem(context,
                    title:
                    context.l10n().otc_buy_order_detail_buy_real_name_tips,
                    valueColor: context.cvColors().textFirst,
                    value: _otcOrderDetailModel?.buyUserId ==
                        _otcOrderDetailModel?.user?.simple?.userId
                        ? _otcOrderDetailModel?.user?.simple?.realName
                        : _otcOrderDetailModel?.ad?.user?.simple?.realName)
              ],
            ),
          ),
          const SizedBox(
            height: 12,
          ),
          _getOrderItem(context,
              title: context.l10n().wallet_fiat_order_id,
              valueColor: context.cvColors().textFirst,
              value: '#${_otcOrderDetailModel?.id ?? ''}',
              rightIcon: SvgPicture.asset(
                context.asset('assets/p2p/icon_otc_order_detail_copy.svg',
                    noDark: true),
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcIn),
              ), rightIconTapCall: () {
                if (_otcOrderDetailModel?.pays?.isNotEmpty == true) {
                  Clipboard.setData(ClipboardData(
                      text: _otcOrderDetailModel?.id ?? ''));
                  XCMToast.success(context
                      .l10n()
                      .copy_success);
                }
              }
          ),
          Visibility(
            visible: _otcOrderDetailModel?.status?.isShowOrderTime(
                types: _otcOrderDetailModel?.types,
                sellUserId: _otcOrderDetailModel?.sellUserId) ??
                false,
            child: Column(
              children: [
                const SizedBox(
                  height: 12,
                ),
                _getOrderItem(context,
                    title: context.l10n().spot_create_order_time,
                    valueColor: context.cvColors().textFirst,
                    value: _otcOrderDetailModel?.createTime == null
                        ? ''
                        : DateFormat('yyyy-MM-dd HH:mm:ss').format(
                        DateTime.fromMillisecondsSinceEpoch(
                            _otcOrderDetailModel?.createTime ?? 0)))
              ],
            ),
          ),

          Visibility(
            visible: true,
            child: Column(
              children: [
                const SizedBox(
                  height: 12,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _otcOrderDetailModel?.types==0? context.l10n().wallet_fiat_deposit_payment_method:context.l10n().otc_payment_method,
                      style:context
                          .font14()
                          .copyWith(color: context.cvColors().textFirst),
                    ),
                    Row(
                      children: [
                        _otcOrderDetailModel?.pays?.isNotEmpty == true
                            ? Image.network(
                          _otcOrderDetailModel?.pays?[0].icon ?? '',
                          width: 16,
                          height: 16,
                        )
                            : Container(),
                        const SizedBox(width: 6,),
                        Text(
                          (_otcOrderDetailModel?.pays != null &&
                              _otcOrderDetailModel?.pays?.isNotEmpty == true)?
                          (_otcOrderDetailModel?.pays?[0].payName??''):'',
                          style: context.font14().copyWith(
                              color:  context.cvColors().textFirst,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    )
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    MSXColumnModel? model;
    if (_otcOrderDetailModel?.pays?.isNotEmpty == true) {
      model = _otcOrderDetailModel?.pays?[0].columns?[index];
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _getOrderItem(context,
          title: model?.columnName ?? '',
          value: model?.type == 1 ? model?.columnValue : '',
          valueColor: context.cvColors().textFirst,
          rightIcon: SvgPicture.asset(
            context.asset(
                model?.type == 1
                    ? "assets/p2p/icon_otc_order_detail_copy.svg"
                    : "assets/p2p/icon_otc_zxing_tag.svg",
                noDark: true),
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
                context.cvColors().iconFillColor, BlendMode.srcIn),
          ), rightIconTapCall: () {
            if (model?.type == 1) {
              Clipboard.setData(ClipboardData(text: model?.columnValue ?? ''));
              XCMToast.success(context.l10n().copy_success);
            } else {
              if (model?.columnValue?.isNotNullOrEmpty == true) {
                showBasicDialog(
                    context: context,
                    customContent: Screenshot(
                        controller: _screenshotController,
                        child: Image.network(model?.columnValue ?? '')),
                    positiveText: context.l10n().otc_order_detail_dialog_save_image,
                    positiveOnPressed: () {
                      _screenshotController.capture().then((value) {
                        if (value != null) {
                          MSXHostAppRepository()
                              .hostAppInfoApi
                              .downloadImg(uint8ListTob64(value)).then((onValue){
                                if(onValue){
                                  Navigator.of(context).pop();
                                }
                          });
                        }
                      }).onError((error, stackTrace) {
                      });
                    });
              } else {
                XCMToast.warning(context
                    .l10n()
                    .otc_order_detail_code_image_null); //otc_order_detail_code_image_null
              }
            }
          }),
    );
  }

  Widget _getOrderItem(BuildContext context,
      {required String title,
        VoidCallback? tipIconCall,
        String? value,
        Color? valueColor,
        Widget? rightIcon,
        VoidCallback? rightIconTapCall}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              title,
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textFirst),
            ),
            Offstage(
              offstage: tipIconCall == null,
              child: InkWell(
                onTap: () {
                  tipIconCall?.call();
                },
                child: Padding(
                  padding: const EdgeInsets.all(3.0),
                  child: Image.asset(
                      context.asset("assets/icons/tips_icon.webp"),
                      width: 14,
                      height: 14),
                ),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Text(
              value ?? '',
              style: context.font14().copyWith(
                  color: valueColor ?? context.cvColors().textFirst,
                  fontWeight: FontWeight.w500),
            ),
            rightIcon != null
                ? InkWell(
              onTap: () {
                rightIconTapCall?.call();
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: rightIcon,
              ),
            )
                : Container()
          ],
        )
      ],
    );
  }

  //数量的tips点击弹窗
  Widget _getFeeDialogWidget(BuildContext context) {
    //精度
    int coinDecimal = MSXP2pMarketConfigRepository()
        .getP2pMarketConfig(market: _otcOrderDetailModel?.ad?.market ?? '')
        ?.coinDecimal ??
        2;
    //单位
    String? unit = MSXCurrencyConfigRepository()
        .getCurrencyConfig(
        currency: MSXP2pMarketConfigRepository()
            .getP2pMarketConfig(
            market: _otcOrderDetailModel?.ad?.market ?? '')
            ?.symbol ??
            '')
        ?.displayName;

    //是否是商家
    bool isBusiness = MSXUserInfoManager().userId ==
        _otcOrderDetailModel?.ad?.user?.simple?.userId;
    bool isBuy = true;
    String content;
    if (_otcOrderDetailModel?.types == 0) {
      if (isBusiness) {
        isBuy = false;
      }
    } else {
      if (!isBusiness) {
        isBuy = false;
      }
    }
    if (isBusiness) {
      String feeStr =
          '${(_otcOrderDetailModel?.makerFee ?? '0').getPercentValue(digits: null)}%';
      if (isBuy) {
        content = context.l10n().fee_buy_note_tips2.format([feeStr]);
      } else {
        content = context.l10n().fee_sell_note_tips.format([feeStr]);
      }
    } else {
      String feeStr =
          '${(_otcOrderDetailModel?.takerFee ?? '0').getPercentValue(digits: null)}%';
      if (isBuy) {
        content = context.l10n().fee_buy_note_tips.format([feeStr]);
      } else {
        content = context.l10n().fee_ordering_note.format([feeStr]);
      }
    }
    Decimal totalValue = Decimal.parse(_otcOrderDetailModel?.amount ?? '0');
    Decimal fee = isBusiness
        ? Decimal.parse(_otcOrderDetailModel?.makerFee ?? '0')
        : Decimal.parse(_otcOrderDetailModel?.takerFee ?? '0');
    Decimal feeResult = (totalValue * fee).floor(scale: coinDecimal);
    Decimal realityAmount =
    isBuy ? (totalValue - feeResult) : (totalValue + feeResult);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isBuy ? context.l10n().buy_amount : context.l10n().sell_quantity,
            style: context.h3(),
          ),
          Text(
            '${totalValue.toString().toDecimalString(scale: coinDecimal) ?? ''} $unit',
            style: context.h3(),
          ),
        ],
      ),
      const SizedBox(
        height: 4,
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n().fee,
            style: context.h3(),
          ),
          Text(
            '${feeResult.toString().toDecimalString(scale: coinDecimal) ?? ''} $unit',
            style: context.h3(),
          ),
        ],
      ),
      const SizedBox(
        height: 4,
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isBuy
                ? context.l10n().actual_received_quantity
                : context.l10n().actual_deduction_quantity,
            style: context.h3(),
          ),
          Text(
            '${realityAmount.toString().toDecimalString(scale: coinDecimal) ?? ''} $unit',
            style: context.h3(),
          ),
        ],
      ),
      Container(
        width: double.infinity,
        height: 1,
        margin: const EdgeInsets.only(top: 20, bottom: 20),
        color: context.cvColors().bgStrokeTertiaryLine,
      ),
      Text(
        content,
        style: context
            .h3()
            .copyWith(color: context.cvColors().textFirst),
      )
    ]);
  }

  Decoration getDecoration() {
    return BoxDecoration(color: context.cvColors().bgFirst, boxShadow: [
      const BoxShadow(
        // color: context.cvColors().divideSecondLine,
        // blurRadius: 2, //阴影模糊程度
        // spreadRadius: 2, //阴影扩散程度
      )
    ]);
  }

  Widget _msg() {
    return InkWell(
      onTap: () {
        //跳转到聊天页面
        MSXP2pRouters.goP2pChat(context, widget.orderId);
      },
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 4),
              child: SvgPicture.asset(
                width: 20,
                height: 20,
                context.asset('assets/p2p/otc_contact_msg.svg', noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcIn),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: Offstage(
                offstage:
                _unreadMessageCount == 0 || _unreadMessageCount == null,
                child: Container(
                  alignment: Alignment.center,
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: context.cvColors().red,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '$_unreadMessageCount',
                    style: context
                        .font8()
                        .copyWith(color: context.cvColors().white),
                    // strutStyle: StrutStyle(forceStrutHeight: true),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _phone() {
    bool isUser =
        _otcOrderDetailModel?.user?.simple?.userId == MSXUserInfoManager().userId;
    bool hadPhone = (isUser
        ? _otcOrderDetailModel?.ad?.user?.simple?.mobile
        : _otcOrderDetailModel?.user?.simple?.mobile)
        .isNullOrBlank;
    return Offstage(
      offstage: hadPhone,
      child: InkWell(
        onTap: () {
          otcContactAlert(
            context,
            isSell:
            _otcOrderDetailModel?.sellUserId == MSXUserInfoManager().userId,
            name: isUser
                ? _otcOrderDetailModel?.ad?.user?.simple?.realName
                : _otcOrderDetailModel?.user?.simple?.realName,
            phone: isUser
                ? _otcOrderDetailModel?.ad?.user?.simple?.mobile
                : _otcOrderDetailModel?.user?.simple?.mobile,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: SvgPicture.asset(
            width: 20,
            height: 20,
            context.asset('assets/p2p/otc_contact_phone.svg', noDark: true),
            colorFilter: ColorFilter.mode(
                context.cvColors().iconFillColor, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }

  //底部按钮的点击事件
  void _getButtonClick({required MSXOrderBtn orderBtn}) {
    switch (orderBtn) {
      case MSXOrderBtn.cancel:
      case MSXOrderBtn.cancelCloseAppealing: //取消订单并关闭申诉
        showBasicDialog(
            context: context,
            hasSizeBox: false,
            customContent: MSXOtcRemindAlert(
              finishCallBack: () {
                context.popHybrid();
                doChangeOrderStatus(status: MSXP2pOrderStatus.cancel);
              },
              title: orderBtn == MSXOrderBtn.cancel
                  ? context.l10n().otc_order_detail_close_hint
                  : context.l10n().otc_cancel_order_too_many_tips,
              cbContent:
              _otcOrderDetailModel?.status == MSXP2pOrderStatus.waitReceive ||
                  _otcOrderDetailModel?.status ==
                      MSXP2pOrderStatus.orderInProgress
                  ? ''
                  : context.l10n().otc_confirm_notpay_forsell,
            ));
        break;
      case MSXOrderBtn.confirmCloseAppealing: //确认放行并关闭申述
      case MSXOrderBtn.confirm: //确认放行
        showBasicDialog(
            context: context,
            hasSizeBox: false,
            customContent: MSXOtcRemindAlert(
              finishCallBack: () {
                context.popHybrid();
                doChangeOrderStatus(status: MSXP2pOrderStatus.done);
              },
              title: context.l10n().otc_confirm_coin_sell,
              cbContent: context.l10n().otc_confirm_buy_tips,
            ));
        break;
      case MSXOrderBtn.payed: //我已付款
      case MSXOrderBtn.received: //我已收款
        doChangeOrderStatus(status: MSXP2pOrderStatus.waitConfirm);
        break;
      case MSXOrderBtn.appealing: //申诉
        MSXP2pRouters.goAppealPage(context,
            orderId: widget.orderId, type: _otcOrderDetailModel?.type);
        break;
      case MSXOrderBtn.appealingDetail: //申诉详情
        MSXP2pRouters.goAppealDetailPage(context,
            orderId: widget.orderId, type: _otcOrderDetailModel?.type);
        break;
      default:
    }
  }

  //修改订单状态
  void doChangeOrderStatus({required MSXP2pOrderStatus status}) {
    MSXLoading.show();
    _otcRepository
        .doChangeOrderStatus(id: widget.orderId, status: status)
        .then((value) {
      MSXLoading.dismiss();
      getOtcUnreadMessageCount();
      _getOrderDetail();
    }).onError((error, stackTrace) => MSXLoading.dismiss());
  }

  //获取未读消息数量
  void getOtcUnreadMessageCount() {
    _otcRepository
        .getP2pUnreadMessageCount(orderId: widget.orderId)
        .then((value) {
      if (mounted) {
        setState(() {
          _unreadMessageCount = value;
        });
      }
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      if (MSXUserInfoManager().isLogin()) {
        getOtcUnreadMessageCount();
        _getData();
      } else {}
    }
    if (event == LifecycleEvent.invisible) {
      _timer?.cancel();
    }
  }

  void _getData() {
    _getOrderDetail();
    _timer = Timer.periodic(const Duration(seconds: 2), (Timer timer) {
      _getOrderDetail();
    });
  }
}
