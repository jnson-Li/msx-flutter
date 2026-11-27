import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_hot_coins_controller.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

class MSXHomeHotCoinsView extends StatefulWidget {
  static MSXHomeHotsCoinController? myController;
  const MSXHomeHotCoinsView({super.key});
  @override
  State<MSXHomeHotCoinsView> createState() => MSXHomeHotCoinsViewState();
}

class MSXHomeHotCoinsViewState extends State<MSXHomeHotCoinsView> {
  late MSXHomeHotsCoinController controller;
  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<MSXHomeHotsCoinController>()
        ? Get.find<MSXHomeHotsCoinController>()
        : Get.put(MSXHomeHotsCoinController(), permanent: true);
    MSXHomeHotCoinsView.myController = controller;
    controller.startWsFollow();
    WidgetsBinding.instance.addPostFrameCallback((_) => MSXHomeEventsTracker.trackHotCoinShow());
  }
  @override
  void dispose() {
    Get.delete<MSXHomeHotsCoinController>(force: true);
    MSXHomeHotCoinsView.myController = null;
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    // 设计稿行情概览：左右 16、上 16、下 12，避免与上下卡片间距叠大。
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, constraints) {
          final width = (constraints.maxWidth - 8) / 2;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (final quote in controller.quotes)
              SizedBox(width: width, child: Obx(() => _item(quote))),
          ]);
        }),
      ]),
    );
  }

  Widget _item(MSXHomeQuote quote) {
    final color = quote.negative.value ? context.cvColors().negative : context.cvColors().positive;
    return Material(
      color: context.cvColors().layerCard,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => controller.handleTapSingleHotCoin(context, quote),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
                Text(quote.label, style: context.cvColors().textFirst.s14W500),
                Transform.translate(
                  offset: const Offset(0, 1),
                  child: Text(quote.isRwa ? context.l10n().home_stocks : context.l10n().encryption_currency,
                      style: context.cvColors().textThird.s10W400),
                ),
              ])),
              MSXSparklineChartView(data: quote.chart.map((item) => item.close).toList().reversed.toList(),
                  color: color, size: const Size(40, 26), strokeWidth: 1, fillOpacity: 0),
            ]),
            const SizedBox(height: 12),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
              Text(quote.price.value, style: context.cvColors().textFirst.s18W600),
              Text(quote.rate.value, style: color.s12W400),
            ]),
          ]),
        ),
      ),
    );
  }
}
