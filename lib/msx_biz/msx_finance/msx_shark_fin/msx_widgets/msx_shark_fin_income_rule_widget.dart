import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_table_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_income_chart_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSharkFinIncomeRuleWidget extends ConsumerStatefulWidget {
  final MSXSharkFinIncomeChartUI chartData;
  final String infoTips;
  const MSXSharkFinIncomeRuleWidget({
    super.key,
    required this.chartData,
    required this.infoTips,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_SharkFinIncomeRuleWidgetState();
}

class MSX_SharkFinIncomeRuleWidgetState extends ConsumerState<MSXSharkFinIncomeRuleWidget> {
  // late String? _lastCoin;
  // String? _coinSpotPrice;
  // void _initSpotPrice() async {
  //   // 获取coin的现货价格
  //   final symbol = "${widget.chartData.coin.toLowerCase()}_usdt";
  //   final res = await MSXSpotRepository().ticker24h(symbol: symbol);
  //   if (res?.isNotEmpty == true) {
  //     setState(() {
  //       _coinSpotPrice = res?[0].close;
  //     });
  //   }
  // }

  @override
  void initState() {
    super.initState();
    // _lastCoin = widget.chartData.coin;
    // _initSpotPrice();
  }

  @override
  Widget build(BuildContext context) {
    // 切换币种后刷新现货价格
    // if (widget.chartData.coin != _lastCoin) {
    //   _lastCoin = widget.chartData.coin;
    //   _initSpotPrice();
    //   setState(() {
    //     _coinSpotPrice = null;
    //   });
    // }

    final minPrice = widget.chartData.minPrice.toDecimalString();
    final maxPrice = widget.chartData.maxPrice.toDecimalString();
    final baseApy = widget.chartData.baseApy.decimal.scaleString(digits: 2);
    final minApy = widget.chartData.minApy.decimal.scaleString(digits: 2);
    final maxApy = widget.chartData.maxApy.decimal.scaleString(digits: 2);
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().revenue_rules,
                style: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              _rightTitleWidget(),
            ],
          ),
          // 折线图
          Container(
            height: 150,
            margin: const EdgeInsets.only(top: 16),
            child: MSXSharkFinIncomeChartWidget(
              chartData: widget.chartData,
              coinSpotPrice: widget.chartData.clearingPrice?.toString(),
            ),
          ),
          // const SizedBox(height: 16),
          // _tableWidget(),
          // 表格
          MSXJCTableWidget(
            rowHeight: 34,
            columnWidths: const {
              0: FlexColumnWidth(0.5),
              2: FlexColumnWidth(0.7),
            },
            headers: [
              MSXJCTableHeader(title: ''),
              MSXJCTableHeader(
                title: context.l10n().finance_watchingPrice.format([widget.chartData.coin.toUpperCase()]),
                onTapInfo: () {
                  showBasicDialog(
                    context: context,
                    title: context.l10n().hint,
                    content: widget.infoTips,
                    positiveText: context.l10n().ok,
                  );
                },
              ),
              MSXJCTableHeader(title: context.l10n().reference_annualization),
            ],
            rows: [
              [context.l10n().finance_scene1, "\$$minPrice ~ \$$maxPrice", "$minApy% ~ $maxApy%"],
              [context.l10n().finance_scene2, '<= \$$minPrice 或 >= \$$maxPrice', '$baseApy%'],
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${context.l10n().finance_sharkRule1.format([
                  widget.chartData.coin.toUpperCase()
                ])}\n${context.l10n().finance_sharkRule2}',
            style: context.h6().copyWith(color: context.cvColors().textFirst),
          ),
        ],
      ),
    );
  }

  Widget _rightTitleWidget() {
    final coinText = widget.chartData.coin.toUpperCase();
    final logoUrl = MSXCurrencyConfigRepository().getCurrencyConfig(currency: widget.chartData.coin)?.logo;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: MSXJCNetWorkImage(
            logoUrl ?? "",
            isCircle: true,
            fit: BoxFit.fill,
            // placeholderWidget:
            //     SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$coinText ${context.l10n().finance_nowPrice} \$${widget.chartData.clearingPrice?.toDecimalString() ?? "--"}',
          style: context.h4().copyWith(color: context.cvColors().textFirst),
        ),
      ],
    );
  }
}
