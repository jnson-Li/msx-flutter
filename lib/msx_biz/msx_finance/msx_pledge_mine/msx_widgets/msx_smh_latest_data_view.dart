import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_kas_statistic_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_smh_era_model.dart';

class MSXJCSmhLatestDataModel {
  //
  String? title;
  //
  String? value;
  //
  String? tips;
  //
  String? smallTips;

  MSXJCSmhLatestDataModel({
    this.title,
    this.value,
    this.tips,
    this.smallTips,
  });
}

class MSXJCSmhLatestDataView extends ConsumerStatefulWidget {
  const MSXJCSmhLatestDataView({
    super.key,
    required this.productsItem,
    required this.currentEpochModel,
    required this.currencyConvertMap,
    this.kasStatisticModel,
  });

  //
  final MSXJCFinancialProductsItem? productsItem;
  //
  final MSXJCSMHEraModel? currentEpochModel;
  //
  final Map? currencyConvertMap;
  //
  final MSXJCKasStatisticModel? kasStatisticModel;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSmhLatestDataViewState();
  }
}

class MSX_JCSmhLatestDataViewState extends ConsumerState<MSXJCSmhLatestDataView> {

  MSXJCFinancialProductsItem? get _productsItem {
    return widget.productsItem;
  }
  //
  MSXJCFinanceProductType? get _productType {
    return MSXJCFinanceProductType.fromValue(widget.productsItem?.productType) ?? MSXJCFinanceProductType.HASH_RATE;
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> childrens = [
      rowTwoTitleWidget(
        context: context,
        leftTitle: context.l10n().latest_data,
      ),
    ];
    childrens.add(
        const SizedBox(
          height: 10,
        )
    );
    childrens.add(
        _latestDataView(),
    );

    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        children: childrens,
      ),
    );
  }

  Widget _latestDataView() {
    final dailyAverage = MSXJCPledgeMineMath.smhDailyAverage(
        productsItem: widget.productsItem,
    );
    final interestCurrency = widget.productsItem?.interestCurrency ?? "";
    // 每T日电费
    double ecost = widget.productsItem?.ecost?.toDouble() ?? 0;
    // 每份算力
    double hashRatePerShare = widget.productsItem?.hashRatePerShare?.toDouble() ?? 0;
    //
    final dayElectricityBill = (ecost / hashRatePerShare).decimal.scaleString(digits: 2);

    List<MSXJCSmhLatestDataModel> modelsColumn1 = [];
    List<MSXJCSmhLatestDataModel> modelsColumn2 = [];
    List<MSXJCSmhLatestDataModel> modelsColumn3 = [];
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      // SMH 回本周期
      final smhPaybackCycle = MSXJCPledgeMineMath.smhPaybackCycle(
        productsItem: widget.productsItem,
        currencyConvertMap: widget.currencyConvertMap,
      );
      String smhPaybackCycleValue = context.l10n().home_day.format([(smhPaybackCycle.scaleString(digits: 0, mode: MSXRoundingMode.ceil))]);
      if (smhPaybackCycle <= 0.decimal) {
        smhPaybackCycleValue = "--";
      }
      modelsColumn1 = [
        MSXJCSmhLatestDataModel(
          title: context.l10n().current_era, // "当前纪元"
          value: context.l10n().era_name.format(["${widget.currentEpochModel?.index ?? 0}"]), // "纪元 10",
        ),
        MSXJCSmhLatestDataModel(
          title: context.l10n().all_power, // "全网算力",
          value: "${_productsItem?.external?.cp ?? "0"} PiB",
        ),
      ];

      modelsColumn2 = [
        MSXJCSmhLatestDataModel(
          title: context.l10n().management_rate, // "管理费率",
          value: "${_productsItem?.managementFee} %",
          tips: context.l10n().management_rate_tips,
        ),
        MSXJCSmhLatestDataModel(
          title: context.l10n().day_electricity_bill, // 日电费/T,
          value: "$dayElectricityBill USDT",
        ),
      ];

      modelsColumn3 = [
        MSXJCSmhLatestDataModel(
          title: context.l10n().daily_average, // "日平均收益"
          value: "${dailyAverage.scaleString(digits: 4, mode: MSXRoundingMode.floor)} ${interestCurrency.toUpperCase()}",
          tips: context.l10n().daily_average_tips,
          smallTips: context.l10n().daily_average_smalltips,
        ),
        MSXJCSmhLatestDataModel(
          title: context.l10n().payback_cycle, // "回本周期"
          value: smhPaybackCycleValue,
          tips: context.l10n().payback_cycle_tips,
          smallTips: context.l10n().daily_average_smalltips,
        ),
      ];
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      String hashRate = widget.kasStatisticModel?.hashRate?.decimal.scaleString(digits: 4, mode: MSXRoundingMode.floor) ?? "--";
      String dailyReward = widget.kasStatisticModel?.dailyReward?.decimal.scaleString(digits: 4, mode: MSXRoundingMode.floor) ?? "--";
      // KAS 回本周期
      final smhPaybackCycle = MSXJCPledgeMineMath.smhPaybackCycle(
        productsItem: widget.productsItem,
        currencyConvertMap: widget.currencyConvertMap,
        dailyReward: widget.kasStatisticModel?.dailyReward?.toDouble(),
      );
      String smhPaybackCycleValue = context.l10n().home_day.format([(smhPaybackCycle.scaleString(digits: 0, mode: MSXRoundingMode.ceil))]);
      if (smhPaybackCycle <= 0.decimal) {
        smhPaybackCycleValue = "--";
      }
      // KAS
      modelsColumn1 = [
        MSXJCSmhLatestDataModel(
          title: context.l10n().all_power, // "全网算力",
          value: "$hashRate PH/s",
        ),

        MSXJCSmhLatestDataModel(
          title: context.l10n().daily_average, // "日平均收益"
          value: "$dailyReward ${interestCurrency.toUpperCase()}",
          tips: context.l10n().kas_daily_average_tips,
          smallTips: context.l10n().daily_average_smalltips,
        ),
      ];

      modelsColumn2 = [
        MSXJCSmhLatestDataModel(
          title: context.l10n().management_rate, // "管理费率",
          value: "${_productsItem?.managementFee} %",
          tips: context.l10n().management_rate_tips,
        ),
        MSXJCSmhLatestDataModel(
          title: context.l10n().day_electricity_bill, // 日电费/T,
          value: "$dayElectricityBill USDT",
        ),
      ];

      modelsColumn3 = [
        MSXJCSmhLatestDataModel(
          title: context.l10n().payback_cycle, // "回本周期"
          value: smhPaybackCycleValue,
          tips: context.l10n().kas_payback_cycle_tips,
          smallTips: context.l10n().payback_cycle_tips,
        ),
      ];
    }

    return Container(
      padding: const EdgeInsets.only(left: 10, right: 10, top: 14, bottom: 14),
      decoration: BoxDecoration(
        color: context.cvColors().bgInputBoxBg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _rowWidget(models: modelsColumn1),
          const SizedBox(height: 18,),
          _rowWidget(models: modelsColumn2),
          const SizedBox(height: 18,),
          // _rowWidget(models: modelsColumn3, textAlign: TextAlign.right),
          _rowWidget(models: modelsColumn3),
        ],
      ),
      // child: Column(
      //   children: [
      //     _rowWidget(models: modelsRow1),
      //     const SizedBox(height: 18,),
      //     _rowWidget(models: modelsRow2),
      //   ],
      // ),
    );
  }

  Widget _rowWidget({
    required List<MSXJCSmhLatestDataModel> models,
  }) {
    List<Widget> childrens = [];
    for (int index = 0; index < models.length; index++) {
      final model = models[index];
      childrens.add(
          _partColumnWidget(
            title: model.title ?? "",
            value: model.value ?? "",
            textAlign: index == 1 ? TextAlign.right : TextAlign.left,
            onTitleTap: model.tips.isNotNullOrEmpty ? (){
              showBasicDialog(
                  context: context,
                  title: context.l10n().hint,
                  content: model.tips,
                  smallTips: model.smallTips,
                  positiveText: context.l10n().i_know
              );
            } : null,
          )
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: childrens,
    );
  }

  Widget _partColumnWidget({
    required String title,
    required String value,
    required TextAlign textAlign,
    required GestureTapCallback? onTitleTap,
  }) {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    if (textAlign == TextAlign.left || textAlign == TextAlign.start) {
      crossAxisAlignment = CrossAxisAlignment.start;
    } else if (textAlign == TextAlign.center) {
      crossAxisAlignment = CrossAxisAlignment.start;
    } else if (textAlign == TextAlign.right || textAlign == TextAlign.end) {
      crossAxisAlignment = CrossAxisAlignment.end;
    }
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
            value,
            textAlign: TextAlign.center,
            style: context.h4().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: FontWeight.w500,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        ),
        const SizedBox(
          height: 5,
        ),
        InkWell(
          onTap: onTitleTap,
          child: Container(
            decoration: BoxDecoration(
              border: onTitleTap != null ? RDottedLineBorder(
                dottedLength: 3,
                dottedSpace: 2,
                bottom: BorderSide(
                  color: context.cvColors().textDisable,
                ),
              ) : null,
            ),
            child: Text(
                title,
                textAlign: TextAlign.center,
                style: context.h4().copyWith(
                  color: context.cvColors().textDisable,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )
            ),
          ),
        ),
      ],
    );
  }
}
