import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_picker.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_filter_view.dart';
import 'package:msx/msx_common/msx_typedef.dart';
import '../../msx_common/msx_common_enum.dart';

class MSXSideAndTimeSheet extends StatefulWidget {
  const MSXSideAndTimeSheet(
      {super.key,
      required this.defaultDateRange,
      required this.onDatePicked,
      required this.side,
      required this.sideTitleOne,
      required this.sideTitleTwo});

  final MSXFundsHistorySide side; //方向
  final String sideTitleOne;
  final String sideTitleTwo;
  final Pair<DateTime, DateTime> defaultDateRange;
  final CallBackParam<MSXFilterDateActionData> onDatePicked;

  @override
  State<MSXSideAndTimeSheet> createState() => MSXSideAndTimeSheetState();
}

class MSXSideAndTimeSheetState extends State<MSXSideAndTimeSheet> {
  late MSXFundsHistorySide _side; //方向
  late String sideTitleOne;
  late String sideTitleTwo;
  late DateTime _startTime;
  late DateTime _endTime;
  late bool _isLast7, _isLast30, _isLast90;

  @override
  void initState() {
    super.initState();
    _side = widget.side;
    _startTime = widget.defaultDateRange.first;
    _endTime = widget.defaultDateRange.second;
    sideTitleOne = widget.sideTitleOne;
    sideTitleTwo = widget.sideTitleTwo;
    setLastDayState();
  }

  bool isLastNDay(int n, DateTime start, DateTime end) {
    final timePair = getSubtractDay(n);
    return start.millisecondsSinceEpoch ==
            timePair.first.millisecondsSinceEpoch &&
        end.millisecondsSinceEpoch == timePair.second.millisecondsSinceEpoch;
  }

  setLastDayState() {
    _isLast7 = isLastNDay(7, _startTime, _endTime);
    _isLast30 = isLastNDay(30, _startTime, _endTime);
    _isLast90 = isLastNDay(90, _startTime, _endTime);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: MSXUIConstants.px_20,
        right: MSXUIConstants.px_20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n().jc_direction,
                style: context
                    .font16()
                    .copyWith(color: context.cvColors().textFirst),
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

              Row(
                children: [
                  _getDirectionBtn(
                      title: context.l10n().all, side: MSXFundsHistorySide.all),
                  const SizedBox(
                    width: 6,
                  ),
                  _getDirectionBtn(
                      title: sideTitleOne, side: MSXFundsHistorySide.sideOne),
                  const SizedBox(
                    width: 6,
                  ),
                  _getDirectionBtn(
                      title: sideTitleTwo, side: MSXFundsHistorySide.sideTwo),
                ],
              ),
            ],
          ),
          const SizedBox(
            height: MSXUIConstants.px_20,
          ),
          MSXCommonDividerLine(
            color: context.cvColors().divideSecondLine,
          ),
          const SizedBox(
            height: 20,
          ),
          Text(
            context.l10n().copytrade_date_time,
            style:
                context.font16().copyWith(color: context.cvColors().textFirst),
          ),
          const SizedBox(
            height: 10,
          ),
          Text(
            context.l10n().date_filter_tips_three_month,
            style:
                context.font12().copyWith(color: context.cvColors().textSecond),
            maxLines: 1,
          ),
          // const SizedBox(
          //   height: 10,
          // ),
          // Container(
          //   height: 1,
          //   color: context.cvColors().bgStrokePrimaryLine,
          // ),
          const SizedBox(
            height: 16,
          ),
          Row(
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
                      height: 36,
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 12),
                      // decoration: ShapeDecoration(
                      //   color: _isLast7
                      //       ? context.cvColors().mainA10
                      //       : context.cvColors().bgButtonGray,
                      //   shape: RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.circular(8)),
                      // ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _isLast7
                              ? context.cvColors().textFirst
                              : context.cvColors().buttonBorder,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          context.l10n().last_seven_day,
                          style: context
                              .font14()
                              .copyWith(color: context.cvColors().textFirst),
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
                      height: 36,
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 12),
                      // decoration: ShapeDecoration(
                      //   color: _isLast30
                      //       ? context.cvColors().mainA10
                      //       : context.cvColors().bgButtonGray,
                      //   shape: RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.circular(5)),
                      // ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _isLast30
                              ? context.cvColors().textFirst
                              : context.cvColors().buttonBorder,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          context.l10n().last_month,
                          style: context
                              .font14()
                              .copyWith(color: context.cvColors().textFirst),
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
                      height: 36,
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 12),
                      // decoration: ShapeDecoration(
                      //   color: _isLast90
                      //       ? context.cvColors().mainA10
                      //       : context.cvColors().bgButtonGray,
                      //   shape: RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.circular(5)),
                      // ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: _isLast90
                              ? context.cvColors().textFirst
                              : context.cvColors().buttonBorder,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          context.l10n().last_three_month,
                          style: context
                              .font14()
                              .copyWith(color: context.cvColors().textFirst),
                        ),
                      )),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(children: [
            Flexible(
              flex: 1,
              child: InkWell(
                onTap: () async {
                  showDatePickerForDate(context, initialDateTime: _startTime,
                      onConfirmBlock:
                          (DateTime dateTime, List<int> selectedIndex) {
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
                },
                child: Container(
                    height: 36,
                    padding:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    // decoration: ShapeDecoration(
                    //   color: context.cvColors().bgSecond,
                    //   shape: RoundedRectangleBorder(
                    //       borderRadius: BorderRadius.circular(8)),
                    // ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: context.cvColors().buttonBorder,
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        DateFormat('yyyy-MM-dd').format(_startTime),
                        style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w500),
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
                  showDatePickerForDate(context, initialDateTime: _endTime,
                      onConfirmBlock:
                          (DateTime dateTime, List<int> selectedIndex) {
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
                },
                child: Container(
                    height: 36,
                    padding:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    decoration: ShapeDecoration(
                      color: context.cvColors().bgSecond,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Center(
                      child: Text(
                        DateFormat('yyyy-MM-dd').format(_endTime),
                        style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w500),
                      ),
                    )),
              ),
            ),
          ]),
          const SizedBox(
            height: 28,
          ),
          Row(
            children: [
              Expanded(
                  child: MSXGeneralButton(
                label: context.l10n().reset,
                style: MSXGeneralButtonStyle.secondary,
                expanded: true,
                onTap: () {
                  setState(() {
                    var last30 = getSubtractDay(30);
                    _startTime = last30.first;
                    _endTime = last30.second;
                    _side = MSXFundsHistorySide.all;
                    setLastDayState();
                  });
                },
              )),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                  child: MSXGeneralButton(
                label: context.l10n().confirm,
                style: MSXGeneralButtonStyle.primary,
                expanded: true,
                onTap: () {
                  widget.onDatePicked(MSXFilterDateActionData(_startTime, _endTime,
                      _isLast7, _isLast30, _isLast90, _side));
                },
              )),
              // Expanded(
              //     child: MSXSquareJCButton(
              //   context.l10n().reset,
              //   onPressed: () {
              //     setState(() {
              //       var last30 = getSubtractDay(30);
              //       _startTime = last30.first;
              //       _endTime = last30.second;
              //       _side = MSXFundsHistorySide.all;
              //       setLastDayState();
              //     });
              //   },
              //   backgroundColor: context.cvColors().bgSecond,
              //   textColor: context.cvColors().textFirst,
              //   fontSize: MSXUIConstants.textSize15,
              // )),
              // const SizedBox(
              //   width: 12,
              // ),
              // Expanded(
              //     child: MSXSquareJCButton(context.l10n().confirm,
              //         textColor: context.cvColors().textFirstWhiteBlack,
              //         fontSize: MSXUIConstants.textSize15, onPressed: () {
              //   widget.onDatePicked(MSXFilterDateActionData(_startTime, _endTime,
              //       _isLast7, _isLast30, _isLast90, _side));
              // })),
            ],
          )
        ],
      ),
    );
  }

  Widget _getDirectionBtn(
      {required String title, required MSXFundsHistorySide side}) {
    return Expanded(
        child: InkWell(
      onTap: () {
        setState(() {
          _side = side;
        });
      },
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(
            color: _side == side
                ? context.cvColors().textFirst
                : context.cvColors().buttonBorder,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          title,
          style: context.h3().copyWith(color: context.cvColors().textFirst
              // color: _side == side
              //     ? context.cvColors().main
              //     : context.cvColors().textDisable
              ),
        ),
      ),
    ));
  }
}

//  获取最近时间的时间戳
// 开始时间是 0:0:0
// 结束时间是 23:59:59
Pair<DateTime, DateTime>? getRangeDay(DateTime start, DateTime end) {
  DateTime startDate = start.copyWith(
      hour: 0, minute: 0, second: 0, microsecond: 0, millisecond: 0);
  DateTime endDate =
      end.copyWith(hour: 23, minute: 59, second: 59, millisecond: 999);
  return Pair(startDate, endDate);
}

class MSXFilterDateActionData {
  final DateTime startDate;
  final DateTime endDate;
  final bool isLast7;
  final bool isLast30;
  final bool isLast90;
  final MSXFundsHistorySide side;

  MSXFilterDateActionData(this.startDate, this.endDate, this.isLast7,
      this.isLast30, this.isLast90, this.side);
}
