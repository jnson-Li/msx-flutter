import 'package:flutter/material.dart' show Color, Colors;
import 'package:k_chart/entity/index.dart';
import 'package:k_chart/k_chart_widget.dart';
import 'package:k_chart/renderer/index.dart';

class DepthChartColors {
  DepthChartColors();

  //深度颜色
  Color depthBuyColor = const Color(0xff14AE69);
  Color depthSellColor = const Color(0xffEB6462);

  //选中后显示值边框颜色
  Color selectBorderColor = const Color(0xff6C7A86);

  //选中后显示值背景的填充颜色
  Color selectFillColor = const Color(0xff0D1722);

  Color buyPathColor = const Color(0xff0D1722);

  Color sellPathColor = const Color(0xff0D1722);

  TextStyle defaultTextStyle = const TextStyle(color: Colors.white, fontSize: 10);

  factory DepthChartColors.light() {
    var colors = DepthChartColors();
    colors.selectFillColor = const Color(0xFFFFFFFF);
    colors.defaultTextStyle = const TextStyle(color: Color(0x66000000), fontSize: 10);
    return colors;
  }

  factory DepthChartColors.dark() {
    var colors = DepthChartColors();
    colors.selectFillColor = const Color(0xFF262626);
    colors.defaultTextStyle = const TextStyle(color: Colors.white, fontSize: 10);
    return colors;
  }
}

class ChartColors {
  factory ChartColors.light() {
    ChartColors chartColors = ChartColors();
    chartColors.gridColor = const Color(0x08000000);
    chartColors.bgColor1 = const Color(0xFFEBEBEB);
    chartColors.bgColor = const Color(0xFFFFFFFF);
    chartColors.volColor = const Color(0x66000000);
    chartColors.nowPriceRectFillColor = const Color(0xFF151517);
    chartColors.nowPriceTextColor = const Color(0xFFF7F7FA);
    chartColors.nowPriceUpColor = const Color(0x66000000);
    chartColors.nowPriceDnColor = const Color(0x66000000);
    chartColors.defaultTextColor = const Color(0xff8e8e92);
    chartColors.sellerBuyer1stTextColor = const Color(0xFFFFFFFF);
    //选中后显示值边框颜色
    chartColors.selectBorderColor = const Color(0xFFFFFFFF);
    //选中后显示值背景的填充颜色
    // 弹窗说明颜色
    chartColors.infoWindowBgColor = const Color(0xe5F7F7FA);
    chartColors.infoWindowTitleColor = const Color(0xFF8E8E92);
    chartColors.infoWindowValueTextColor = const Color(0xFF151517);

    // 长按十字指标颜色
    chartColors.crossTextColor = const Color(0xFFFFFFFF);
    chartColors.crossTextBgColor = const Color(0xFF5B5B5B);
    chartColors.hCrossColor = const Color(0x66000000);
    chartColors.vCrossColor = const Color(0x66000000);

    //当前显示内最大和最小值的颜色
    chartColors.maxPriceColor = const Color(0xCC000000);
    chartColors.minPriceColor = const Color(0xCC000000);
    chartColors.normalColor = const Color(0x66000000);

    chartColors.positionAmountTextColors = const Color(0xCC000000);
    return chartColors;
  }

  factory ChartColors.dark() {
    ChartColors chartColors = ChartColors();
    chartColors.gridColor = const Color(0x08FFFFFF);
    chartColors.bgColor = const Color(0xFF262626);
    chartColors.bgColor1 = const Color(0xFF373737);
    chartColors.volColor = const Color(0xCCFFFFFF);
    chartColors.defaultTextColor = const Color(0xff8e8e92);
    chartColors.nowPriceRectFillColor = const Color(0xFFF7F7FA);
    chartColors.nowPriceTextColor = const Color(0xFF151517);
    chartColors.nowPriceUpColor = const Color(0x66FFFFFF);
    chartColors.nowPriceDnColor = const Color(0x66FFFFFF);
    chartColors.sellerBuyer1stTextColor = const Color(0xFFFFFFFF);
    //选中后显示值边框颜色
    chartColors.selectBorderColor = const Color(0xFF262626);
    // 弹窗说明颜色
    chartColors.infoWindowBgColor = const Color(0xe52A2B2E);
    chartColors.infoWindowValueTextColor = const Color(0xFFF7F7FA);
    chartColors.infoWindowTitleColor = const Color(0xFF8E8E92);

    // 长按十字指标颜色
    chartColors.crossTextColor = const Color(0xFF262626);
    chartColors.crossTextBgColor = const Color(0xFF9E9E9E);
    chartColors.hCrossColor = const Color(0x66FFFFFF);
    chartColors.vCrossColor = const Color(0x66FFFFFF);

    //当前显示内最大和最小值的颜色
    chartColors.maxPriceColor = const Color(0xffB1B1B4);
    chartColors.minPriceColor = const Color(0xffB1B1B4);

    chartColors.positionAmountTextColors = const Color(0xFFFFFFFF);
    chartColors.normalColor = const Color(0x66FFFFFF);

    return chartColors;
  }

  ChartColors();

  Color bgColor = const Color(0xff18191d);

  //分割线颜色
  Color gridColor = const Color(0x08000000);

  //折折线颜色
  Color kLineColor = const Color(0xFFBCFF2F);
  Color lineFillColor = const Color(0x66BCFF2F);
  Color lineFillInsideColor = const Color(0x00BCFF2F);
  Color upColor = const Color(0xff17C186);
  Color dnColor = const Color(0xffFD5760);

  Color normalColor = const Color(0x66000000);

  Color volColor = const Color(0xffFD5760);

  Color defaultTextColor = const Color(0xff8e8e92E);

  // 最新价文字浮层涨色边框颜色
  Color nowPriceUpColor = const Color(0x66000000);
  // 最新价文字浮层跌色边框颜色
  Color nowPriceDnColor = const Color(0x66000000);
  // 最新价文字浮层填充颜色
  Color nowPriceRectFillColor = const Color(0xffffffff);
  // 最新价文字颜色
  Color nowPriceTextColor = const Color(0xffffffff);

  // 买盘买盘 文字颜色
  Color sellerBuyer1stTextColor = const Color(0xffffffff);

  //选中后显示值边框颜色
  Color selectBorderColor = const Color(0xff6C7A86);

  // 弹窗说明颜色
  Color infoWindowBgColor = const Color(0xe5F7F7FA);
  Color infoWindowTitleColor = const Color(0x8E8E92);
  Color infoWindowValueTextColor = const Color(0x151517);
  Color infoWindowUpColor = const Color(0xff17C186);
  Color infoWindowDnColor = const Color(0xffFD5760);

  // 长按十字指标颜色
  Color hCrossColor = const Color(0x66000000);
  Color vCrossColor = const Color(0x66000000);
  Color crossTextColor = const Color(0xffffffff);
  Color crossTextBgColor = const Color(0x66000000);

  // 十字星中心点颜色
  Color crossCenterPointColor = const Color(0xFF02B7CF);

  //当前显示内最大和最小值的颜色
  Color maxPriceColor = const Color(0xFF646468);
  Color minPriceColor = const Color(0xFF646468);

  Color bgColor1 = const Color(0xffEBEBEB);

  // 持仓数量文字颜色
  Color positionAmountTextColors = const Color(0xCC000000);
}

class MainChartStyle {
  TextStyle defaultTextStyle = const TextStyle(fontSize: 10, height: 1);

  // ma 周期设置
  List<MAIndicatorSetting> maSettings = [
    MAIndicatorSetting.ma7(),
    MAIndicatorSetting.ma25(),
    MAIndicatorSetting.ma99(),
  ];

// ema 周期设置
  List<EMAIndicatorSetting> emaSettings = [
    EMAIndicatorSetting.ema7(),
    EMAIndicatorSetting.ema25(),
    EMAIndicatorSetting.ema99(),
  ];

// boll通道
  BollIndicatorSetting bollIndicatorSetting =
      BollIndicatorSetting.defaultSetting();

// sar 指标
  SarIndicatorSetting sarIndicatorSetting =
      SarIndicatorSetting.defaultSetting();

  double topPadding = 30.0;

  double drawTopPadding = 20.0;

  double bottomPadding = 20.0;

  //点与点的距离
  double pointWidth = 6.6;

  //蜡烛宽度
  double candleWidth = 5;

  //蜡烛中间线的宽度
  double candleLineWidth = 1.5;

  //现在价格的单个虚线长度
  double nowPriceLineLength = 3;

  // 是否显示最新价格
  bool showNowPrice = true;

  // 是否显示最新价格
  bool showTimePeriodCountDown = true;

  //现在价格的线条间隔
  double nowPriceLineSpan = 2;

  //现在价格的线条粗细
  double nowPriceLineWidth = 1;

  //隐藏网格线
  bool hideGrid = false;

  // 展示当前仓位
  bool showPosition = false;

  // 展示历史订单
  bool showHistoryOrder = false;

  // 展示当前委托挂单
  bool showCurrentOrder = false;

  // 蜡烛图圆角
  double candleRadius = 2.0;
}

class SecondaryChartStyle {
  TextStyle defaultTextStyle = const TextStyle(fontSize: 10);

  List<VolIndicatorSetting> volSetting = [
    VolIndicatorSetting.vol5(),
    VolIndicatorSetting.vol10()
  ];

  MACDIndicatorSetting macdSetting = MACDIndicatorSetting.defaultSetting();

  KDJIndicatorSetting kdjSetting = KDJIndicatorSetting.defaultSetting();

  List<RSIIndicatorSetting> rsiSettings = [
    RSIIndicatorSetting.rsi6(),
    RSIIndicatorSetting.rsi12(),
    RSIIndicatorSetting.rsi24(),
  ];

  OBVIndicatorSetting obvSettings = OBVIndicatorSetting.defaultSetting();

  List<WRIndicatorSetting> wrSettings = [
    WRIndicatorSetting.wr10(),
    WRIndicatorSetting.wr6()
  ];

  StochRSIIndicatorSetting stochRSIIndicatorSetting =
      StochRSIIndicatorSetting.defaultSetting();

  //vol柱子宽度
  double volWidth = 5;

  //macd柱子宽度
  double macdWidth = 5;

  //子组件之间的间隔
  double childPadding = 12;

  // 子图绘图区和子图区间之间之间的间距
  double paddingTop = 18;
}

class ChartStyle {
  // 主图风格设置
  MainChartStyle mainChartStyle = MainChartStyle();

  // 副图风格设置
  SecondaryChartStyle secondaryChartStyle = SecondaryChartStyle();

  //下方時間客製化
  List<String> dateTimeFormat = TimeFormat.YEAR_MONTH_DAY_WITH_HOUR;

  // 网格个数
  int gridRows = 4;
  int gridColumns = 4;

  //垂直交叉线宽度
  double vCrossWidth = 1;

  //水平交叉线宽度
  double hCrossWidth = 1;

  // 交叉线虚线间隔长度
  double vCrossSpaceWidth = 2;
  double hCrossSpaceWidth = 2;

  // 交叉线虚线长度
  double vCrossDottedWidth = 3;
  double hCrossDottedWidth = 3;
}
