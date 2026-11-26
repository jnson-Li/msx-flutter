import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_hot_coins_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

class MSXHomeHotCoinsView extends StatefulWidget {
  static MSXHomeHotsCoinController? myController;

  const MSXHomeHotCoinsView({super.key});

  @override
  State<MSXHomeHotCoinsView> createState() => MSXHomeHotCoinsViewState();
}

class MSXHomeHotCoinsViewState extends State<MSXHomeHotCoinsView> {
  late MSXHomeHotsCoinController controller;
  bool isPushed = false;

  @override
  void initState() {
    super.initState();
    try {
      if (!Get.isRegistered<MSXHomeHotsCoinController>()) {
        controller = Get.put(MSXHomeHotsCoinController(), permanent: true);
      } else {
        controller = Get.find<MSXHomeHotsCoinController>();
      }
    } catch (e) {
      controller = Get.put(MSXHomeHotsCoinController(), permanent: true);
    }
    MSXHomeHotCoinsView.myController = controller;
    _setup();

    // 热门币种曝光埋点
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackHotCoinExposure();
    });
  }

  @override
  void dispose() {
    Get.delete<MSXHomeHotsCoinController>(force: true);
    MSXHomeHotCoinsView.myController = null;
    super.dispose();
  }

  void _setup() {
    controller.loadHotCoinKlineData(forceRefresh: true);
    controller.startWsFollow();
  }

  /// 热门币种曝光埋点
  void _trackHotCoinExposure() {
    MSXHomeEventsTracker.trackHotCoinShow();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXHomeHotsCoinController>(builder: (controller) {
      return Padding(
          padding: const EdgeInsetsGeometry.symmetric(horizontal: 20, vertical: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.l10n().hot_coin,
                style: context.cvColors().textFirst.s18W600.copyWith(height: 26 / 18)),
            const SizedBox(
              height: 12,
            ),
            Container(
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                Expanded(
                    child: Obx(() => _buildHotCoinsItem(
                        onTap: () {
                          controller.handleTapSingleHotCoin(
                              context, 'btc_usdt', controller.btcClose.value);
                        },
                        symbol: 'BTC',
                        rate: controller.btcCr.value,
                        price: controller.btcClose.value,
                        color: _getCrColor(context, controller.btcModel.value),
                        chartData: controller.btcUsdtKlineModel
                            .map((item) => item.close)
                            .toList()
                            .reversed
                            .toList()))),
                const SizedBox(width: 12),
                Expanded(
                    child: Obx(() => _buildHotCoinsItem(
                        onTap: () {
                          controller.handleTapSingleHotCoin(
                              context, 'eth_usdt', controller.ethClose.value);
                        },
                        symbol: 'ETH',
                        rate: controller.ethCr.value,
                        price: controller.ethClose.value,
                        color: _getCrColor(context, controller.ethModel.value),
                        chartData: controller.ethUsdtKlineModel
                            .map((item) => item.close)
                            .toList()
                            .reversed
                            .toList()))),
                const SizedBox(width: 12),
                Expanded(
                    child: Obx(() => _buildHotCoinsItem(
                        onTap: () {
                          controller.handleTapSingleHotCoin(
                              context, 'sol_usdt', controller.solClose.value);
                        },
                        symbol: 'SOL',
                        rate: controller.solCr.value,
                        price: controller.solClose.value,
                        color: _getCrColor(context, controller.solModel.value),
                        chartData: controller.solUsdtKlineModel
                            .map((item) => item.close)
                            .toList()
                            .reversed
                            .toList()))),
              ]),
            ),
          ]));
    });
  }

  Color _getCrColor(BuildContext context, MSXSpotQuotaListModel? model) {
    final isNegative = model?.cr?.contains('-') == true;
    final color = (isNegative ? context.cvColors().negative : context.cvColors().positive);

    return color;
  }

  /// 构建热门币种条目
  Widget _buildHotCoinsItem(
      {GestureTapCallback? onTap,
      String symbol = 'BTC',
      String rate = '--',
      String price = '--',
      Color color = Colors.green,
      List<double>? chartData}) {
    return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: context.cvColors().borderStrong, width: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(symbol,
                      style: context.cvColors().textFirst.s14W500.copyWith(height: 20 / 14)),
                  Text(
                    rate,
                    style: color.s12W400.copyWith(height: 16 / 12),
                  ),
                ],
              ),
              // const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  price,
                  style: context.cvColors().textThird.s12W400.copyWith(height: 16 / 12),
                ),
              ),
              MSXSparklineChartView(
                  data: chartData ?? [], color: color, size: const Size(double.infinity, 36))
            ],
          ),
        ));
  }
}
