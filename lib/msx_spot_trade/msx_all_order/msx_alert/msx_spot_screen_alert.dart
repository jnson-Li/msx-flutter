import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_picker.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_alert/msx_spot_symbol_select_alert.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_widgets/msx_measure_size.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';

/// 排序选择
Future spotScreenSelect(BuildContext context,
    {List<MSXSpotMarketConfig?>? symbolList,
    MSXSpotMarketConfig? hasSelectSymbol,
    required MSXSpotTradeScreenType screenType,
    required ValueChanged<MSXScreenData> callBack,
    MSXSpotTradeSide? side,
    // MSXOrderType? orderType,
    // MSXOrderStatus? orderStatus,
    required DateTime startTime,
    required DateTime endTime,
      MSXBizType? bizType}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXSpotScreenDialog(
          screenType: screenType,
          symbolList: symbolList,
          callBack: callBack,
          hasSelectSymbol: hasSelectSymbol,
          side: side,
          bizType: bizType,
          // orderStatus: orderStatus,
          // orderType: orderType,
          startTime: startTime,
          endTime: endTime,
        );
      });
}

class MSXSpotScreenDialog extends StatefulWidget {
  const MSXSpotScreenDialog({
    super.key,
    required this.bizType,
    required this.screenType,
    this.symbolList,
    this.hasSelectSymbol,
    required this.callBack,
    this.side,
    required this.startTime,
    required this.endTime,
  });
  final MSXBizType? bizType;

  final ValueChanged<MSXScreenData> callBack;

  final MSXSpotTradeScreenType screenType;

  final List<MSXSpotMarketConfig?>? symbolList;

  final MSXSpotMarketConfig? hasSelectSymbol;
  final MSXSpotTradeSide? side; //方向
  // final MSXOrderType? orderType; //订单类型
  // final MSXOrderStatus? orderStatus; //订单状态

  final DateTime startTime;
  final DateTime endTime;

  @override
  State<MSXSpotScreenDialog> createState() => MSXSpotScreenDialogState();
}

class MSXSpotScreenDialogState extends State<MSXSpotScreenDialog> {
  MSXSpotMarketConfig? _hasSelectSymbol; //已选择的市场
  MSXSpotTradeSide? _side; //方向
  // MSXOrderType? _orderType; //订单类型
  // MSXOrderStatus? _orderStatus; //订单状态

  late DateTime _startTime;
  late DateTime _endTime;
  late bool _isLast7, _isLast30, _isLast90;

  double height = 540;

  @override
  void initState() {
    super.initState();
    _startTime = widget.startTime;
    _endTime = widget.endTime;
    setLastDayState();
    _side = widget.side;
    // _orderType = widget.orderType;
    // _orderStatus = widget.orderStatus;
    _hasSelectSymbol = widget.hasSelectSymbol;
  }

  setLastDayState() {
    _isLast7 = isLastNDay(7, _startTime, _endTime);
    _isLast30 = isLastNDay(30, _startTime, _endTime);
    _isLast90 = isLastNDay(90, _startTime, _endTime);
  }

  bool isLastNDay(int n, DateTime start, DateTime end) {
    final timePair = getSubtractDay(n);
    return start.millisecondsSinceEpoch ==
            timePair.first.millisecondsSinceEpoch &&
        end.millisecondsSinceEpoch == timePair.second.millisecondsSinceEpoch;
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.bizType == MSXBizType.stock ? context.l10n().all_stocks_list : context.l10n().spot_all_symbol;
    var listText = _hasSelectSymbol?.symbol == null
        ? type
        : _hasSelectSymbol?.displayName ?? '';

    return SafeArea(
      child: Container(
        height: height,
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
            0, 0, 0, MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            MSXMeasureSize(
              onChange: (size) {
                if (size != null) {
                  setState(() {
                    height = size.height;
                  });
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Container(
                  //   alignment: Alignment.centerRight,
                  //   child: Row(
                  //     children: [
                  //       Expanded(
                  //           child: Text(
                  //         context.l10n().screen,
                  //         style: context.h10().copyWith(
                  //             color: context.cvColors().textFirst),
                  //       )),
                  //       InkWell(
                  //         onTap: () {
                  //           Navigator.of(context).pop();
                  //         },
                  //         child: Image.asset(
                  //             width: 20,
                  //             height: 20,
                  //             context.asset(
                  //                 MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                  //       ),
                  //     ],
                  //   ),
                  // ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: MSXCommonDialogHeaderWidget(
                        title: context.l10n().screen,
                        isShowCloseBtn: false,
                      ),
                    ),
                  ),
                  Offstage(
                    offstage: widget.screenType == MSXSpotTradeScreenType.all,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(
                          height: 20,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: MSXUIConstants.commonPageMargin),
                          child: Text(
                            context.l10n().symbol,
                            style: context.font16().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                        // Container(
                        //   color: context.cvColors().bgStrokePrimaryLine,
                        //   height: 1,
                        //   margin: const EdgeInsets.only(top: 10),
                        //   width: double.infinity,
                        // ),
                        const SizedBox(
                          height: 16,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: MSXUIConstants.commonPageMargin),
                          child: InkWell(
                            onTap: () {
                              spotSymbolSelect(context,
                                  symbolList: widget.symbolList,
                                  hasSelectSymbol: _hasSelectSymbol,
                                  callBack: (value) {
                                setState(() {
                                  _hasSelectSymbol = value;
                                });
                              });
                            },
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: context.cvColors().divideFirstLine,
                                  width: 1,
                                ),
                              ),
                              height: 48,
                              child: Row(
                                children: [
                                  Expanded(
                                      child: Text(
                                        listText,
                                    style: context.font16().copyWith(
                                        fontWeight: MSXFontWeightXT.medium),
                                  )),
                                  SvgPicture.asset(
                                    context.asset(
                                        MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                                        noDark: true),
                                    colorFilter: ColorFilter.mode(
                                        context.cvColors().main,
                                        BlendMode.srcIn),
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: MSXUIConstants.px_20,
                        ),
                        MSXCommonDividerLine(
                          color: context.cvColors().borderSubtle,
                        )
                      ],
                    ),
                  ),
                  Offstage(
                    offstage: widget.screenType == MSXSpotTradeScreenType.other,
                    child: _getDirection(),
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.commonPageMargin),
                    child: Text(context.l10n().copytrade_date_time,
                        style: context
                            .h7()
                            .copyWith(color: context.cvColors().textFirst)),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.commonPageMargin),
                    child: Text(
                      context.l10n().date_filter_tips_three_month,
                      style: context
                          .h5()
                          .copyWith(color: context.cvColors().textSecond),
                    ),
                  ),
                  const SizedBox(
                    height: 20,
                  ),
                  // Container(
                  //   color: context.cvColors().bgStrokePrimaryLine,
                  //   height: 1,
                  //   margin: const EdgeInsets.only(top: 10),
                  //   width: double.infinity,
                  // ),
                  // const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.commonPageMargin),
                    child: Row(
                      children: [
                        Flexible(
                          flex: 1,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                final timePair = getSubtractDay(7);
                                _startTime = timePair.first;
                                _endTime = timePair.second;
                                setLastDayState();
                              });
                            },
                            child: Container(
                                height: 32,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 4, horizontal: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _isLast7
                                        ? context.cvColors().textFirst
                                        : context.cvColors().buttonBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: AutoSizeText(
                                    context.l10n().last_seven_day,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    maxLines: 1,
                                    style: context.font14().copyWith(
                                        color: context.cvColors().textFirst),
                                  ),
                                )),
                          ),
                        ),
                        const SizedBox(
                          width: 8,
                        ),
                        Flexible(
                          flex: 1,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                final timePair = getSubtractDay(30);
                                _startTime = timePair.first;
                                _endTime = timePair.second;
                                setLastDayState();
                              });
                            },
                            child: Container(
                                height: 32,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 4, horizontal: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _isLast30
                                        ? context.cvColors().textFirst
                                        : context.cvColors().buttonBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: AutoSizeText(
                                    context.l10n().last_month,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    maxLines: 1,
                                    style: context.font14().copyWith(
                                        color: context.cvColors().textFirst),
                                  ),
                                )),
                          ),
                        ),
                        const SizedBox(
                          width: 8,
                        ),
                        Flexible(
                          flex: 1,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                final timePair = getSubtractDay(90);
                                _startTime = timePair.first;
                                _endTime = timePair.second;
                                setLastDayState();
                              });
                            },
                            child: Container(
                                height: 32,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 4, horizontal: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _isLast90
                                        ? context.cvColors().textFirst
                                        : context.cvColors().buttonBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: AutoSizeText(
                                    context.l10n().last_three_month,
                                    overflow: TextOverflow.ellipsis,
                                    minFontSize: 1,
                                    maxLines: 1,
                                    style: context.font14().copyWith(
                                        color: context.cvColors().textFirst),
                                  ),
                                )),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.commonPageMargin),
                    child: Row(children: [
                      Flexible(
                        flex: 1,
                        child: InkWell(
                          onTap: () async {
                            showDatePickerForDate(context,
                                initialDateTime: _startTime, onConfirmBlock:
                                    (DateTime dateTime,
                                        List<int> selectedIndex) {
                              setState(() {
                                _startTime = dateTime.copyWith(
                                    hour: 0,
                                    minute: 0,
                                    second: 0,
                                    microsecond: 0,
                                    millisecond: 0);
                                setLastDayState();
                              });
                            });
                            // DateTime? pickedDate = await showDatePicker(
                            //     context: context,
                            //     initialDate: _startTime,
                            //     firstDate: DateTime(2000),
                            //     lastDate: DateTime(2100));
                            // if (pickedDate != null) {
                            //   setState(() {
                            //     _startTime = pickedDate.copyWith(
                            //         hour: 0,
                            //         minute: 0,
                            //         second: 0,
                            //         microsecond: 0,
                            //         millisecond: 0);
                            //     setLastDayState();
                            //   });
                            // } else {}
                          },
                          child: Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 4, horizontal: 12),
                              decoration: ShapeDecoration(
                                color: context.cvColors().bgSecond,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Center(
                                child: Text(
                                  DateFormat('yyyy-MM-dd').format(_startTime),
                                  style: context
                                      .font14()
                                      .copyWith(fontWeight: FontWeight.w500),
                                ),
                              )),
                        ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Container(
                        height: 2,
                        width: 24,
                        color: context.cvColors().textIconCommonQuaternary,
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Flexible(
                        flex: 1,
                        child: InkWell(
                          onTap: () async {
                            showDatePickerForDate(context,
                                initialDateTime: _endTime, onConfirmBlock:
                                    (DateTime dateTime,
                                        List<int> selectedIndex) {
                              setState(() {
                                _endTime = dateTime.copyWith(
                                    hour: 23,
                                    minute: 59,
                                    second: 59,
                                    microsecond: 999,
                                    millisecond: 999);
                                setLastDayState();
                              });
                            });
                            // DateTime? pickedDate = await showDatePicker(
                            //     context: context,
                            //     initialDate: _endTime,
                            //     firstDate: DateTime(2000),
                            //     lastDate: DateTime(2100));
                            // if (pickedDate != null) {
                            //   setState(() {
                            //     _endTime = pickedDate.copyWith(
                            //         hour: 23,
                            //         minute: 59,
                            //         second: 59,
                            //         millisecond: 999,
                            //         microsecond: 999);
                            //     setLastDayState();
                            //   });
                            // } else {}
                          },
                          child: Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 4, horizontal: 12),
                              decoration: ShapeDecoration(
                                color: context.cvColors().bgSecond,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Center(
                                child: Text(
                                  DateFormat('yyyy-MM-dd').format(_endTime),
                                  style: context
                                      .font14()
                                      .copyWith(fontWeight: FontWeight.w500),
                                ),
                              )),
                        ),
                      ),
                    ]),
                  ),
                  // Offstage(
                  //   offstage: widget.screenType != MSXScreenType.all,
                  //   child: _getOrderTypeState(),
                  // ),
                  const SizedBox(
                    height: 26,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: MSXUIConstants.commonPageMargin),
                    child: Row(
                      children: [
                        Expanded(
                            child: InkWell(
                          onTap: () {
                            setState(() {
                              _hasSelectSymbol = null;
                              _side = null;
                              // _orderType = null;
                              // _orderStatus = null;
                              var last30 = getSubtractDay(30);
                              _startTime = last30.first;
                              _endTime = last30.second;
                              setLastDayState();
                            });
                          },
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                color: context.cvColors().bgButtonGray,
                                borderRadius: BorderRadius.circular(1000)),
                            child: Text(
                              context.l10n().reset,
                              style: context.font16().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: MSXFontWeightXT.medium),
                            ),
                          ),
                        )),
                        const SizedBox(
                          width: 11,
                        ),
                        Expanded(
                            child: InkWell(
                          onTap: () {
                            widget.callBack(MSXScreenData(
                              hasSelectSymbol: _hasSelectSymbol,
                              side: _side,
                              // orderType: _orderType,
                              // orderStatus: _orderStatus,
                              startTime: _startTime,
                              endTime: _endTime,
                            ));
                            context.popHybrid();
                          },
                          child: Container(
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: context.cvColors().bgInversePrimary,
                                  borderRadius: BorderRadius.circular(1000)),
                              child: Text(
                                context.l10n().confirm,
                                style: context
                                    .cvColors()
                                    .textInverseMain
                                    .s16W500,
                              )),
                        )),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  //订单类型，状态
  Widget _getOrderTypeState() {
    return const Padding(
      padding: EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Text(
          //   context.l10n().order_type,
          //   style: context
          //       .h7()
          //       .copyWith(color: context.cvColors().textDisable),
          // ),
          // Container(
          //   color: context.cvColors().bgStrokePrimaryLine,
          //   height: 1,
          //   margin: const EdgeInsets.only(top: 10),
          //   width: double.infinity,
          // ),
          // const SizedBox(
          //   height: 13,
          // ),
          // Wrap(
          //   spacing: 33,
          //   children: [
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderType = null;
          //         });
          //       },
          //       isChecked: _orderType == null,
          //       cbAfter: Text(
          //         context.l10n().all,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderType = MSXOrderType.market;
          //         });
          //       },
          //       isChecked: _orderType == MSXOrderType.market,
          //       cbAfter: Text(
          //         context.l10n().market_order,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderType = MSXOrderType.limit;
          //         });
          //       },
          //       isChecked: _orderType == MSXOrderType.limit,
          //       cbAfter: Text(
          //         context.l10n().limit_order,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderType = MSXOrderType.profitLoss;
          //         });
          //       },
          //       isChecked: _orderType == MSXOrderType.profitLoss,
          //       cbAfter: Text(
          //         context.l10n().futures_tp_sl,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderType = MSXOrderType.tracking;
          //         });
          //       },
          //       isChecked: _orderType == MSXOrderType.tracking,
          //       cbAfter: Text(
          //         context.l10n().futures_tracking,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     )
          //   ],
          // ),
          // const SizedBox(
          //   height: 15,
          // ),
          // Text(
          //   context.l10n().status,
          //   style: context
          //       .h7()
          //       .copyWith(color: context.cvColors().textDisable),
          // ),
          // Container(
          //   color: context.cvColors().bgStrokePrimaryLine,
          //   height: 1,
          //   margin: const EdgeInsets.only(top: 10),
          //   width: double.infinity,
          // ),
          // const SizedBox(
          //   height: 13,
          // ),
          // Wrap(
          //   spacing: 33,
          //   children: [
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderStatus = null;
          //         });
          //       },
          //       isChecked: _orderStatus == null,
          //       cbAfter: Text(
          //         context.l10n().all,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderStatus = MSXOrderStatus.filled;
          //         });
          //       },
          //       isChecked: _orderStatus == MSXOrderStatus.filled,
          //       cbAfter: Text(
          //         context.l10n().spot_full_trade,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderStatus = MSXOrderStatus.partiallyFilled;
          //         });
          //       },
          //       isChecked: _orderStatus == MSXOrderStatus.partiallyFilled,
          //       cbAfter: Text(
          //         context.l10n().spot_partially_filled,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderStatus = MSXOrderStatus.canceled;
          //         });
          //       },
          //       isChecked: _orderStatus == MSXOrderStatus.canceled,
          //       cbAfter: Text(
          //         context.l10n().spot_canceled,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //     MSXCheckboxWithText(
          //       onChange: (value) {
          //         setState(() {
          //           _orderStatus = MSXOrderStatus.expired;
          //         });
          //       },
          //       isChecked: _orderStatus == MSXOrderStatus.expired,
          //       cbAfter: Text(
          //         context.l10n().welfare_center_coupon_status_expire,
          //         style: context.h8().copyWith(
          //             color: context.cvColors().textFirst,
          //             fontWeight: MSXFontWeightXT.medium),
          //       ),
          //     ),
          //   ],
          // )
        ],
      ),
    );
  }

  //方向布局
  Widget _getDirection() {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.commonPageMargin),
            child: Text(
              context.l10n().jc_direction,
              style: context
                  .font16()
                  .copyWith(color: context.cvColors().textFirst),
            ),
          ),
          // Container(
          //   color: context.cvColors().bgStrokePrimaryLine,
          //   height: 1,
          //   margin: const EdgeInsets.only(top: 10),
          //   width: double.infinity,
          // ),
          const SizedBox(
            height: 16,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.commonPageMargin),
            child: Row(
              children: [
                _getDirectionBtn(title: context.l10n().all, side: null),
                const SizedBox(
                  width: 6,
                ),
                _getDirectionBtn(
                    title: context.l10n().flutter_buy, side: MSXSpotTradeSide.buy),
                const SizedBox(
                  width: 6,
                ),
                _getDirectionBtn(
                    title: context.l10n().flutter_sell,
                    side: MSXSpotTradeSide.sell),
              ],
            ),
          ),
          const SizedBox(
            height: MSXUIConstants.px_20,
          ),
          MSXCommonDividerLine(
            color: context.cvColors().divideSecondLine,
          )
        ],
      ),
    );
  }

  Widget _getDirectionBtn({required String title, MSXSpotTradeSide? side}) {
    return Expanded(
        child: InkWell(
      onTap: () {
        setState(() {
          _side = side;
        });
      },
      child: Container(
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            // color: _side == side ? context.cvColors().mainA10 : context.cvColors().bgButtonGray,
            border: Border.all(
              color: _side == side
                  ? context.cvColors().textFirst
                  : context.cvColors().buttonBorder,
              width: 1,
            )),
        child: AutoSizeText(
          title,
          overflow: TextOverflow.ellipsis,
          minFontSize: 1,
          maxLines: 1,
          style: context.h3().copyWith(
              fontSize: 13,
              color: _side == side
                  ? context.cvColors().textFirst
                  : context.cvColors().textFirst),
        ),
      ),
    ));
  }
}
