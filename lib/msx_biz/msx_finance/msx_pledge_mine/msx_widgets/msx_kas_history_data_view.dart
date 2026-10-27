import 'dart:async';
import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:msx/msx_widgets/msx_item_choose_dialog.dart';
import 'package:msx/msx_widgets/msx_dropdown_button.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_kas_statistic_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCKasHistoryDataWidget extends ConsumerStatefulWidget {
  const MSXJCKasHistoryDataWidget({
    super.key,
    required this.monthGroupModels,
  });

  final List<MSXJCKasMonthGroupModel> monthGroupModels;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCKasHistoryDataWidgetState();
  }
}

class MSX_JCKasHistoryDataWidgetState
    extends ConsumerState<MSXJCKasHistoryDataWidget> {
  late bool _showKasPrice = true;
  late bool _showDailyAverage = true;
  late bool _showAllPower = true;
  late MSXJCRecentType _recentType = MSXJCRecentType.oneMonth;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> columnChildren = [];
    columnChildren.add(
      rowTwoTitleWidget(
        context: context,
        leftTitle: context.l10n().history_data,
      ),
    );
    columnChildren.add(
      const SizedBox(
        height: 10,
      ),
    );
    columnChildren.add(
      _kasLineChart(),
    );
    return Container(
      margin: const EdgeInsets.only(top: 24, bottom: 34),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _kasLineChart() {
    return Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1),
          border: Border.all(color: context.cvColors().bgInputBoxBg, width: 1)),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          // KAS Charts
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              rowTwoTitleWidget(
                context: context,
                leftTitle: context.l10n().kas_charts_title,
              ),
              MSXJCDropdownButton(
                title: _recentType.title(context),
                textStyle: context.h4().copyWith(
                      color: context.cvColors().textDisable,
                      fontWeight: FontWeight.w400,
                      height: 1,
                    ),
                onTap: () {
                  List<String> chooseList = [
                    MSXJCRecentType.oneMonth.title(context),
                    MSXJCRecentType.threeMonth.title(context),
                    MSXJCRecentType.sixMonth.title(context),
                    MSXJCRecentType.oneYear.title(context),
                  ];
                  showItemChooseDialog(context,
                          list: chooseList, selectedIndex: _recentType.value)
                      .then((value) {
                    MSXJCRecentType recentType =
                        MSXJCRecentType.fromValue(value["index"]);
                    setState(() {
                      _recentType = recentType;
                    });
                  });
                },
              ),
            ],
          ),
          //
          const SizedBox(
            height: 12,
          ),
          //
          MSXJCKasLineChart(
            monthGroupModels: widget.monthGroupModels,
            recentType: _recentType,
            showKasPrice: _showKasPrice,
            showDailyAverage: _showDailyAverage,
            showAllPower: _showAllPower,
          ),
          //
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // KAS 价格
                _oneChartTip(
                    title: context.l10n().kas_price,
                    iconPath: MsximageAsset.assetSvgMsxIconsChartsIconBlue,
                    isSelected: _showKasPrice,
                    onTap: () {
                      setState(() {
                        _showKasPrice = !_showKasPrice;
                      });
                    }),
                const SizedBox(
                  width: 15,
                ),
                // 平均日收益/T
                _oneChartTip(
                    title: context.l10n().daily_average,
                    iconPath: MsximageAsset.assetSvgMsxIconsChartsIconOrange,
                    isSelected: _showDailyAverage,
                    onTap: () {
                      setState(() {
                        _showDailyAverage = !_showDailyAverage;
                      });
                    }),
                const SizedBox(
                  width: 15,
                ),
                // 全网算力
                _oneChartTip(
                    title: context.l10n().all_power,
                    iconPath: MsximageAsset.assetSvgMsxIconsChartsIconGreen,
                    isSelected: _showAllPower,
                    onTap: () {
                      setState(() {
                        _showAllPower = !_showAllPower;
                      });
                    }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _oneChartTip({
    required String title,
    required String iconPath,
    required bool isSelected,
    required GestureTapCallback onTap,
  }) {
    Color textColor = isSelected
        ? context.cvColors().textFirst
        : context.cvColors().textIconCommonQuaternary;
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    String unSelectedIconPath = isDark
        ? MsximageAsset.assetSvgMsxIconsChartsIconUnselectedDark
        : MsximageAsset.assetSvgMsxIconsChartsIconUnselected;
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          SvgPicture.asset(
            context.asset(isSelected ? iconPath : unSelectedIconPath,
                noDark: true),
            width: 11,
            height: 5,
          ),
          const SizedBox(
            width: 3,
          ),
          Text(
            title,
            style: context.font12().copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
          ),
        ],
      ),
    );
  }
}

class MSXJCKasLineChart extends StatefulWidget {
  const MSXJCKasLineChart({
    super.key,
    required this.monthGroupModels,
    required this.recentType,
    required this.showKasPrice,
    required this.showDailyAverage,
    required this.showAllPower,
  });

  final List<MSXJCKasMonthGroupModel> monthGroupModels;
  final MSXJCRecentType recentType;
  final bool showKasPrice;
  final bool showDailyAverage;
  final bool showAllPower;

  @override
  State<MSXJCKasLineChart> createState() => MSX_JCKasLineChartState();
}

class MSX_JCKasLineChartState extends State<MSXJCKasLineChart> {
  MSXJCRecentType get _recentType {
    return widget.recentType;
  }

  //
  final int _digits = 4;
  // 所有的点
  late List<MSXJCKasMonthGroupModel> _truncatedArray = [];
  // 云算力的点
  late List<FlSpot> _powerSpots = [];
  // 平均日收益的点
  late List<FlSpot> _averageSpots = [];
  // 云算力的点
  late List<FlSpot> _kasSpots = [];
  // 定时器
  late Timer? _timer;
  // 倒计时时间
  int _countdown = 0;
  // 点击选中的点
  late List<TouchLineBarSpot>? _lineBarSpots;
  // X分组最大数
  late double _maxX = 5;
  // Y分组最大数
  late int _maxY = 10;
  //
  final _dateFormat = DateFormat('MM/dd');

  @override
  void initState() {
    super.initState();
    _startCountdown();
    _lineBarSpots = [];
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer();
  }

  void _analysisData() {
    if (widget.monthGroupModels.isEmpty) {
      return;
    }
    final lastModel = widget.monthGroupModels.last;
    DateTime lastDateTime = DateTime.parse(lastModel.date ?? "");
    int totalDays = _daysInMonth(lastDateTime);
    double maxX = 0;
    if (_recentType == MSXJCRecentType.oneMonth) {
      maxX = 1 + ((lastModel.models?.length ?? 0) / totalDays);
    } else if (_recentType == MSXJCRecentType.threeMonth) {
      maxX = 3 + ((lastModel.models?.length ?? 0) / totalDays);
    } else if (_recentType == MSXJCRecentType.sixMonth) {
      maxX = 5 + ((lastModel.models?.length ?? 0) / totalDays);
    } else if (_recentType == MSXJCRecentType.oneYear) {
      maxX = 11 + ((lastModel.models?.length ?? 0) / totalDays);
    } else {
      maxX = 5 + ((lastModel.models?.length ?? 0) / totalDays);
    }
    // 如果返回的数据不足以显示一个月、三个月、六个月、或者一年的
    int maxXInt = maxX.ceilToDouble().toInt();
    if (maxXInt >= widget.monthGroupModels.length) {
      maxX = (widget.monthGroupModels.length - 1) +
          ((lastModel.models?.length ?? 0) / totalDays);
      maxXInt = maxX.ceilToDouble().toInt();
    }
    setState(() {
      _maxX = maxX;
    });
    double maxY = 0;
    List<FlSpot> kasSpots = [];
    List<FlSpot> averageSpots = [];
    List<FlSpot> powerSpots = [];
    int index = widget.monthGroupModels.length - maxXInt;
    index = index < 0 ? 0 : index;
    // 截取几个月的数据
    List<MSXJCKasMonthGroupModel> truncatedArray =
        widget.monthGroupModels.sublist(index);
    List<MSXJCKasStatisticModel> allStatisticModels = [];
    for (var element in truncatedArray) {
      allStatisticModels.addAll(element.models ?? []);
    }
    // price
    MSXJCKasStatisticModel? maxPriceModel =
        allStatisticModels.reduce((currentMax, element) {
      final currentPrice = currentMax.price?.toDouble() ?? 0;
      final elementPrice = element.price?.toDouble() ?? 0;
      return currentPrice > elementPrice ? currentMax : element;
    });
    double maxPrice = (maxPriceModel.price?.toDouble() ?? 1) * 100;
    // 找到dailyReward最大的模型
    MSXJCKasStatisticModel? maxDailyRewardModel =
        allStatisticModels.reduce((currentMax, element) {
      final currentDailyReward = currentMax.dailyReward?.toDouble() ?? 0;
      final elementDailyReward = element.dailyReward?.toDouble() ?? 0;
      return currentDailyReward > elementDailyReward ? currentMax : element;
    });
    double dailyRewardScale =
        (maxDailyRewardModel.dailyReward?.toDouble() ?? 1) / maxPrice;
    // hashRate
    MSXJCKasStatisticModel? maxHashRateModel =
        allStatisticModels.reduce((currentMax, element) {
      final currentPrice = currentMax.hashRate?.toDouble() ?? 0;
      final elementPrice = element.hashRate?.toDouble() ?? 0;
      return currentPrice > elementPrice ? currentMax : element;
    });
    double hashRateScale =
        (maxHashRateModel.hashRate?.toDouble() ?? 1) / maxPrice;
    for (int mmindex = 0; mmindex < truncatedArray.length; mmindex++) {
      final element = truncatedArray[mmindex];
      DateTime elementDateTime = DateTime.parse(element.date ?? "");
      int elementTotalDays = _daysInMonth(elementDateTime);
      late List<MSXJCKasStatisticModel> models =
          element.models?.reversed.toList() ?? [];
      for (int index = 0; index < models.length; index++) {
        final kasStatisticModel = models[index];
        // X轴的点
        double xValue =
            (mmindex + index * (1 / elementTotalDays)).decimal.toDouble();
        // KAS价格的点
        double yValueKasPrice =
            ((kasStatisticModel.price?.toDouble() ?? 0.0) * 100)
                .decimal
                .toDouble();
        // 平均日收益的点
        double yValueDailyReward =
            ((kasStatisticModel.dailyReward?.toDouble() ?? 0.0) /
                    dailyRewardScale)
                .decimal
                .toDouble();
        // 云算力的点
        double yValueHashRate =
            ((kasStatisticModel.hashRate?.toDouble() ?? 0.0) / hashRateScale)
                .decimal
                .toDouble();

        kasSpots.add(
          FlSpot(xValue, yValueKasPrice),
        );
        averageSpots.add(
          FlSpot(xValue, yValueDailyReward),
        );
        powerSpots.add(
          FlSpot(xValue, yValueHashRate),
        );
        double maxNumber =
            max(max(yValueKasPrice, yValueDailyReward), yValueHashRate)
                .decimal
                .scaleString(digits: _digits, mode: MSXRoundingMode.ceil)
                .toDouble();
        maxY = maxNumber > maxY ? maxNumber : maxY;
      }
    }
    setState(() {
      _maxY = maxY % 1 == 0 ? maxY.toInt() : (maxY.toInt() + 1);
      _kasSpots = kasSpots;
      _averageSpots = averageSpots;
      _powerSpots = powerSpots;
      _truncatedArray = truncatedArray;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.monthGroupModels.isEmpty) {
      return const SizedBox();
    }
    _analysisData();
    return Stack(
      children: [
        AspectRatio(
          aspectRatio: 1.70,
          child: Padding(
            padding: EdgeInsets.zero,
            child: LineChart(
              mainData(),
            ),
          ),
        ),
        tipDataView(),
      ],
    );
  }

  MSXJCKasStatisticModel? getKasStatisticModel(double xValueSpots) {
    int mmindex = xValueSpots.toInt();
    if (mmindex < 0 || mmindex > _truncatedArray.length) {
      return null;
    }
    final elementModel = _truncatedArray[mmindex];
    if (elementModel.models == null || elementModel.models!.isEmpty) {
      return null;
    }
    DateTime elementDateTime = DateTime.parse(elementModel.date ?? "");
    int elementTotalDays = _daysInMonth(elementDateTime);
    late MSXJCKasStatisticModel kasStatisticModel = MSXJCKasStatisticModel();
    final models = elementModel.models?.reversed.toList() ?? [];
    for (int index = 0; index < models.length; index++) {
      double xValue =
          (mmindex + index * (1 / elementTotalDays)).decimal.toDouble();
      if (xValue == xValueSpots) {
        kasStatisticModel = models[index];
        break;
      }
    }
    return kasStatisticModel;
  }

  // 气泡浮窗
  Widget tipDataView() {
    if (_lineBarSpots == null || _lineBarSpots!.isEmpty) {
      return const SizedBox();
    }
    double xValueSpots = _lineBarSpots?.first.x ?? 0;
    bool isLeftSide = xValueSpots > _maxX / 2;
    final kasStatisticModel = getKasStatisticModel(xValueSpots);
    if (kasStatisticModel == null) {
      return const SizedBox();
    }
    if (kasStatisticModel.date.isNullOrEmpty) {
      return const SizedBox();
    }
    String price = (kasStatisticModel.price?.toDouble() ?? 0)
        .decimal
        .scaleString(digits: _digits);
    //
    String dailyReward = (kasStatisticModel.dailyReward?.toDouble() ?? 0)
        .decimal
        .scaleString(digits: _digits);
    //
    String hashRate = (kasStatisticModel.hashRate?.toDouble() ?? 0)
        .decimal
        .scaleString(digits: _digits);
    List<Widget> columnChildrens = [
      Text(
        kasStatisticModel.date ?? "",
        style: context.font12().copyWith(
              color: context.cvColors().textDisable,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
      ),
      const SizedBox(
        height: 12,
      ),
    ];
    if (widget.showKasPrice == true) {
      columnChildrens.addAll([
        _oneDataView(
            // KAS 价格
            title: context.l10n().kas_price,
            value: "$price USD",
            iconPath: MsximageAsset.assetSvgMsxIconsChartsIconBlue),
        const SizedBox(
          height: 10,
        ),
      ]);
    }
    if (widget.showDailyAverage == true) {
      columnChildrens.addAll([
        _oneDataView(
            // 平均日收益/T
            title: context.l10n().daily_average,
            value: "$dailyReward KAS/${context.l10n().day}",
            iconPath: MsximageAsset.assetSvgMsxIconsChartsIconOrange),
        const SizedBox(
          height: 10,
        ),
      ]);
    }
    if (widget.showAllPower == true) {
      columnChildrens.addAll([
        _oneDataView(
            // 全网算力
            title: context.l10n().all_power,
            value: "$hashRate PH/s",
            iconPath: MsximageAsset.assetSvgMsxIconsChartsIconGreen),
        const SizedBox(
          height: 10,
        ),
      ]);
    }
    return Positioned(
      left: isLeftSide ? 22 : null,
      right: !isLeftSide ? 0 : null,
      top: 0,
      child: Visibility(
        visible: _countdown > 0,
        child: Listener(
          onPointerDown: (details) {
            setState(() {
              _countdown = 0;
            });
          },
          child: Container(
            padding:
                const EdgeInsets.only(top: 12, bottom: 2, left: 8, right: 8),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius: const BorderRadius.all(Radius.circular(3)),
              boxShadow: [
                BoxShadow(
                  color: context.cvColors().blackWhiteA8,
                  blurRadius: 2,
                  spreadRadius: 2,
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: columnChildrens,
            ),
          ),
        ),
      ),
    );
  }

  Widget _oneDataView({
    required String title,
    required String value,
    required String iconPath,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SvgPicture.asset(
              context.asset(iconPath, noDark: true),
              width: 11,
              height: 5,
            ),
            const SizedBox(
              width: 3,
            ),
            Text(
              value,
              style: context.font12().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500,
                    height: 1,
                  ),
            ),
          ],
        ),
        const SizedBox(
          height: 2,
        ),
        Text(
          title,
          style: context.font12().copyWith(
                color: context.cvColors().textDisable,
                fontWeight: FontWeight.w400,
                height: 1,
              ),
        ),
      ],
    );
  }

  Widget bottomTitleWidgets(double value, TitleMeta meta) {
    TextStyle style = context.font8().copyWith(
          color: context.cvColors().textIconCommonQuaternary,
          fontWeight: FontWeight.w400,
          height: 1,
        );
    String textValue = "";
    if (_recentType == MSXJCRecentType.oneMonth) {
      final kasStatisticModel = getKasStatisticModel(value);
      if (kasStatisticModel != null) {
        if (kasStatisticModel.date.isNotNullOrEmpty) {
          DateTime originalDate = DateTime.parse(kasStatisticModel.date ?? "");
          textValue = _dateFormat.format(originalDate);
        }
      }
    } else {
      if (value % 1 == 0) {
        int valueInt = value.toInt();
        if (_truncatedArray.isNotEmpty && valueInt < _truncatedArray.length) {
          final model = _truncatedArray[valueInt];
          textValue = model.yyMM ?? "";
        }
      }
    }
    return SideTitleWidget(
      axisSide: meta.axisSide,
      child: Text(textValue, style: style),
    );
  }

  Widget leftTitleWidgets(double value, TitleMeta meta) {
    int segmentNum = getLeftStep();
    String text = "";
    if (value % segmentNum == 0) {
      text = "${value.toInt()}";
    }
    return Text(text,
        style: context.font8().copyWith(
              color: context.cvColors().textIconCommonQuaternary,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
        textAlign: TextAlign.left);
  }

  LineChartData mainData() {
    List<LineChartBarData>? lineBarsData = [];
    if (widget.showKasPrice == true) {
      lineBarsData.add(
        // KAS 价格
        kasLineChartBarData(),
      );
    }
    if (widget.showDailyAverage == true) {
      lineBarsData.add(
        // 平均日收益/T
        averageLineChartBarData(),
      );
    }
    if (widget.showAllPower == true) {
      lineBarsData.add(
        // 全网算力
        powerLineChartBarData(),
      );
    }
    double interval = 1;
    double maxY = _maxY.toDouble() + getLeftStep();
    if (_recentType == MSXJCRecentType.oneMonth) {
      if (_kasSpots.length > 6) {
        interval = _kasSpots[6].x;
      }
      maxY = _maxY.toDouble();
    }
    return LineChartData(
      lineTouchData: LineTouchData(
        getTouchedSpotIndicator:
            (LineChartBarData barData, List<int> spotIndexes) {
          return spotIndexes.map((spotIndex) {
            final spot = barData.spots[spotIndex];
            if (spot.x == 0) {
              return null;
            }
            return TouchedSpotIndicatorData(
              FlLine(
                color: context.cvColors().mainA40,
                strokeWidth: 1,
              ),
              getFlDotData(color: context.cvColors().mainA40, show: true),
            );
          }).toList();
        },
        touchTooltipData: LineTouchTooltipData(
          // tooltipBgColor: context.cvColors().bgInputBoxBg,
          tooltipRoundedRadius: 4,
          tooltipPadding:
              const EdgeInsets.only(left: 8, right: 8, top: 12, bottom: 12),
          maxContentWidth: 147,
          getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
            return touchedBarSpots.map((barSpot) {
              return null;
            }).toList();
          },
        ),
        touchCallback: (FlTouchEvent event, LineTouchResponse? lineTouch) {
          if (!event.isInterestedForInteractions ||
              lineTouch == null ||
              lineTouch.lineBarSpots == null) {
            return;
          }
          final lineBarSpots = lineTouch.lineBarSpots;
          final value = lineBarSpots?.first.x ?? 0;
          if (value == 0) {
            return;
          }
          setState(() {
            _lineBarSpots = lineBarSpots;
            _countdown = 3;
          });
        },
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 2,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: context.cvColors().bgStrokePrimaryLine,
            // color: context.cvColors().red,
            strokeWidth: 1,
            dashArray: [2],
          );
        },
        checkToShowHorizontalLine: (double value) {
          int valueInt = value.toInt();
          int segmentNum = getLeftStep();
          return valueInt % segmentNum == 0 && valueInt != 0;
        },
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            interval: interval,
            getTitlesWidget: bottomTitleWidgets,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            getTitlesWidget: leftTitleWidgets,
            reservedSize: 22,
          ),
        ),
      ),
      borderData: FlBorderData(
        show: false,
      ),
      maxX: _maxX,
      maxY: maxY,
      lineBarsData: lineBarsData,
    );
  }

  // KAS 价格
  LineChartBarData kasLineChartBarData() {
    final mainColor = context.cvColors().bgChartSecondBlue;
    return LineChartBarData(
      spots: _kasSpots,
      isCurved: true,
      color: mainColor,
      barWidth: 1,
      isStrokeCapRound: true,
      dotData: getFlDotData(color: mainColor),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            mainColor.withOpacity(0.3),
            mainColor.withOpacity(0),
          ],
        ),
      ),
    );
  }

  // 平均日收益/T
  LineChartBarData averageLineChartBarData() {
    final mainColor = context.cvColors().main;
    return LineChartBarData(
      spots: _averageSpots,
      isCurved: true,
      color: mainColor,
      barWidth: 1,
      isStrokeCapRound: true,
      dotData: getFlDotData(color: mainColor),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            mainColor.withOpacity(0.3),
            mainColor.withOpacity(0),
          ],
        ),
      ),
    );
  }

  // 全网算力
  LineChartBarData powerLineChartBarData() {
    final mainColor = context.cvColors().bgChartGreen;
    return LineChartBarData(
      spots: _powerSpots,
      isCurved: true,
      color: mainColor,
      barWidth: 1,
      isStrokeCapRound: true,
      dotData: getFlDotData(color: mainColor),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            mainColor.withOpacity(0.3),
            mainColor.withOpacity(0),
          ],
        ),
      ),
    );
  }

  // 线上的锚点
  FlDotData getFlDotData({
    required Color color,
    bool? show,
  }) {
    return FlDotData(
      show: show ?? false,
      getDotPainter: (spot, percent, barData, index) =>
          FlDotCirclePainter(radius: 2, strokeWidth: 0, color: color),
    );
  }

  // 获取步长
  int getLeftStep() {
    int step = (_maxY / 4.0)
        .decimal
        .scaleString(digits: 0, mode: MSXRoundingMode.ceil)
        .toInt();
    return step;
  }

  /// 开启定时器
  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _countdown--;
      });
    });
  }

  /// 关闭定时器
  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  // 获取当前月有多少天
  int _daysInMonth(DateTime dateTime) {
    DateTime firstDayOfMonth = DateTime(dateTime.year, dateTime.month, 1);
    DateTime firstDayOfNextMonth =
        DateTime(dateTime.year, dateTime.month + 1, 1);

    Duration difference = firstDayOfNextMonth.difference(firstDayOfMonth);

    return difference.inDays;
  }
}
