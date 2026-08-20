import 'package:dartx/dartx.dart';
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/rendering.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_order/msx_date_picker.dart';
import 'package:msx/msx_biz/msx_timetable/msx_widget/msx_schedule_item_widget.dart';
import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_timetable/msx_model/msx_schedule_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXTimeTableMainPage extends StatefulWidget {
  const MSXTimeTableMainPage({super.key});

  @override
  State<MSXTimeTableMainPage> createState() => MSX_TimeTableMainPageState();
}

class MSX_TimeTableMainPageState extends State<MSXTimeTableMainPage> {
  final _nestScrollController = ScrollController(keepScrollOffset: false);

  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _selectedDay = DateTime.now();

  /// 元数据 yyyy-MM 对应的日程
  final _sourceData = <String, List<MSXScheduleModel>>{};

  /// 选择日期的日程
  List<MSXScheduleModel>? _currentData;

  @override
  void initState() {
    super.initState();
    _getData();
    _nestScrollController.addListener(() {
      final offset = _nestScrollController.offset;
      if (_nestScrollController.position.userScrollDirection ==
          ScrollDirection.reverse) {
        if (offset > 280 && _calendarFormat == CalendarFormat.month) {
          setState(() {
            _calendarFormat = CalendarFormat.week;
          });
        }
      } else {
        if (offset < 280 && _calendarFormat == CalendarFormat.week) {
          setState(() {
            _calendarFormat = CalendarFormat.month;
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _currentData;
    final monthNumber =
        getNumberOfWeeksInMonth(_selectedDay.year, _selectedDay.month);
    final double calendarHeight =
        124 + (_calendarFormat == CalendarFormat.week ? 40 : monthNumber * 40);
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().calendar),
      body: Column(
        children: [
          Expanded(
            child: ExtendedNestedScrollView(
              controller: _nestScrollController,
              onlyOneScrollInBody: true,
              pinnedHeaderSliverHeightBuilder: () {
                return 159;
              },
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverPersistentHeader(
                    delegate: MSXStickyWidgetDelegate(
                      child: PreferredSize(
                        preferredSize: const Size.fromHeight(280),
                        child: _descWidget(context),
                      ),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: MSXStickyWidgetDelegate(
                      child: PreferredSize(
                        preferredSize: Size.fromHeight(calendarHeight),
                        child: _calendarWidget(context),
                      ),
                    ),
                  ),
                ];
              },
              body: ListView.builder(
                itemCount: (data == null || data.isEmpty) ? 1 : data.length,
                itemBuilder: _itemBuilder,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _descWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 30),
      child: Stack(
        children: [
          Container(
            height: 250,
            alignment: Alignment.center,
            color: context.cvColors().bgStaticPrimaryBlack,
            child: Column(
              children: [
                const SizedBox(height: 40),
                Text(
                  context.l10n().calendar,
                  style: context.font30().copyWith(
                        color: context.cvColors().textWhite,
                        fontWeight: MSXFontWeightXT.medium,
                      ),
                ),
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    context.l10n().schedule_desc,
                    textAlign: TextAlign.center,
                    style: context.h1().copyWith(
                          color: context.cvColors().textWhite,
                        ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: -18,
            left: 33,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCube, noDark: true),
            ),
          ),
          Positioned(
            bottom: 10,
            right: 16,
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCube, noDark: true),
            ),
          ),
        ],
      ),
    );
  }

  // 日历
  Widget _calendarWidget(BuildContext context) {
    // 14 + 75 + 35 + (5|6) * 40
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            width: 1,
            color: context.cvColors().bgStrokeTertiaryLine,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedDay = DateTime.now();
                      });
                    },
                    child: SizedBox(
                      height: 45,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n().today,
                            style: context.h4().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXFontWeightXT.medium),
                          ),
                          Builder(builder: (context) {
                            final date = DateTime.now();
                            final weekday =
                                weekdayText(context, weekday: date.weekday);
                            return Text(
                              '${DateFormat('yyyy/MM/dd').format(date)}${weekday != null ? '($weekday)' : ''}',
                              style: context.h2(),
                            );
                          })
                        ],
                      ),
                    ),
                  ),
                  _arrowSwitchWidget(
                    context,
                    title: DateFormat('yyyy MM').format(_selectedDay),
                    titleStyle: context.h2(),
                    onTap: () {
                      showDatePickerForDate(
                        context,
                        initialDateTime: _selectedDay,
                        dateFormat: 'yyyy,MM',
                        minDateTime: DateTime(2011, 1, 1),
                        maxDateTime: DateTime(2031, 12, 31),
                        onConfirmBlock: (date, indexes) {
                          setState(() {
                            _selectedDay =
                                DateTime(date.year, date.month, date.day);
                          });
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TableCalendar(
              focusedDay: _selectedDay,
              firstDay: DateTime(2011, 1, 1),
              lastDay: DateTime(2031, 12, 31),
              currentDay: DateTime.now(),
              locale: MSXAppInfoManager().appInfo?.lang ?? 'en',
              calendarFormat: _calendarFormat,
              availableCalendarFormats: const {
                CalendarFormat.month: 'Month',
                CalendarFormat.week: 'Week',
              },
              headerVisible: false,
              rowHeight: 40,
              daysOfWeekHeight: 30,
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: context.h4().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: MSXFontWeightXT.medium,
                    ),
                weekendStyle: context.h4().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: MSXFontWeightXT.medium,
                    ),
              ),
              calendarStyle: CalendarStyle(
                markerSize: 4,
                markersMaxCount: 1,
                markersAnchor: 0,
                markerDecoration: BoxDecoration(
                    color: context.cvColors().main, shape: BoxShape.circle),
                outsideDaysVisible: false,
                defaultTextStyle: context.h3().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: MSXFontWeightXT.medium,
                    ),
                weekendTextStyle: context.h3().copyWith(
                      color: context.cvColors().textSecond,
                      fontWeight: MSXFontWeightXT.medium,
                    ),
                disabledTextStyle: context
                    .h3()
                    .copyWith(color: context.cvColors().textDisable),
                todayTextStyle: context.h3().copyWith(
                      color: context.cvColors().main,
                      fontWeight: MSXFontWeightXT.medium,
                    ),
                todayDecoration: const BoxDecoration(shape: BoxShape.circle),
                selectedTextStyle: context.h3().copyWith(
                      color: context.cvColors().main,
                      fontWeight: MSXFontWeightXT.medium,
                    ),
                selectedDecoration: BoxDecoration(
                    color: context.cvColors().mainA10, shape: BoxShape.circle),
              ),
              selectedDayPredicate: (day) {
                return isSameDay(_selectedDay, day);
              },
              onDaySelected: (selectedDay, focusedDay) {
                if (!isSameDay(_selectedDay, selectedDay)) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _currentData = _getScheduleAt(day: _selectedDay);
                  });
                }
              },
              onFormatChanged: (format) {
                if (_calendarFormat != format) {
                  setState(() {
                    _calendarFormat = format;
                  });
                }
              },
              onPageChanged: (focusedDay) {
                setState(() {
                  _selectedDay = focusedDay;
                  _currentData = _getScheduleAt(day: _selectedDay);
                });
                _getData();
              },
              eventLoader: (day) {
                return _getScheduleAt(day: day) ?? [];
              },
            ),
            const SizedBox(height: 5),
          ],
        ),
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    final data = _currentData;
    if (data == null || data.isEmpty) {
      return MSXEmptyDataWidget(prompt: context.l10n().no_agenda);
    } else {
      final item = data[index];
      return InkWell(
        onTap: () {
          final url = item.url;
          if (url != null && Uri.tryParse(url) != null) {
            pushToWebView(url: Uri.encodeFull(url));
          }
        },
        child: MSXScheduleItemWidget(model: item),
      );
    }
  }

  Widget _arrowSwitchWidget(BuildContext context,
      {required String title, TextStyle? titleStyle, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: titleStyle ?? context.font14Second().regular(),
          ),
          const SizedBox(width: 4),
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxCopyTradeArrowDown,
                noDark: true),
            width: 8,
            height: 8,
            colorFilter: ColorFilter.mode(
                context.cvColors().iconFillColor, BlendMode.srcIn),
          ),
        ],
      ),
    );
  }

  void _getData() {
    final time = DateFormat('yyyy-MM').format(_selectedDay);
    MSXHomeRepository().scheduleList(time: time).then((value) {
      setState(() {
        _sourceData[time] = value ?? [];
        _currentData = _getScheduleAt(day: _selectedDay);
      });
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 获取指定日期的日程
  List<MSXScheduleModel>? _getScheduleAt({required DateTime day}) {
    final monthStr = DateFormat('yyyy-MM').format(day);
    final monthData = _sourceData[monthStr];
    return monthData?.filter((element) {
      return isSameDay(day, element.time);
    }).toList();
  }
}
