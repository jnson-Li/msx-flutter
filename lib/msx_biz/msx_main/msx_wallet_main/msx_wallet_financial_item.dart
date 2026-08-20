import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_coin_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_hold_product_list.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletFinancialCoinItemWidget extends StatelessWidget {
  const MSXWalletFinancialCoinItemWidget({
    super.key,
    required this.logo,
    required this.coinName,
    required this.fullName,
    required this.amount,
    required this.convertAmount,
    required this.isShowAsset,
    required this.convertDataUnit,
  });

  /// 币种名称
  final String coinName;

  /// 币种logo
  final String logo;

  /// 币种金额
  final String amount;

  /// 币种全称
  final String fullName;

  final bool isShowAsset;

  /// 币种折合金额
  final String convertAmount;

  final String convertDataUnit;

  factory MSXWalletFinancialCoinItemWidget.createCoinItem(
      MSXWalletFinancialCoinModel model, String convertUnit, bool showAsset,
      {Key? key}) {
    return MSXWalletFinancialCoinItemWidget(
      key: key,
      logo: model.coinLogo ?? "",
      coinName: model.coinName ?? "",
      fullName: model.coinFullName ?? "",
      amount: (model.coinAvailableQuota ?? "0").toDecimalString(
              minDigits: model.coinPrecision ?? 8,
              scale: model.coinPrecision ?? 8,
              mode: MSXRoundingMode.floor) ??
          getZeroAssetText(),
      convertAmount: (model.coinConvertAmount ?? "0"),
      isShowAsset: showAsset,
      convertDataUnit: convertUnit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tertiaryTextStyle =
    context.h5().copyWith(fontWeight: FontWeight.w500);
    final primaryTextStyle =
        context.h3().copyWith(fontWeight: MSXFontWeightXT.medium);

    // 币种金额
    List<Widget> amountWidgets = [
      Text(isShowAsset == true ? amount : getHideAssetText(),
          style: primaryTextStyle, textAlign: TextAlign.end)
    ];
    if (convertAmount.isNotNullOrBlank &&
        convertAmount != "0" &&
        convertAmount != "0.00") {
      amountWidgets.addAll([
        const SizedBox(height: 5),
        Text(
            isShowAsset == true
                ? "$convertDataUnit$convertAmount"
                : "$convertDataUnit${getHideAssetText()}",
            style: tertiaryTextStyle.copyWith(fontWeight: MSXFontWeightXT.regular),
            textAlign: TextAlign.end)
      ]);
    }
    return [
      [
        [
          SizedBox(
            width: 20,
            height: 20,
            child: MSXJCNetWorkImage(
              logo,
              isCircle: true,
              fit: BoxFit.fill,
              placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
            ),
          ),
          const SizedBox(width: 6),
          Text(coinName.toUpperCase(),
              style: primaryTextStyle, textAlign: TextAlign.start),
        ].intoRow(mainAxisAlignment: MainAxisAlignment.start),
        const SizedBox(height: 5),
        Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Text(fullName,
                style: tertiaryTextStyle.copyWith(
                    fontWeight: MSXFontWeightXT.regular),
                textAlign: TextAlign.start))
      ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
      amountWidgets
          .intoColumn(crossAxisAlignment: CrossAxisAlignment.end)
          .intoExpanded(),
    ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoPadding(
          padding: const EdgeInsets.only(left: 16, right: 16, top: 16),
        );
  }
}

class MSXWalletFinancialItemShimmerWidget extends StatelessWidget {
  const MSXWalletFinancialItemShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      [
        Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: context.cvColors().white,
              borderRadius: const BorderRadius.all(Radius.circular(15.0)),
            )).intoShimmer(context),
        const SizedBox(width: 6),
        [
          Container(width: 80, height: 12, color: context.cvColors().white)
              .intoShimmer(context),
          const SizedBox(height: 8),
          Container(width: 120, height: 12, color: context.cvColors().white)
              .intoShimmer(context)
        ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
      ].intoRow(mainAxisAlignment: MainAxisAlignment.start),
      [
        Container(width: 80, height: 12, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(height: 8),
        Container(width: 120, height: 12, color: context.cvColors().white)
            .intoShimmer(context)
      ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
    ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoContainer(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    width: 1,
                    color: context.cvColors().inputBackground,
                    style: BorderStyle.solid))));
  }
}

class MSXWalletFinancialHoldProductItemWidget extends StatelessWidget {
  const MSXWalletFinancialHoldProductItemWidget({
    super.key,
    required this.productName,
    required this.productType,
    required this.buyTotalAmount,
    required this.totalIncome,
    required this.yesterdayIncome,
  });

  final int productType;
  final String productName;
  final String buyTotalAmount;
  final String yesterdayIncome;
  final String totalIncome;

  factory MSXWalletFinancialHoldProductItemWidget.createCoinItem(
      MSXHoldProduct? model,
      {Key? key}) {
    return MSXWalletFinancialHoldProductItemWidget(
        key: key,
        productName: model?.productName ?? "",
        productType: model?.productType ?? 1,
        buyTotalAmount:
            model?.buyTotalAmount?.toDecimalString(minDigits: 8, scale: 18) ??
                getZeroAssetText(),
        totalIncome:
            model?.totalIncome?.toDecimalString(minDigits: 8, scale: 8) ??
                getZeroAssetText(),
        yesterdayIncome:
            model?.yesterdayIncome?.toDecimalString(minDigits: 8, scale: 8) ??
                getZeroAssetText());
  }

  Widget _itemType(BuildContext context, int productType) {
    String typeName = "";
    Color typeTextColor = context.cvColors().main;
    Color typeBgColor = context.cvColors().mainA10;
    switch (productType) {
      case 1:
        typeName = context.l10n().flutter_wallet_snap_up;
        typeTextColor = context.cvColors().orange;
        typeBgColor = context.cvColors().orangeA10;
        break;
      case 2:
        typeName = context.l10n().flutter_finance_new_coin_staking;
        typeTextColor = context.cvColors().main;
        typeBgColor = context.cvColors().mainA10;
        break;
      case 3:
        typeName = context.l10n().flutter_finance_pos_lock;
        typeTextColor = context.cvColors().blue;
        typeBgColor = context.cvColors().blueA10;
        break;
      case 4:
        typeName = context.l10n().flutter_wallet_regular_treasure;
        typeTextColor = context.cvColors().red;
        typeBgColor = context.cvColors().redA10;
        break;
      case 5:
        typeName = context.l10n().flutter_finance_demand_treasure;
        typeTextColor = context.cvColors().green;
        typeBgColor = context.cvColors().greenA10;
        break;
      case 6:
        typeName = context.l10n().flutter_finance_cloud_computing_power;
        typeTextColor = context.cvColors().purple;
        typeBgColor = context.cvColors().mainA10;
        break;
      default:
    }
    return Container(
      height: 22,
      decoration: BoxDecoration(
        color: typeBgColor,
        borderRadius: const BorderRadius.all(Radius.circular(11.0)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 8, right: 8),
        child: Text(
          typeName,
          style: context.h5().copyWith(color: typeTextColor, height: 1.7),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    
    final tertiaryTextStyle = context.h5();
    return [
      [
        Text(productName,
            style: context.h3().copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.start),
        _itemType(context, productType)
      ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoPadding(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 14),
          ),
      const SizedBox(height: 16),
      [
        Expanded(
            child: Text(context.l10n().flutter_finance_total_purchase,
                style: tertiaryTextStyle, textAlign: TextAlign.start)),
        const SizedBox(width: 6),
        Expanded(
            child: Text(context.l10n().flutter_finance_cumulative_income,
                style: tertiaryTextStyle, textAlign: TextAlign.start)),
        const SizedBox(width: 6),
        Expanded(
            child: Text(context.l10n().flutter_wallet_yesterday_earnings,
                style: tertiaryTextStyle, textAlign: TextAlign.start))
      ].intoRow(mainAxisAlignment: MainAxisAlignment.start).intoPadding(
            padding: const EdgeInsets.only(left: 16, right: 16),
          ),
      const SizedBox(height: 6),
      [
        Expanded(
            child: Text(buyTotalAmount,
                style: tertiaryTextStyle.copyWith(
                    color: context.cvColors().textFirst),
                textAlign: TextAlign.start)),
        const SizedBox(width: 6),
        Expanded(
            child: Text(totalIncome,
                style: tertiaryTextStyle.copyWith(
                    color: context.cvColors().textFirst),
                textAlign: TextAlign.start)),
        const SizedBox(width: 6),
        Expanded(
            child: Text(yesterdayIncome,
                style: tertiaryTextStyle.copyWith(
                    color: context.cvColors().textFirst),
                textAlign: TextAlign.start))
      ].intoRow(mainAxisAlignment: MainAxisAlignment.start).intoPadding(
            padding: const EdgeInsets.only(left: 16, right: 16),
          ),
      const SizedBox(height: 16),
      Container(height: 5, color: context.cvColors().bgStrokePrimaryLine),
    ].intoColumn(mainAxisAlignment: MainAxisAlignment.start);
  }
}

class MSXWalletFinancialHeaderShimmerWidget extends StatelessWidget {
  const MSXWalletFinancialHeaderShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      Container(width: 130, height: 20, color: context.cvColors().white)
          .intoShimmer(context),
      const SizedBox(height: 10),
      Container(width: 120, height: 20, color: context.cvColors().white)
          .intoShimmer(context),
      const SizedBox(height: 10),
      Container(width: 160, height: 20, color: context.cvColors().white)
          .intoShimmer(context),
      const SizedBox(height: 20),
      [
        Container(width: 60, height: 20, color: context.cvColors().white)
            .intoShimmer(context),
        Container(width: 60, height: 20, color: context.cvColors().white)
            .intoShimmer(context),
        Container(width: 60, height: 20, color: context.cvColors().white)
            .intoShimmer(context),
        Container(width: 60, height: 20, color: context.cvColors().white)
            .intoShimmer(context),
      ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween),
    ]
        .intoColumn(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start)
        .intoContainer(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        width: 1,
                        color: context.cvColors().inputBackground,
                        style: BorderStyle.solid))));
  }
}
