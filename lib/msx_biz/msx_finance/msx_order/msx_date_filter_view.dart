import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_picker.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_typedef.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:intl/intl.dart';

class MSXDateTimeFilterView extends StatefulWidget {
  const MSXDateTimeFilterView(
      {super.key,
      required this.defaultDateRange,
      required this.onDatePicked,
      this.addSixMonth = false,
      this.padding = const EdgeInsets.symmetric(horizontal: 16)});

  //
  final Pair<DateTime, DateTime> defaultDateRange;

  //
  final CallBackParam<MSXFilterDateActionData> onDatePicked;

  //
  final bool addSixMonth;

  final EdgeInsetsGeometry padding;

  @override
  State<MSXDateTimeFilterView> createState() => MSX_DateTimeFilterViewState();
}

class MSX_DateTimeFilterViewState extends State<MSXDateTimeFilterView> {
  late DateTime _startTime;
  late DateTime _endTime;
  late bool _isLast7, _isLast30, _isLast90, _isLast180;

  @override
  void initState() {
    super.initState();
    _startTime = widget.defaultDateRange.first;
    _endTime = widget.defaultDateRange.second;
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
    _isLast180 = isLastNDay(180, _startTime, _endTime);
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> rowChildrens = [
      _oneFlexibleButton(
          title: context.l10n().last_seven_day,
          isSelected: _isLast7,
          onTap: () {
            setState(() {
              final timePair = getSubtractDay(7);
              _startTime = timePair.first;
              _endTime = timePair.second;
              setLastDayState();
            });
          }),
      const SizedBox(
        width: 8,
      ),
      _oneFlexibleButton(
          title: context.l10n().last_month,
          isSelected: _isLast30,
          onTap: () {
            setState(() {
              final timePair = getSubtractDay(30);
              _startTime = timePair.first;
              _endTime = timePair.second;
              setLastDayState();
            });
          }),
      const SizedBox(
        width: 8,
      ),
      _oneFlexibleButton(
          title: context.l10n().last_three_month,
          isSelected: _isLast90,
          onTap: () {
            setState(() {
              final timePair = getSubtractDay(90);
              _startTime = timePair.first;
              _endTime = timePair.second;
              setLastDayState();
            });
          }),
    ];
    if (widget.addSixMonth == true) {
      rowChildrens.addAll([
        const SizedBox(
          width: 8,
        ),
        _oneFlexibleButton(
            title: context.l10n().last_six_month,
            isSelected: _isLast180,
            onTap: () {
              setState(() {
                final timePair = getSubtractDay(180);
                _startTime = timePair.first;
                _endTime = timePair.second;
                setLastDayState();
              });
            }),
      ]);
    }
    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AutoSizeText(
            widget.addSixMonth == true
                ? context.l10n().date_filter_tips_six_month
                : context.l10n().date_filter_tips_three_month,
            style: context
                .font12()
                .copyWith(color: context.cvColors().textSecond),
            minFontSize: 8,
            maxLines: 1,
          ),
          const SizedBox(
            height: 20,
          ),
          //去掉下划线
          // Container(
          //   height: 1,
          //   color: context.cvColors().divideSecondLine,
          // ),
          // const SizedBox(
          //   height: 20,
          // ),
          Row(
            children: rowChildrens,
          ),
          const SizedBox(height: 16),
          Row(children: [
            Flexible(
              flex: 1,
              child: InkWell(
                onTap: () async {
                  showDatePickerForDate(context,
                      initialDateTime: _startTime,
                      maxDateTime: _endTime, onConfirmBlock:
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
                    height: 32,
                    padding:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    decoration: ShapeDecoration(
                      color: context.cvColors().bgSecond,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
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
                      initialDateTime: _endTime,
                      minDateTime: _startTime, onConfirmBlock:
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
                    height: 32,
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
                        style: context
                            .font14()
                            .copyWith(fontWeight: FontWeight.w500),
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
                    child: MSXCommonButton(
                      context.l10n().reset,
                      btnStyle: MSXCommonButtonStyle.gray,
                      onTap:() {
                        setState(() {
                          var last30 = getSubtractDay(30);
                          _startTime = last30.first;
                          _endTime = last30.second;
                          setLastDayState();
                          });
                        },
                    )

              //     MSXSquareJCButton(
              //   context.l10n().reset,
              //   textColor: context.cvColors().textFirst,
              //   height: 48,
              //   fontSize: MSXUIConstants.textSize15,
              //   onPressed: () {
              //     setState(() {
              //       var last30 = getSubtractDay(30);
              //       _startTime = last30.first;
              //       _endTime = last30.second;
              //       setLastDayState();
              //     });
              //   },
              //   backgroundColor: context.cvColors().bgButtonGray,
              // )
              ),
              const SizedBox(
                width: 12,
              ),
              Expanded(
                  child: MSXCommonButton(
                      context.l10n().confirm,
                      onTap: (){
                        widget.onDatePicked(MSXFilterDateActionData(_startTime, _endTime,
                        _isLast7, _isLast30, _isLast90, _isLast180));
                      },
                  )
                  // MSXSquareJCButton(context.l10n().confirm,
                  //     height: 48,
                  //     backgroundColor: context.cvColors().textFirst,
                  //     fontSize: MSXUIConstants.textSize15,
                  //     textColor: context.cvColors().textFirstWhiteBlack,
                  //     onPressed: () {
                  //   widget.onDatePicked(MSXFilterDateActionData(_startTime, _endTime,
                  //   _isLast7, _isLast30, _isLast90, _isLast180));
                  // })

              ),
            ],
          )
        ],
      ),
    );
  }

  Widget dateDialog(BuildContext context, Widget? child) {
    return DatePickerTheme(
        data: DatePickerThemeData(
          headerBackgroundColor: context.cvColors().main,
          dayBackgroundColor:
              MaterialStateProperty.resolveWith<Color>((states) {
            // 正常状态下的颜色
            if (states.contains(MaterialState.selected)) {
              // 如果按钮处于按下状态，则返回不同的颜色
              return context.cvColors().main; // 按下时的颜色
            }
            return Colors.transparent; // 正常状态下的颜色
          }),
          cancelButtonStyle: ButtonStyle(
            textStyle: MaterialStateProperty.all(
                TextStyle(color: context.cvColors().main)),
            backgroundColor: MaterialStateProperty.resolveWith<Color?>(
              (Set<MaterialState> states) {
                if (states.contains(MaterialState.selected) ||
                    states.contains(MaterialState.pressed)) {
                  return context.cvColors().mainA10;
                }
                return Colors.transparent;
              },
            ),
          ),
          confirmButtonStyle: ButtonStyle(
            textStyle: MaterialStateProperty.all(
                TextStyle(color: context.cvColors().textFirst)),
            backgroundColor: MaterialStateProperty.resolveWith<Color?>(
              (Set<MaterialState> states) {
                if (states.contains(MaterialState.selected) ||
                    states.contains(MaterialState.pressed)) {
                  return context.cvColors().mainA10;
                }
                return Colors.transparent;
              },
            ),
          ),
        ),
        child: child!);
  }

  //
  Widget _oneFlexibleButton({
    required String title,
    required bool isSelected,
    required GestureTapCallback onTap,
  }) {
    return Flexible(
      flex: 1,
      child: InkWell(
        onTap: onTap,
        child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
            // decoration: ShapeDecoration(
            //   // color: isSelected == true
            //   //     ? context.cvColors().mainA10
            //   //     : context.cvColors().bgButtonGray,
            //   shape: RoundedRectangleBorder(
            //       borderRadius: BorderRadius.circular(8)),
            // ),
            decoration: BoxDecoration(
              border: Border.all(
                color: isSelected
                    ? context.cvColors().textFirst
                    : context.cvColors().buttonBorder,
                width: 1,
              ),
              borderRadius: BorderRadius.circular(8), // 圆角半径
            ),
            child: Center(
              child: AutoSizeText(
                title,
                maxLines: 1,
                textAlign: TextAlign.center,
                // style: context.h3().copyWith(
                //     color: isSelected == true
                //         ? context.cvColors().main
                //         : context.cvColors().textDisable),
                style: context
                    .font14()
                    .copyWith(color: context.cvColors().textFirst),
              ),
            )),
      ),
    );
  }
}

// 近 n 天
Pair<DateTime, DateTime> getSubtractDay(int n) {
  DateTime now = DateTime.now();
  DateTime startDate = now
      .subtract(Duration(days: n - 1))
      .copyWith(hour: 0, minute: 0, second: 0, microsecond: 0, millisecond: 0);
  DateTime endDate = now.copyWith(
      hour: 23, minute: 59, second: 59, millisecond: 999, microsecond: 999);
  return Pair(startDate, endDate);
}

// utc-0 时间近 n 天
Pair<DateTime, DateTime> getUtcSubtractDay(int n) {
  DateTime now = DateTime.now().toUtc();
  DateTime startDate = now
      .subtract(Duration(days: n - 1))
      .copyWith(hour: 0, minute: 0, second: 0, microsecond: 0, millisecond: 0);
  DateTime endDate = now.copyWith(
      hour: 23, minute: 59, second: 59, millisecond: 999, microsecond: 999);
  return Pair(startDate, endDate);
}

// 获取最近时间的时间戳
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
  final bool isLast180;

  MSXFilterDateActionData(this.startDate, this.endDate, this.isLast7,
      this.isLast30, this.isLast90, this.isLast180);
}
