import 'dart:async';
import 'dart:math';

import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_currency_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_interface/msx_balance_chart_data_interface.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_balance_analysis.dart';

class MSXBalanceChartController extends GetxController {
  final MSXBalanceChartDataType initDataType;
  final List<MSXBalanceChartTrendDataInterface>? initTrendItems;
  final bool isShowAsset;

  MSXBalanceChartController({
    this.initDataType = MSXBalanceChartDataType.oneDay,
    this.initTrendItems,
    this.isShowAsset = true,
  });

  ///
  late AnimationController animationController;
  String coinConvert = 'usdt';

  // type: 类别枚举值，1：1天，2：7天，3：30天
  // 默认一天
  RxInt currentType = 1.obs;
  RxBool isLoading = false.obs;
  MSXBalanceAnalysis? resposeData;

  //network
  final repository = MSXHomeRepository();
  List<MSXChartPoint> currentChatDataPoint = [];
  List<MSXChartPoint> oldChatDataPoint = [];
  var isScrollChart = false.obs;
  RxList<String> bottomDisplayLable = ['', '', '', '', ''].obs;

  //oldScreenSize
  Size oldScreenSize = const Size(0, 0);

  //event bus
  StreamSubscription? _currencySub;

  List<MSXBalanceChartTrendDataInterface> _currentTrendList = [];

  void onInit() async {
    super.onInit();
    _currencySub = eventBus.on<MSXCurrencyEvent>().listen((event) {
      if (_currentTrendList.isNotEmpty) {
        currentChatDataPoint = convertTrendToChartPoints(_currentTrendList);
        handleTimeSegmentsDisplay(_currentTrendList);
        update();
      }
    });
    _setup();
  }

  void _setup() {
    currentType.value = initDataType.index + 1;
    if (initTrendItems != null) {
      _currentTrendList = initTrendItems!;
      currentChatDataPoint = convertTrendToChartPoints(initTrendItems!);
      handleTimeSegmentsDisplay(initTrendItems!);
    } else {
      //network
      requestBalance(type: currentType.value);
    }
  }

  Future<List<MSXAssetTrendItem>?> requestBalance({int type = 1}) async {
    currentType.value = type;
    isLoading.value = true;
    try {
      resposeData = await repository.balanceChartAnalysis(
          quoteCurrency: coinConvert, type: type);
      if (resposeData != null && resposeData!.trendList.length > 0) {
        isLoading.value = false;
        _currentTrendList = resposeData!.trendList;
        currentChatDataPoint =
            convertTrendToChartPoints(resposeData!.trendList);
        oldChatDataPoint.clear();
        handleTimeSegmentsDisplay(resposeData!.trendList);
        animationController.forward(from: 0);
        update();
        //刷新页面数据
      } else {
        isLoading.value = false;
        currentChatDataPoint = [];
        oldChatDataPoint = [];
        update();
      }
      //刷新页面
      return resposeData?.trendList;
    } catch (e) {
      isLoading.value = false;
      currentChatDataPoint = [];
      update();
    }
  }

  void handleTimeSegmentsDisplay(
      List<MSXBalanceChartTrendDataInterface> trendList) {
    final startTime =
        DateTime.fromMillisecondsSinceEpoch(trendList.first.period);
    final endTime = DateTime.fromMillisecondsSinceEpoch(trendList.last.period);
    final tmp = getTimeSegments(startTime: startTime, endTime: endTime);
    if (currentType.value == 1) {
      bottomDisplayLable.value = tmp
          .map((date) => '${date.hour.toString().padLeft(2, '0')}:'
              '${date.minute.toString().padLeft(2, '0')}')
          .toList();
    } else if (currentType.value == 2) {
      bottomDisplayLable.value = tmp
          .map((date) => '${date.month.toString().padLeft(2, '0')}/'
              '${date.day.toString().padLeft(2, '0')}')
          .toList();
    } else if (currentType.value == 3) {
      bottomDisplayLable.value = tmp
          .map((date) => '${date.month.toString().padLeft(2, '0')}/'
              '${date.day.toString().padLeft(2, '0')}')
          .toList();
    }
  }

  List<DateTime> getTimeSegments({
    required DateTime startTime,
    required DateTime endTime,
    int count = 5,
  }) {
    final totalDuration = endTime.difference(startTime);
    final step = totalDuration ~/ (count - 1);

    return List.generate(count, (index) {
      return index != (count - 1) ? startTime.add(step * index) : endTime;
    });
  }

  List<MSXChartPoint> convertTrendToChartPoints(
      List<MSXBalanceChartTrendDataInterface> trendList) {
    //换算对应的计价方式
    // final currencyConfig =
    //     MSXCurrencyConfigRepository().getCurrencyConfig(currency: coinConvert);
    var amount = '14423,5345345,63465';
    amount = amount.replaceAll(',', '');
    var fiat = MSXConvertRepository().currency ?? '';
    // final currency = MSXConvertRepository().currency;
    final unit = MSXConvertRepository().getLegalTenderUnit();
    // final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
    //     coin: coinConvert, amount: amount, fiat: fiat);

    return trendList.map((item) {
      final date = DateTime.fromMillisecondsSinceEpoch(item.period);
      amount = item.valuationUsdt;
      amount.replaceAll(',', '');

      // 根据isShowAsset状态决定是否显示实际价格
      if (!isShowAsset) {
        // 隐藏资产时，显示隐藏文本
        final label = '${date.month.toString().padLeft(2, '0')}/'
            '${date.day.toString().padLeft(2, '0')} '
            '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}'
            ' ******';
        return MSXChartPoint(date, 0.0, '******', label, '');
      }

      final eqPrice = MSXAssistPriceRepository().calculateConvertPriceSting(
          coin: coinConvert, amount: amount, fiat: fiat);
      // String price = '$eqPrice';
      final tmpEqPrice = eqPrice?.replaceAll(',', '');
      final fiatPrice = double.tryParse(tmpEqPrice ?? '') ?? null;
      if (eqPrice == null || fiatPrice == null) {
        fiat = coinConvert;
        final price = double.tryParse(item.valuationUsdt) ?? 0.0;
        final label = '${date.month.toString().padLeft(2, '0')}/'
            '${date.day.toString().padLeft(2, '0')} '
            '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}'
            ' ${price}';
        return MSXChartPoint(date, price, item.valuationUsdt, label, fiat);
      } else {
        final label = '${date.month.toString().padLeft(2, '0')}/'
            '${date.day.toString().padLeft(2, '0')} '
            '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}'
            ' ${unit}'
            ' ${eqPrice}';

        return MSXChartPoint(date, fiatPrice, eqPrice, label, unit);
      }
    }).toList();
  }

  //chart need data
  late Path smoothPath;
  late Offset? closestPoint;
  List<Offset> initPoints = [];
  Map<int, int> x2Index = {};
  double tolerance = 2;
  Offset? minPriceClosestPoint;
  Offset? maxPriceClosestPoint;
  int closestIndex = 0;
  int minPriceIndex = 0;
  int maxPriceIndex = 0;
  String minPriceLable = '';
  String maxPriceLable = '';

  void handleDataToPath(Size size, List<MSXChartPoint> data) {
    if (data.isEmpty) {
      smoothPath = Path();
      return;
    }

    x2Index.clear();
    initPoints.clear();
    tolerance = (size.width / data.length) * 0.6;
    double minPrice = double.infinity;
    double maxPrice = -double.infinity;
    for (final e in data) {
      final price = e.price;
      if (price <= minPrice) minPrice = price;
      if (price >= maxPrice) maxPrice = price;
    }
    double priceRange = maxPrice - minPrice;

    // final tmpDividerPosition =
    //     dividerPosition == null ? 0.999999 : dividerPosition!;
    // double dividerX = size.width * tmpDividerPosition;
    final verticalPadding = 10.0;
    double minDistance = double.infinity;
    for (int i = 0; i < data.length; i++) {
      double x = (i / (data.length - 1)) * size.width;
      double y = (1 - (data[i].price - minPrice) / priceRange) *
              (size.height - verticalPadding * 2) +
          topLableH;
      // handle balance data keep on one value
      if (priceRange == 0) {
        y = (size.height - verticalPadding * 2) * 0.5 + topLableH;
      }
      final p = Offset(x, y);

      initPoints.add(p);
      final xKey = (x * 100000).round(); // 保留4位小数精度后转 int
      x2Index[xKey] = i;

      if (data[i].price == minPrice) {
        minPriceIndex = i;
        minPriceClosestPoint = p;
      }
      if (data[i].price == maxPrice) {
        maxPriceIndex = i;
        maxPriceClosestPoint = p;
      }
    }
    smoothPath = MSXCurveChartPainter.generateSmoothPath(initPoints);
  }

  void handleDataToSmallPath(Size size, List<MSXChartPoint> data) {
    x2Index.clear();
    initPoints.clear();
    tolerance = (size.width / data.length) * 0.06;
    double minPrice = double.infinity;
    double maxPrice = -double.infinity;
    for (final e in data) {
      final price = e.price;
      if (price < minPrice) minPrice = price;
      if (price > maxPrice) maxPrice = price;
    }
    double priceRange = maxPrice - minPrice;

    // final tmpDividerPosition =
    //     dividerPosition == null ? 0.999999 : dividerPosition!;
    // double dividerX = size.width * tmpDividerPosition;
    final verticalPadding = 0.0;
    double minDistance = double.infinity;
    for (int i = 0; i < data.length; i++) {
      double x = (i / (data.length - 1)) * size.width;
      double y = (1 - (data[i].price - minPrice) / priceRange) *
          (size.height - verticalPadding * 2);
      final p = Offset(x, y);

      initPoints.add(p);
      final xKey = (x * 100000).round(); // 保留4位小数精度后转 int
      x2Index[xKey] = i;

      if (data[i].price == minPrice) {
        minPriceIndex = i;
        minPriceClosestPoint = p;
      }
      if (data[i].price == maxPrice) {
        maxPriceIndex = i;
        maxPriceClosestPoint = p;
      }
    }
    smoothPath = MSXCurveChartPainter.generateSmoothPath(initPoints);
  }

  @override
  void onClose() {
    _currencySub?.cancel();
    _currencySub = null;
    super.onClose();
    //setup
  }
}
