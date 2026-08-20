import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_header.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';

class MSXJCFinanceCloudPowerCardWidget extends ConsumerStatefulWidget {
  const MSXJCFinanceCloudPowerCardWidget({
    super.key,
    required this.iconPath,
    required this.productsItem,
    required this.currencyConvertMap,
    required this.coinConfig,
  });

  final String iconPath;
  //
  final MSXJCFinancialProductsItem? productsItem;
  //
  final Map? currencyConvertMap;
  //
  final List<MSXCurrencyConfig?> coinConfig;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinanceCloudPowerCardWidgetState();
  }
}

class MSX_JCFinanceCloudPowerCardWidgetState
    extends ConsumerState<MSXJCFinanceCloudPowerCardWidget> {
  MSXJCFinancialProductsItem? get _productsItem {
    return widget.productsItem;
  }

  //
  late String _rightTitle = "";
  //
  late String _priceText = "";
  //
  final List<MSXJCNewCoinMineHeaderModel> _headerItems = [];
  //
  late String _interestCurrency = "--";
  //
  late MSXJCNewCoinMineType _financeProductStatus = MSXJCNewCoinMineType.NONE;
  // 每份日收益
  late String _singleMinMaxValue = "";
  //
  late String _productPrice = "";
  //
  late String _durationDay = "";
  // 管理费
  late String _managementFee = "";
  //
  late String _ecostString = "--";
  // 每份算力
  late String _hashRatePerShareString = "--";

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    return _buildContextWidget();
  }

  void _initBuildData() {
    if (_productsItem == null ||
        _productsItem?.id == null) {
      return;
    }
    final currency = _productsItem?.currency?.toUpperCase() ?? "";
    final interestCurrency = _productsItem?.interestCurrency?.toUpperCase() ?? "";
    //
    String lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    String languageName = _productsItem?.productNames
            ?.firstWhereOrNull((element) => element?.language == lang)
            ?.name ??
        "";
    if (languageName.isEmpty) {
      languageName = _productsItem?.productNames?.first?.name ?? "";
    }
    // final headerTitle = context.l10n().node_power_param.format([languageName]);
    // 每份日收益
    final digits = widget.coinConfig.firstWhereOrNull((element) => element?.currency?.toUpperCase() == "USDT")?.maxPrecision ?? 0;
    final priceText = MSXJCPledgeMineMath.getInterestCurrencyPrice(
      productsItem: _productsItem,
      currencyConvertMap: widget.currencyConvertMap,
    ).formatString(digits: digits);
    //
    _headerItems.clear();
    if (_productsItem!.officialSite!.isNotNullOrEmpty) {
      _headerItems.add(
        MSXJCNewCoinMineHeaderModel(
            siteType: MSXJCSiteType.officialSite,
            url: _productsItem?.officialSite ?? ""
        ),
      );
    }
    if (_productsItem!.regulationSite!.isNotNullOrEmpty) {
      _headerItems.add(
        MSXJCNewCoinMineHeaderModel(
            siteType: MSXJCSiteType.regulationSite,
            url: _productsItem?.regulationSite ?? ""
        ),
      );
    }
    //
    MSXJCNewCoinMineType financeProductStatus = MSXJCNewCoinMineType.fromValue(_productsItem?.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    // 每份日收益
    // final maxPrecision = widget.coinConfig.firstWhereOrNull((element) => element?.currency?.toUpperCase() == interestCurrency)?.maxPrecision ?? 0;
    // final values = MSXJCPledgeMineMath.getSingleMinMaxValue(productsItem: _productsItem);
    // final minValue = values.first.formatString(digits: maxPrecision);
    // final maxValue = values.last.formatString(digits: maxPrecision);
    // String singleMinMaxValue = "$minValue - $maxValue $interestCurrency";
    // final singleMinMaxValue = "${_productsItem?.dailyMinOutput} - ${_productsItem?.dailyMaxOutput} $interestCurrency";
    late String singleMinMaxValue = "--";
    late String rightTitle = "--";
    if (_productsItem?.multiInterestIs == true) {
      // 10LTC + 100DOGE
      List<String>? values = [];
      List<String>? titles = [];
      final interestCurrencies = _productsItem?.interestCurrencies ?? [];
      for (var item in interestCurrencies) {
        values.add(
            "${item?.value}${item?.interestCurrency?.toUpperCase()}"
        );
        titles.add(
          "${item?.interestCurrency?.toUpperCase()}"
        );
      }
      // 赚取LTC + DOGE
      rightTitle = context.l10n().earn_coin.format([titles.join(" + ")]);
      // 每份日收益 10LTC + 100DOGE
      singleMinMaxValue = values.join(" + ");
    } else {
      /// 赚取 BLUR
      rightTitle = context.l10n().earn_coin.format([_productsItem?.interestCurrency?.toUpperCase() ?? ""]);
      // 2.64-2.83 SWARM
      singleMinMaxValue = "${_productsItem?.dailyMinOutput} - ${_productsItem?.dailyMaxOutput} $interestCurrency";
    }
    //
    String productPrice = "${_productsItem?.productPrice} $currency";
    //
    int duration = _productsItem?.duration ?? 0;
    String durationDay = context.l10n().rate_persistent;
    // 无期限
    if (duration <= 0) {
      durationDay = context.l10n().rate_persistent;
    } else {
      durationDay = "${_productsItem?.duration} ${context.l10n().day}";
    }
    // 管理费
    final managementFee = "${_productsItem?.managementFee}%";
    // 每T日电费
    String ecost = widget.productsItem?.ecost ?? "";
    // 每份算力
    String hashRatePerShare = widget.productsItem?.hashRatePerShare ?? "";
    String hashRateUnit = widget.productsItem?.hashRateUnit ?? "";
    //
    // final dayElectricityBill = (ecost / hashRatePerShare).decimal.scaleString(digits: 2);

    setState(() {
      _rightTitle = rightTitle;
      _priceText = priceText;
      _interestCurrency = interestCurrency;
      _financeProductStatus = financeProductStatus;
      _singleMinMaxValue = singleMinMaxValue;
      _productPrice = productPrice;
      _durationDay = durationDay;
      _managementFee = managementFee;
      _ecostString = "$ecost USDT";
      _hashRatePerShareString = "$hashRatePerShare $hashRateUnit";
    });
  }

  Widget _buildContextWidget() {
    return Column(
      children: [
        const SizedBox(
          height: 24,
        ),
        rowTwoTitleWidget(
          context: context,
          leftTitle: context.l10n().project,
          rightTitle: _rightTitle,
        ),
        //
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: context.cvColors().bgStrokeTertiaryLine,
              width: 1,
            ),
          ),
          child: Column(
            children: [
              MSXJCNewCoinMineHeader(
                iconPath: widget.iconPath,
                priceText: "$_priceText USDT",
                items: _headerItems,
                interestCurrency: _interestCurrency,
                financeProductStatus: _financeProductStatus,
              ),
              Container(
                height: 1,
                margin: const EdgeInsets.only(top: 14),
                color: context.cvColors().bgStrokeTertiaryLine,
              ),
              const SizedBox(
                height: 14,
              ),
              //
              _rowWidget(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rowWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          // crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 每份日收益
            _topTitleBottomValue(
                title: context.l10n().daily_earnings_per_share,
                value: _singleMinMaxValue,
                textAlign: TextAlign.left
            ),
            // 挖矿期限
            _topTitleBottomValue(
                title: context.l10n().mining_period,
                value: _durationDay,
                textAlign: TextAlign.right
            ),
          ],
        ),
        const SizedBox(
          height: 14,
        ),
        Row(
          // crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 每份价格
            _topTitleBottomValue(
                title: context.l10n().price_per_unit,
                value: _productPrice,
                textAlign: TextAlign.left
            ),
            // 管理费
            _topTitleBottomValue(
                title: context.l10n().management_fees,
                value: _managementFee,
                textAlign: TextAlign.right
            ),
          ],
        ),
        const SizedBox(
          height: 14,
        ),
        Row(
          // crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 每份算力
            _topTitleBottomValue(
                title: context.l10n().each_computing_power,
                value: _hashRatePerShareString,
                textAlign: TextAlign.left
            ),
            // 每份日电费
            _topTitleBottomValue(
                title: context.l10n().daily_electricity_bill_per_unit,
                value: _ecostString,
                textAlign: TextAlign.right
            ),
          ],
        )
      ],
    );
  }

  Widget _topTitleBottomValue({
    required String title,
    required String value,
    Color? valueColor,
    TextAlign? textAlign,
  }) {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    if (textAlign == TextAlign.right || textAlign == TextAlign.end) {
      crossAxisAlignment = CrossAxisAlignment.end;
    }
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
            title,
            textAlign: textAlign,
            style: context.h4().copyWith(
              color: context.cvColors().textDisable,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        ),
        const SizedBox(
          height: 5,
        ),
        Text(
            value,
            textAlign: textAlign,
            style: context.h3().copyWith(
              color: valueColor ?? context.cvColors().textFirst,
              fontWeight: FontWeight.w500,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        ),
      ],
    );
  }
}
